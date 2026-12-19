-- Economy: расчёт дохода, покупки, перерождения, авто-менеджер.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config.GameConfig)

local Economy = {}

-- =====================================================================
-- Стоимости
-- =====================================================================
local function discountMult(session)
	local lvl = session.data.rpUp.discount or 0
	return math.max(0.5, 1 - 0.04 * lvl)
end

-- Стоимость улучшения метода с текущего уровня
function Economy.methodUpgradeCost(session, def)
	local level = session.data.methods[def.id] or 0
	if level < 1 then
		return nil
	end
	return math.floor(def.costBase * (def.growth ^ (level - 1)) * discountMult(session))
end

function Economy.methodUnlockCost(session, def)
	return math.floor(def.unlock * discountMult(session))
end

function Economy.buildCost(session, def)
	return math.floor(def.cost * discountMult(session))
end

function Economy.rpUpgradeCost(def, level)
	return math.floor(def.baseCost * (def.growth ^ level))
end

function Economy.rebirthRequirement(rebirths)
	return math.floor(Config.Rebirth.Base * (Config.Rebirth.Growth ^ rebirths))
end

-- =====================================================================
-- Множители дохода
-- =====================================================================
function Economy.buildMultiplier(session)
	local mult = 0
	for id in pairs(session.data.builds) do
		local def = Config.Builds[id]
		if def then
			mult = mult + def.incomeMult
		end
	end
	return mult
end

function Economy.friendMultiplier(session)
	local perFriend = Config.Friend.IncomePerFriend + 0.05 * (session.data.rpUp.friend or 0)
	local count = math.min(session.friendCount or 0, Config.Friend.MaxFriends)
	return 1 + count * perFriend
end

function Economy.computeIncome(session)
	local d = session.data
	local base = 0
	for _, def in ipairs(Config.MethodList) do
		local lvl = d.methods[def.id]
		if lvl then
			base = base + def.income * lvl
		end
	end
	local mult = 1 + 0.25 * (d.rpUp.income or 0)
	mult = mult * (1 + Economy.buildMultiplier(session))
	mult = mult * Economy.friendMultiplier(session)
	if session.passes and session.passes.double_income then
		mult = mult * 2
	end
	if session.passes and session.passes.vip then
		mult = mult * 1.15
	end
	session.incomeBase = base
	session.income = base * mult
	return session.income
end

-- =====================================================================
-- Оффлайн-заработок (при загрузке данных)
-- =====================================================================
function Economy.grantOffline(session)
	local d = session.data
	local lastSeen = d.lastSeen
	if not lastSeen or lastSeen <= 0 then
		return 0
	end
	local elapsed = os.time() - lastSeen
	if elapsed < 60 then
		return 0
	end
	local hours = math.min(24, Config.Offline.MaxHours + 3 * (d.rpUp.offlineHours or 0))
	local secs = math.min(elapsed, hours * 3600)
	local rate = math.min(1, Config.Offline.Rate + 0.12 * (d.rpUp.offlineRate or 0))
	if session.passes and session.passes.double_offline then
		rate = math.min(2, rate * 2)
	end
	local amount = math.floor(session.income * secs * rate)
	if amount <= 0 then
		return 0
	end
	d.money = d.money + amount
	d.earnedRun = d.earnedRun + amount
	d.earnedTotal = d.earnedTotal + amount
	return amount
end

-- =====================================================================
-- Покупки
-- =====================================================================
local function spend(session, amount)
	session.data.money = session.data.money - amount
end

function Economy.unlockMethod(session, id)
	local def = Config.Methods[id]
	if not def then
		return false, "Неизвестный метод"
	end
	local d = session.data
	if (d.methods[id] or 0) > 0 then
		return false, "Уже открыто"
	end
	if def.unlock <= 0 then
		return false, "Недоступно"
	end
	if def.requires and not d.builds[def.requires] then
		local reqDef = Config.Builds[def.requires]
		return false, "Сначала постройте: " .. (reqDef and reqDef.name or def.requires)
	end
	local cost = Economy.methodUnlockCost(session, def)
	if d.money < cost then
		return false, "Не хватает бананов"
	end
	spend(session, cost)
	d.methods[id] = 1
	Economy.computeIncome(session)
	return true, nil
end

function Economy.upgradeMethod(session, id)
	local def = Config.Methods[id]
	if not def then
		return false, "Неизвестный метод"
	end
	local d = session.data
	local level = d.methods[id] or 0
	if level < 1 then
		return false, "Сначала откройте метод"
	end
	if level >= Config.MaxMethodLevel then
		return false, "Достигнут максимальный уровень"
	end
	local cost = Economy.methodUpgradeCost(session, def)
	if d.money < cost then
		return false, "Не хватает бананов"
	end
	spend(session, cost)
	d.methods[id] = level + 1
	Economy.computeIncome(session)
	return true, nil
end

function Economy.buyBuild(session, id)
	local def = Config.Builds[id]
	if not def then
		return false, "Неизвестная постройка"
	end
	local d = session.data
	if d.builds[id] then
		return false, "Уже построено"
	end
	local cost = Economy.buildCost(session, def)
	if d.money < cost then
		return false, "Не хватает бананов"
	end
	spend(session, cost)
	d.builds[id] = true
	Economy.computeIncome(session)
	return true, nil
end

