-- Admin: админ-меню — выдача денег/RP, кик, телепорт, управление списком админов.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config.GameConfig)
local NumberFormat = require(ReplicatedStorage.Config.NumberFormat)
local DataManager = require(script.Parent.DataManager)

local Admin = {}

function Admin.isAdmin(userId)
	return DataManager.isAdmin(userId)
end

-- =====================================================================
-- Заморозка игрока
-- =====================================================================
function Admin.applyFrozenToCharacter(session, character)
	if not session.frozen then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root then
		root.Anchored = true
	end
end

function Admin.setFrozen(session, bool)
	session.frozen = bool
	if session.player and session.player.Character then
		Admin.applyFrozenToCharacter(session, session.player.Character)
		local root = session.player.Character:FindFirstChild("HumanoidRootPart")
		if root and not bool then
			root.Anchored = false
		end
	end
end

-- =====================================================================
-- Обработка действий из админ-меню.
-- ctx: { sessions, notify(session, msg, kind), pushState(player), refreshAdmins() }
-- =====================================================================
local function findSession(ctx, userId)
	for _, s in ipairs(ctx.sessions) do
		if s.player.UserId == userId then
			return s
		end
	end
	return nil
end

local function resolveTarget(arg)
	-- arg: userId (число) или имя игрока (строка)
	if type(arg) == "number" then
		return arg
	end
	if type(arg) == "string" then
		local asNumber = tonumber(arg)
		if asNumber then
			return asNumber
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Name:lower() == arg:lower() or p.DisplayName:lower() == arg:lower() then
				return p.UserId
			end
		end
		-- попытка найти в сети по имени
		local ok, id = pcall(function()
			return Players:GetUserIdFromNameAsync(arg)
		end)
		if ok and id then
			return id
		end
	end
	return nil
end

local function parseAmount(value)
	local n = NumberFormat.parse(value)
	if not n or n <= 0 then
		return nil
	end
	return math.floor(n)
end

function Admin.handle(session, payload, ctx)
	local action = payload.action
	local d = session.data

	if action == "giveMoney" or action == "setMoney" then
		local amount = parseAmount(payload.amount)
		local targetId = resolveTarget(payload.target)
		if not amount then
			ctx.notify(session, "Неверная сумма", "error")
			return
		end
		local target = targetId and findSession(ctx, targetId)
		if not target then
			ctx.notify(session, "Игрок не найден в сервере", "error")
			return
		end
		if action == "giveMoney" then
			target.data.money = target.data.money + amount
			target.data.earnedTotal = target.data.earnedTotal + amount
			ctx.notify(target, "Админ выдал вам " .. NumberFormat.format(amount) .. " бананов!", "reward")
			ctx.notify(session, "Выдано " .. NumberFormat.format(amount) .. " игроку " .. target.player.Name, "info")
		else
			target.data.money = amount
			ctx.notify(target, "Админ установил вам " .. NumberFormat.format(amount) .. " бананов", "info")
			ctx.notify(session, "Деньги игрока " .. target.player.Name .. " установлены", "info")
		end
		ctx.pushState(target.player)
		ctx.pushState(session.player)

	elseif action == "giveRP" then
		local amount = parseAmount(payload.amount)
		local targetId = resolveTarget(payload.target)
		if not amount then
			ctx.notify(session, "Неверное количество", "error")
			return
		end
		local target = targetId and findSession(ctx, targetId)
		if not target then
			ctx.notify(session, "Игрок не найден в сервере", "error")
			return
		end
		target.data.rp = target.data.rp + amount
		ctx.notify(target, "Админ выдал вам " .. amount .. " очков перерождения!", "reward")
		ctx.notify(session, "Выдано " .. amount .. " RP игроку " .. target.player.Name, "info")
		ctx.pushState(target.player)
		ctx.pushState(session.player)

	elseif action == "kick" then
		local targetId = resolveTarget(payload.target)
		local target = targetId and findSession(ctx, targetId)
		if not target then
			ctx.notify(session, "Игрок не найден", "error")
			return
		end
		if target.player.UserId == session.player.UserId then
			ctx.notify(session, "Нельзя кикнуть себя", "error")
			return
		end
		ctx.notify(session, "Кикнут: " .. target.player.Name, "info")
		target.player:Kick("Вас кикнул администратор.")

	elseif action == "toMe" then
		local targetId = resolveTarget(payload.target)
		local target = targetId and findSession(ctx, targetId)
		if not target or not target.player.Character or not session.player.Character then
			ctx.notify(session, "Нельзя телепортировать", "error")
			return
		end
		local myRoot = session.player.Character:FindFirstChild("HumanoidRootPart")
		local targetRoot = target.player.Character:FindFirstChild("HumanoidRootPart")
		if myRoot and targetRoot then
			target.player.Character:PivotTo(myRoot.CFrame * CFrame.new(0, 0, -6))
			ctx.notify(session, "Игрок телепортирован к вам", "info")
		end

	elseif action == "freeze" then
		local targetId = resolveTarget(payload.target)
		local target = targetId and findSession(ctx, targetId)
		if not target then
			ctx.notify(session, "Игрок не найден", "error")
			return
		end
		Admin.setFrozen(target, not target.frozen)
		ctx.notify(session, target.player.Name .. (target.frozen and ": заморожен" or " : разморожен"), "info")
		ctx.notify(target, target.frozen and "Админ заморозил вас" or "Админ разморозил вас", "info")

	elseif action == "giveAll" then
		local amount = parseAmount(payload.amount)
		if not amount then
			ctx.notify(session, "Неверная сумма", "error")
			return
		end
		for _, s in ipairs(ctx.sessions) do
			s.data.money = s.data.money + amount
			s.data.earnedTotal = s.data.earnedTotal + amount
			ctx.notify(s, "Админ выдал всем " .. NumberFormat.format(amount) .. " бананов!", "reward")
			ctx.pushState(s.player)
		end
		ctx.notify(session, "Выдано всем игрокам", "info")

	elseif action == "addAdmin" then
		local id = resolveTarget(payload.target)
		if not id then
			ctx.notify(session, "Игрок/ID не найден", "error")
			return
		end
		DataManager.addAdmin(id)
		ctx.refreshAdmins()
		ctx.notify(session, "Админ добавлен: ID " .. id, "info")

	elseif action == "removeAdmin" then
		local id = resolveTarget(payload.target)
		if not id then
			ctx.notify(session, "Введите ID", "error")
			return
		end
		local ok = DataManager.removeAdmin(id)
		ctx.refreshAdmins()
		ctx.notify(session, ok and ("Админ удалён: ID " .. id) or "Нельзя удалить админа из конфига", ok and "info" or "error")
	end
end

return Admin
