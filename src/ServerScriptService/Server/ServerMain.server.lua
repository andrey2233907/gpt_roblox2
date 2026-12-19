-- ServerMain: точка входа сервера. Игроки, участки, экономика, сейвы, действия.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config.GameConfig)
local NumberFormat = require(ReplicatedStorage.Config.NumberFormat)

local Action = ReplicatedStorage.Remotes.Action
local State = ReplicatedStorage.Remotes.State
local Notify = ReplicatedStorage.Remotes.Notify

local Modules = script.Parent.Modules
local Models = require(Modules.Models)
local Economy = require(Modules.Economy)
local PlotBuilder = require(Modules.PlotBuilder)
local DataManager = require(Modules.DataManager)
local Admin = require(Modules.Admin)
local Products = require(Modules.Products)

-- Вместимость сервера (MaxPlayers задаётся в Game Settings, дублируем здесь)
pcall(function()
	Players.MaxPlayers = Config.MaxPlayers
end)

-- =====================================================================
-- Сессии игроков
-- =====================================================================
local sessions = {}       -- массив сессий
local byUserId = {}       -- userId -> сессия
local plots = {}          -- участки 1..10
local friendCache = {}

local buildState -- объявлено заранее, определение ниже

local function notify(session, msg, kind)
	Notify:FireClient(session.player, { msg = msg, kind = kind or "info" })
end

local function pushState(player)
	local session = byUserId[player.UserId]
	if not session then
		return
	end
	State:FireClient(player, buildState(session))
end

-- =====================================================================
-- Визуал участка: модели методов и построек
-- =====================================================================
local function methodScale(tier)
	return 1 + math.min(tier - 1, 50) * 0.03
end

local function ensureMethodModel(session, tier)
	local def = Config.MethodList[tier]
	if not def then
		return
	end
	local name = "M_" .. def.id
	if session.plot.models:FindFirstChild(name) then
		return
	end
	local model = Models.build(def.style, { scale = methodScale(tier), color = def.color, name = name })
	PlotBuilder.place(session.plot, model, PlotBuilder.methodSlot(session.plot, tier))
end

local function ensureBuildModel(session, def)
	local name = "B_" .. def.id
	if session.plot.models:FindFirstChild(name) then
		return
	end
	local model = Models.build(def.style, { scale = 1, color = nil, name = name })
	PlotBuilder.place(session.plot, model, PlotBuilder.buildSlot(session.plot, def))
end

local function clearMethodModels(session)
	for _, child in ipairs(session.plot.models:GetChildren()) do
		if child.Name:sub(1, 2) == "M_" then
			child:Destroy()
		end
	end
end

local function syncVisuals(session)
	for tier, def in ipairs(Config.MethodList) do
		if (session.data.methods[def.id] or 0) >= 1 then
			ensureMethodModel(session, tier)
		end
	end
	for _, def in ipairs(Config.BuildList) do
		if session.data.builds[def.id] then
			ensureBuildModel(session, def)
		end
	end
end

-- =====================================================================
-- Состояние для клиента
-- =====================================================================
local function shallowCopy(t)
	local c = {}
	for k, v in pairs(t) do
		c[k] = v
	end
	return c
end