function Economy.buyRpUpgrade(session, id)
	local def = Config.RP[id]
	if not def then
		return false, "Неизвестное улучшение"
	end
	local d = session.data
	local level = d.rpUp[id] or 0
	if level >= def.maxLevel then
		return false, "Достигнут максимальный уровень"
	end
	local cost = Economy.rpUpgradeCost(def, level)
	if d.rp < cost then
		return false, "Не хватает очков перерождения"
	end
	d.rp = d.rp - cost
	d.rpUp[id] = level + 1
	Economy.computeIncome(session)
	return true, nil
end

-- =====================================================================
-- Перерождения
-- =====================================================================
-- Сколько RP даст перерождение при текущем прогрессе
function Economy.rebirthRpGain(session)
	local d = session.data
	local req = Economy.rebirthRequirement(d.rebirths)
	if req <= 0 then
		return 1
	end
	local raw = math.max(1, math.floor(math.sqrt(d.earnedRun / req)))
	local mult = 1 + 0.15 * (d.rpUp.rpGain or 0)
	return math.max(1, math.floor(raw * mult))
end

function Economy.startCashForRebirth(session)
	local lvl = session.data.rpUp.startCash or 0
	if lvl < 1 then
		return 0
	end
	return math.floor(10000 * (8 ^ lvl))
end

function Economy.canRebirth(session)
	return session.data.earnedRun >= Economy.rebirthRequirement(session.data.rebirths)
end

function Economy.doRebirth(session)
	if not Economy.canRebirth(session) then
		return false, "Ещё не заработано достаточно"
	end
	local d = session.data
	local gain = Economy.rebirthRpGain(session)
	d.money = Economy.startCashForRebirth(session)
	d.earnedRun = 0
	d.methods = { palm = 1 }
	d.rp = d.rp + gain
	d.rpTotal = d.rpTotal + gain
	d.rebirths = d.rebirths + 1
	Economy.computeIncome(session)
	return true, gain
end

-- =====================================================================
-- Награды за время в игре
-- =====================================================================
-- Возвращает (at, incomeSeconds) для следующей награды
function Economy.nextPlaytimeReward(d)
	local sched = Config.Playtime.Schedule
	local claimed = d.rewardCount or 0
	if claimed < #sched then
		local entry = sched[claimed + 1]
		return entry.at, entry.incomeSeconds
	end
	local last = sched[#sched]
	local extra = claimed + 1 - #sched
	return last.at + Config.Playtime.RepeatEvery * extra, Config.Playtime.RepeatIncomeSeconds
end

-- Начисляет награду, если наиграно достаточно. Возвращает amount или 0.
function Economy.checkPlaytimeReward(session)
	local d = session.data
	local at, incomeSeconds = Economy.nextPlaytimeReward(d)
	if (d.playTime or 0) < at then
		return 0
	end
	local mult = 1 + 0.25 * (d.rpUp.playtime or 0)
	local amount = math.floor(session.income * incomeSeconds * mult)
	d.rewardCount = (d.rewardCount or 0) + 1
	if amount > 0 then
		d.money = d.money + amount
		d.earnedRun = d.earnedRun + amount
		d.earnedTotal = d.earnedTotal + amount
	end
	return amount, at, incomeSeconds
end

-- =====================================================================
-- Авто-менеджер (RP-улучшение "Авто-менеджер")
-- =====================================================================
function Economy.autoBuy(session)
	local d = session.data
	local level = d.rpUp.autoBuy or 0
	if level < 1 then
		return 0
	end
	-- не тратим, если скоро пора перерождаться
	if Economy.canRebirth(session) then
		return 0
	end
	local bought = 0

	-- 2+: открываем следующий доступный метод
	if level >= 2 then
		for _, def in ipairs(Config.MethodList) do
			if (d.methods[def.id] or 0) == 0 and def.unlock > 0 then
				if not def.requires or d.builds[def.requires] then
					local cost = Economy.methodUnlockCost(session, def)
					if d.money >= cost then
						if Economy.unlockMethod(session, def.id) then
							bought = bought + 1
						end
					end
				end
				break -- открываем по одному за тик
			end
		end
	end

	-- 1+: улучшаем открытые методы (самое дешёвое доступное)
	if level >= 1 then
		for _ = 1, 25 do
			local bestId, bestCost = nil, nil
			for _, def in ipairs(Config.MethodList) do
				local lvl = d.methods[def.id] or 0
				if lvl >= 1 and lvl < Config.MaxMethodLevel then
					local cost = Economy.methodUpgradeCost(session, def)
					if cost and (not bestCost or cost < bestCost) then
						bestId, bestCost = def.id, cost
					end
				end
			end
			if bestId and d.money >= bestCost then
				if Economy.upgradeMethod(session, bestId) then
					bought = bought + 1
				else
					break
				end
			else
				break
			end
		end
	end

	-- 3+: самая дешёвая доступная постройка
	if level >= 3 then
		local bestId, bestCost = nil, nil
		for _, def in ipairs(Config.BuildList) do
			if not d.builds[def.id] then
				local cost = Economy.buildCost(session, def)
				if not bestCost or cost < bestCost then
					bestId, bestCost = def.id, cost
				end
			end
		end
		if bestId and d.money >= bestCost then
			if Economy.buyBuild(session, bestId) then
				bought = bought + 1
			end
		end
	end

	return bought
end

-- =====================================================================
-- Оффлайн-множитель для UI
-- =====================================================================
function Economy.offlineParams(session)
	local d = session.data
	local hours = math.min(24, Config.Offline.MaxHours + 3 * (d.rpUp.offlineHours or 0))
	local rate = math.min(1, Config.Offline.Rate + 0.12 * (d.rpUp.offlineRate or 0))
	if session.passes and session.passes.double_offline then
		rate = math.min(2, rate * 2)
	end
	return rate, hours
end

return Economy