buildState = function(session)
	local d = session.data
	local req = Economy.rebirthRequirement(d.rebirths)

	local methodState = {}
	local methodCosts = {}
	for _, def in ipairs(Config.MethodList) do
		local lvl = d.methods[def.id] or 0
		methodState[def.id] = lvl
		if lvl >= 1 then
			methodCosts[def.id] = Economy.methodUpgradeCost(session, def)
		else
			methodCosts[def.id] = Economy.methodUnlockCost(session, def)
		end
	end

	local buildState = {}
	local buildCosts = {}
	for _, def in ipairs(Config.BuildList) do
		buildState[def.id] = d.builds[def.id] and true or false
		buildCosts[def.id] = Economy.buildCost(session, def)
	end

	local rpCosts = {}
	for _, def in ipairs(Config.RPUpgrades) do
		rpCosts[def.id] = Economy.rpUpgradeCost(def, d.rpUp[def.id] or 0)
	end

	local offlineRate, offlineHours = Economy.offlineParams(session)
	local nextAt, nextIncomeSeconds = Economy.nextPlaytimeReward(d)
	local nextRewardAmount = math.floor(session.income * nextIncomeSeconds * (1 + 0.25 * (d.rpUp.playtime or 0)))

	local friendNames = {}
	for _, s in ipairs(sessions) do
		if s ~= session and s.friends and s.friends[session.player.UserId] then
			table.insert(friendNames, s.player.DisplayName)
		end
	end

	local playerList = {}
	for _, s in ipairs(sessions) do
		table.insert(playerList, { userId = s.player.UserId, name = s.player.Name, displayName = s.player.DisplayName })
	end

	local productEstimates = {}
	for _, def in ipairs(Config.Products) do
		productEstimates[def.id] = Products.cashAmount(session, def)
	end

	local state = {
		money = d.money,
		income = session.income,
		incomeBase = session.incomeBase,
		buildMult = Economy.buildMultiplier(session),
		friendMult = Economy.friendMultiplier(session),
		friendCount = session.friendCount or 0,
		friends = friendNames,
		players = playerList,
		rebirths = d.rebirths,
		rp = d.rp,
		rpTotal = d.rpTotal,
		earnedRun = d.earnedRun,
		earnedTotal = d.earnedTotal,
		rebirthReq = req,
		rpGainPreview = Economy.rebirthRpGain(session),
		canRebirth = d.earnedRun >= req,
		methods = methodState,
		methodCosts = methodCosts,
		builds = buildState,
		buildCosts = buildCosts,
		rpUp = shallowCopy(d.rpUp),
		rpCosts = rpCosts,
		autoBuy = d.autoBuy or 0,
		playTime = d.playTime or 0,
		rewardCount = d.rewardCount or 0,
		nextRewardAt = nextAt,
		nextRewardAmount = nextRewardAmount,
		offlineRate = offlineRate,
		offlineHours = offlineHours,
		offlinePending = session.offlinePending or 0,
		serverTime = workspace:GetServerTimeNow(),
		admin = Admin.isAdmin(session.player.UserId),
		gamepasses = shallowCopy(session.passes or {}),
		productEstimates = productEstimates,
		plotIndex = session.plot and session.plot.index or 0,
	}
	if state.admin then
		state.adminList = DataManager.adminList()
	end
	return state
end

-- =====================================================================
-- Друзья
-- =====================================================================
local function areFriends(a, b)
	local key
	if a.UserId < b.UserId then
		key = a.UserId .. "_" .. b.UserId
	else
		key = b.UserId .. "_" .. a.UserId
	end
	if friendCache[key] ~= nil then
		return friendCache[key]
	end
	local ok, res = pcall(function()
		return a:IsFriendsWith(b.UserId)
	end)
	friendCache[key] = (ok and res) or false
	return friendCache[key]
end

local function refreshFriends()
	for _, s in ipairs(sessions) do
		s.friends = {}
		local count = 0
		for _, o in ipairs(sessions) do
			if o ~= s and areFriends(s.player, o.player) then
				s.friends[o.player.UserId] = true
				count = count + 1
			end
		end
		s.friendCount = count
		Economy.computeIncome(s)
	end
end

-- =====================================================================
-- Участки
-- =====================================================================
local function assignPlot(session)
	local d = session.data
	local slot = d.plotSlot
	if not (slot and slot >= 1 and slot <= #plots) or plots[slot].owner then
		slot = nil
		for i, plot in ipairs(plots) do
			if not plot.owner then
				slot = i
				break
			end
		end
	end
	if not slot then
		session.player:Kick("Сервер переполнен") -- не должно случиться при MaxPlayers=10
		return
	end
	local plot = plots[slot]
	plot.owner = session.player.UserId
	d.plotSlot = slot
	session.plot = plot
	PlotBuilder.setOwner(plot, session.player.UserId, session.player.DisplayName)
end

local function releasePlot(session)
	if session.plot then
		session.plot.owner = nil
		PlotBuilder.setOwner(session.plot, 0, nil)
		PlotBuilder.clearModels(session.plot)
		session.plot = nil
	end
end

-- =====================================================================
-- Персонаж
-- =====================================================================
local function onCharacter(session, character)
	Admin.applyFrozenToCharacter(session, character)
	if session.plot then
		character:PivotTo(session.plot.spawnCFrame)
	end
end

-- =====================================================================
-- Лидерборд
-- =====================================================================
local function setupLeaderstats(session)
	local player = session.player
	local old = player:FindFirstChild("leaderstats")
	if old then
		old:Destroy()
	end
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	ls.Parent = player
	local reb = Instance.new("IntValue")
	reb.Name = "Перерождения"
	reb.Value = session.data.rebirths
	reb.Parent = ls
	local mon = Instance.new("StringValue")
	mon.Name = "Бананы"
	mon.Value = NumberFormat.format(session.data.money)
	mon.Parent = ls
	session.lsRebirths = reb
	session.lsMoney = mon
end

-- =====================================================================
-- Вход / выход игрока
-- =====================================================================
local function onPlayerAdded(player)
	local data = DataManager.load(player)
	-- игрок мог выйти, пока грузились данные
	if not player:IsDescendantOf(Players) then
		return
	end
	local session = {
		player = player,
		data = data,
		income = 0,
		incomeBase = 0,
		friendCount = 0,
		friends = {},
		passes = {},
		plot = nil,
		offlinePending = 0,
		frozen = false,
	}
	byUserId[player.UserId] = session
	table.insert(sessions, session)

	setupLeaderstats(session)
	assignPlot(session)

	-- пассы (может подвиснуть — ок, мы в корутине)
	Products.loadPasses(session)

	Economy.computeIncome(session)
	session.offlinePending = Economy.grantOffline(session)
	refreshFriends()

	if session.offlinePending > 0 then
		notify(session, "Пока вас не было, фабрика заработала " .. NumberFormat.format(session.offlinePending) .. " бананов!", "reward")
	end

	-- уведомления друзьям
	for _, s in ipairs(sessions) do
		if s ~= session and s.friends[player.UserId] then
			notify(s, player.DisplayName .. " (друг) вошёл в сервер — бонус к доходу!", "reward")
		end
	end

	if player.Character then
		onCharacter(session, player.Character)
	end
	player.CharacterAdded:Connect(function(character)
		onCharacter(session, character)
	end)

	notify(session, "Добро пожаловать на банановую фабрику! Прокачивайте пальму и открывайте новые методы заработка.", "info")
	if Admin.isAdmin(player.UserId) then
		notify(session, "Вы админ: откройте меню «Админ» внизу экрана.", "info")
	end

	-- модели уже построенного
	syncVisuals(session)

	pushState(player)
end

local function onPlayerRemoving(player)
	local session = byUserId[player.UserId]
	if not session then
		return
	end
	task.spawn(function()
		DataManager.save(player, session.data)
	end)
	releasePlot(session)
	byUserId[player.UserId] = nil
	for i, s in ipairs(sessions) do
		if s == session then
			table.remove(sessions, i)
			break
		end
	end
	refreshFriends()
	for _, s in ipairs(sessions) do
		pushState(s.player)
	end
end

-- =====================================================================
-- Действия от клиента
-- =====================================================================
local rateBuckets = {}

local adminCtx = {
	sessions = sessions,
	notify = notify,
	pushState = pushState,
	refreshAdmins = function()
		for _, s in ipairs(sessions) do
			if Admin.isAdmin(s.player.UserId) then
				pushState(s.player)
			end
		end
	end,
}

local function handleAction(player, payload)
	local session = byUserId[player.UserId]
	if not session or type(payload) ~= "table" or type(payload.type) ~= "string" then
		return
	end

	-- анти-спам
	local now = os.clock()
	local bucket = rateBuckets[player.UserId]
	if not bucket then
		bucket = { count = 0, reset = now + 1 }
		rateBuckets[player.UserId] = bucket
	end
	if now > bucket.reset then
		bucket.count = 0
		bucket.reset = now + 1
	end
	bucket.count = bucket.count + 1
	if bucket.count > Config.ActionRateLimit then
		return
	end

	local t = payload.type
	if t == "hello" then
		pushState(player)
		return
	end
	if t == "ackOffline" then
		session.offlinePending = 0
		pushState(player)
		return
	end
	if t == "product" then
		Products.promptProduct(session, payload.id)
		return
	end
	if t == "pass" then
		Products.promptPass(session, payload.id)
		return
	end
	if t == "admin" then
		if Admin.isAdmin(player.UserId) then
			Admin.handle(session, payload, adminCtx)
		end
		return
	end

	local ok, err
	if t == "unlock" then
		ok, err = Economy.unlockMethod(session, payload.id)
		if ok then
			for tier, def in ipairs(Config.MethodList) do
				if def.id == payload.id then
					ensureMethodModel(session, tier)
					break
				end
			end
		end
	elseif t == "upgrade" then
		ok, err = Economy.upgradeMethod(session, payload.id)
	elseif t == "build" then
		ok, err = Economy.buyBuild(session, payload.id)
		if ok and Config.Builds[payload.id] then
			ensureBuildModel(session, Config.Builds[payload.id])
		end
	elseif t == "rp" then
		ok, err = Economy.buyRpUpgrade(session, payload.id)
	elseif t == "rebirth" then
		ok, err = Economy.doRebirth(session)
		if ok then
			clearMethodModels(session)
			syncVisuals(session)
			notify(session, "ПЕРЕРОЖДЕНИЕ #" .. session.data.rebirths .. "! +" .. tostring(err) .. " очков перерождения", "rebirth")
		end
	elseif t == "autoBuy" then
		session.data.autoBuy = (session.data.autoBuy == 1) and 0 or 1
		ok = true
	else
		return
	end

	if ok then
		pushState(player)
	else
		notify(session, err or "Действие недоступно", "error")
	end
end

Action.OnServerEvent:Connect(function(player, payload)
	local ok, err = pcall(handleAction, player, payload)
	if not ok then
		warn("[Action] Ошибка: " .. tostring(err))
	end
end)

-- =====================================================================
-- Главный цикл: доход, награды за время, авто-менеджер, сейвы
-- =====================================================================
local accState, accAuto, accSave = 0, 0, 0

RunService.Heartbeat:Connect(function(dt)
	if dt > 0.25 then
		dt = 0.25
	end

	for _, s in ipairs(sessions) do
		local income = s.income or 0
		if income > 0 then
			local add = income * dt
			s.data.money = s.data.money + add
			s.data.earnedRun = s.data.earnedRun + add
			s.data.earnedTotal = s.data.earnedTotal + add
		end
		s.data.playTime = (s.data.playTime or 0) + dt

		-- упали в бездну — телепорт обратно на участок
		local char = s.player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root.Position.Y < -40 and s.plot then
			char:PivotTo(s.plot.spawnCFrame)
		end
	end

	accState = accState + dt
	if accState >= Config.StateInterval then
		accState = 0
		for _, s in ipairs(sessions) do
			-- награды за время в игре
			while true do
				local amount = Economy.checkPlaytimeReward(s)
				if not amount or amount <= 0 then
					break
				end
				local at, _ = Economy.nextPlaytimeReward(s.data)
				notify(s, "Награда за время в игре: +" .. NumberFormat.format(amount) .. " бананов!", "reward")
			end
			pushState(s.player)
		end
	end

	accAuto = accAuto + dt
	if accAuto >= Config.AutoBuyInterval then
		accAuto = 0
		for _, s in ipairs(sessions) do
			local bought = Economy.autoBuy(s)
			if bought and bought > 0 then
				pushState(s.player)
			end
		end
	end

	accSave = accSave + dt
	if accSave >= Config.AutosaveInterval then
		accSave = 0
		for _, s in ipairs(sessions) do
			task.spawn(function()
				DataManager.save(s.player, s.data)
			end)
		end
	end
end)

-- =====================================================================
-- Запуск
-- =====================================================================
DataManager.init()
plots = PlotBuilder.createAll()

Products.setup({
	getSession = function(player)
		return byUserId[player.UserId]
	end,
	notify = notify,
	pushState = pushState,
})

Players.PlayerAdded:Connect(function(player)
	local ok, err = pcall(onPlayerAdded, player)
	if not ok then
		warn("[Server] Ошибка при входе " .. player.Name .. ": " .. tostring(err))
	end
end)
Players.PlayerRemoving:Connect(function(player)
	rateBuckets[player.UserId] = nil
	local ok, err = pcall(onPlayerRemoving, player)
	if not ok then
		warn("[Server] Ошибка при выходе " .. player.Name .. ": " .. tostring(err))
	end
end)

-- игроки, зашедшие до подключения обработчика
for _, player in ipairs(Players:GetPlayers()) do
	if #Players:GetPlayers() > Config.MaxPlayers then
		player:Kick("Сервер заполнен (максимум " .. Config.MaxPlayers .. " игроков)")
	else
		task.spawn(function()
			local ok, err = pcall(onPlayerAdded, player)
			if not ok then
				warn("[Server] Ошибка при входе " .. player.Name .. ": " .. tostring(err))
			end
		end)
	end
end

game:BindToClose(function()
	for _, s in ipairs(sessions) do
		pcall(function()
			DataManager.save(s.player, s.data)
		end)
	end
	task.wait(1)
end)

print("[BananaFactoryTycoon] Сервер запущен. Участков: " .. #plots .. ", методов: " .. #Config.MethodList)
