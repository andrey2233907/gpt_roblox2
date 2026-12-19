-- GameConfig: вся экономика и контент игры в одном месте.
-- Все числа можно балансировать здесь, не трогая остальной код.
local Config = {}

Config.Version = "v1"
Config.MaxPlayers = 10          -- вместимость сервера (участков тоже 10)
Config.StartMoney = 10          -- стартовые деньги нового игрока
Config.MaxMethodLevel = 2000    -- предел уровня одного способа заработка

-- ====================================================================
-- АДМИНЫ. Добавляйте Roblox User ID игроков сюда, либо прямо в игре
-- через админ-меню (список сохраняется в DataStore и общее для всех).
-- ====================================================================
Config.Admins = {
	-- 12345678,
}

-- ====================================================================
-- ПЕРЕРОЖДЕНИЯ (престиж)
-- ====================================================================
Config.Rebirth = {
	Base = 100000,   -- первое перерождение: 100K заработано за забег
	Growth = 8,      -- требование растёт в 8 раз с каждым перерождением
}

-- ====================================================================
-- ОФФЛАЙН-ЗАРАБОТОК (уменьшенный)
-- ====================================================================
Config.Offline = {
	Rate = 0.4,      -- базовая эффективность: 40% от дохода
	MaxHours = 8,    -- базовый максимум: 8 часов
}

-- ====================================================================
-- БОНУСЫ ЗА ДРУЗЕЙ В СЕРВЕРЕ
-- ====================================================================
Config.Friend = {
	IncomePerFriend = 0.15, -- +15% дохода за каждого друга
	MaxFriends = 5,         -- максимум 5 друзей (до +75%)
}

-- ====================================================================
-- БОНУСЫ ЗА ВРЕМЯ, ПРОВЕДЁННОЕ В ИГРЕ
-- Награда = текущий доход × incomeSeconds (в секундах производства).
-- ====================================================================
Config.Playtime = {
	Schedule = {
		{ at = 300,   incomeSeconds = 120 },   -- через 5 мин
		{ at = 900,   incomeSeconds = 600 },   -- через 15 мин
		{ at = 1800,  incomeSeconds = 1800 },  -- через 30 мин
		{ at = 3600,  incomeSeconds = 7200 },  -- через 60 мин
	},
	RepeatEvery = 3600,         -- далее каждый час
	RepeatIncomeSeconds = 9000, -- и каждый час даёт 2.5 часа производства
}

-- ====================================================================
-- МАГАЗИН ЗА ОЧКИ ПЕРЕРОЖДЕНИЯ (RP)
-- ====================================================================
Config.RPUpgrades = {
	{ id = "income",      name = "Сила банана",       desc = "+25% ко всему доходу за уровень", baseCost = 1, growth = 1.7, maxLevel = 50 },
	{ id = "offlineRate", name = "Глубокий сон",      desc = "+12% эффективности оффлайн-заработка (до 100%)", baseCost = 2, growth = 1.8, maxLevel = 5 },
	{ id = "offlineHours",name = "Долгий сон",        desc = "+3 часа к лимиту оффлайна (до 23 ч)", baseCost = 2, growth = 2.0, maxLevel = 5 },
	{ id = "startCash",   name = "Стартовый капитал", desc = "Старт каждого забега с деньгами: 10K × 8^уровень", baseCost = 2, growth = 1.6, maxLevel = 15 },
	{ id = "discount",    name = "Скидка",            desc = "-4% на все покупки за уровень (макс. -40%)", baseCost = 3, growth = 1.9, maxLevel = 10 },
	{ id = "friend",      name = "Командный дух",     desc = "+5% бонуса за каждого друга", baseCost = 3, growth = 1.8, maxLevel = 5 },
	{ id = "playtime",    name = "Терпение",          desc = "+25% к наградам за время в игре", baseCost = 2, growth = 1.7, maxLevel = 8 },
	{ id = "rpGain",      name = "Цикл жизни",        desc = "+15% к получению очков перерождения", baseCost = 4, growth = 2.0, maxLevel = 10 },
	{ id = "autoBuy",     name = "Авто-менеджер",     desc = "1: авто-улучшения · 2: + авто-открытие методов · 3: + авто-стройки", baseCost = 5, growth = 4.0, maxLevel = 3 },
}

-- ====================================================================
-- СПОСОБЫ ЗАРАБОТКА (покупаются и прокачиваются бесконечно)
-- income    — базовый доход в секунду за уровень
-- costBase  — стоимость первого улучшения (уровень 1 -> 2)
-- growth    — множитель стоимости каждого следующего уровня
-- unlock    — стоимость открытия (0 = стартовый, открыт сразу)
-- requires  — id постройки, без которой метод открыть нельзя
-- ====================================================================
local function roman(n)
	local map = {
		{ 1000, "M" }, { 900, "CM" }, { 500, "D" }, { 400, "CD" },
		{ 100, "C" }, { 90, "XC" }, { 50, "L" }, { 40, "XL" },
		{ 10, "X" }, { 9, "IX" }, { 5, "V" }, { 4, "IV" }, { 1, "I" },
	}
	local s = ""
	for _, v in ipairs(map) do
		while n >= v[1] do
			s = s .. v[2]
			n = n - v[1]
		end
	end
	return s
end

Config.MethodList = {
	{ id = "palm",         name = "Банановая пальма",              unlock = 0,        income = 1,        costBase = 12,      growth = 1.14, style = "palm",       color = Color3.fromRGB(255, 214, 64) },
	{ id = "cart",         name = "Тележка с бананами",            unlock = 150,      income = 12,       costBase = 120,     growth = 1.15, style = "cart",       color = Color3.fromRGB(230, 150, 70) },
	{ id = "juice",        name = "Стойка с банановым соком",      unlock = 1800,     income = 140,      costBase = 1400,    growth = 1.15, style = "stand",      color = Color3.fromRGB(255, 200, 90) },
	{ id = "bakery",       name = "Пекарня бананового хлеба",      unlock = 22000,    income = 1600,     costBase = 16000,   growth = 1.15, style = "house",      color = Color3.fromRGB(205, 140, 90) },
	{ id = "cafe",         name = "Кафе «Банановое сплит»",        unlock = 260000,   income = 18000,    costBase = 180000,  growth = 1.15, style = "house2",     color = Color3.fromRGB(255, 140, 170) },
	{ id = "factory",      name = "Фабрика бананов",               unlock = 3.2e6,    income = 200000,   costBase = 2e6,     growth = 1.16, style = "factory",    color = Color3.fromRGB(240, 190, 60),  requires = "conveyor" },
	{ id = "chips",        name = "Завод банановых чипов",         unlock = 4e7,      income = 2.4e6,    costBase = 2.4e7,   growth = 1.16, style = "factorySilo",color = Color3.fromRGB(255, 170, 70) },
	{ id = "icecream",     name = "Лаборатория мороженого",        unlock = 4.8e8,    income = 2.8e7,    costBase = 2.8e8,   growth = 1.16, style = "lab",        color = Color3.fromRGB(120, 220, 255) },
	{ id = "spaceport",    name = "Банановый космодром",           unlock = 5.5e9,    income = 3.2e8,    costBase = 3.2e9,   growth = 1.16, style = "spaceport",  color = Color3.fromRGB(230, 230, 245), requires = "helipad" },
	{ id = "rocket",       name = "Ракета «Банан-1»",              unlock = 6.5e10,   income = 3.7e9,    costBase = 3.7e10,  growth = 1.16, style = "rocket",     color = Color3.fromRGB(255, 110, 110) },
	{ id = "station",      name = "Орбитальная банановая станция",  unlock = 7.5e11,   income = 4.2e10,   costBase = 4.2e11,  growth = 1.16, style = "station",    color = Color3.fromRGB(170, 200, 255) },
	{ id = "moonmine",     name = "Лунная банановая шахта",        unlock = 8.5e12,   income = 4.9e11,   costBase = 4.9e12,  growth = 1.16, style = "mine",       color = Color3.fromRGB(200, 200, 210) },
	{ id = "nano",         name = "Завод нано-бананов",            unlock = 1e14,     income = 5.6e12,   costBase = 5.6e13,  growth = 1.16, style = "lab2",       color = Color3.fromRGB(200, 120, 255) },
	{ id = "drones",       name = "Армия банановых дронов",        unlock = 1.2e15,   income = 6.5e13,   costBase = 6.5e14,  growth = 1.16, style = "drones",     color = Color3.fromRGB(90, 240, 220) },
	{ id = "reactor",      name = "Банановый реактор",             unlock = 1.4e16,   income = 7.5e14,   costBase = 7.5e15,  growth = 1.16, style = "reactor",    color = Color3.fromRGB(140, 255, 120) },
	{ id = "sub",          name = "Подводная банановая ферма",     unlock = 1.6e17,   income = 8.6e15,   costBase = 8.6e16,  growth = 1.16, style = "sub",        color = Color3.fromRGB(90, 170, 255) },
	{ id = "volcano",      name = "Банановый вулкан",              unlock = 1.8e18,   income = 9.9e16,   costBase = 9.9e17,  growth = 1.16, style = "volcano",    color = Color3.fromRGB(255, 130, 60) },
	{ id = "dragon",       name = "Инкубатор банановых драконов",  unlock = 2.1e19,   income = 1.1e18,   costBase = 1.1e19,  growth = 1.16, style = "egg",        color = Color3.fromRGB(180, 255, 160) },
	{ id = "crystalFarm",  name = "Кристаллическая ферма",         unlock = 2.5e20,   income = 1.3e19,   costBase = 1.3e20,  growth = 1.16, style = "crystal",    color = Color3.fromRGB(140, 250, 250) },
	{ id = "teleport",     name = "Телепортёр бананов",            unlock = 2.9e21,   income = 1.5e20,   costBase = 1.5e21,  growth = 1.16, style = "portalGate", color = Color3.fromRGB(230, 120, 255) },
	{ id = "bank",         name = "Банановый банк",                unlock = 3.3e22,   income = 1.7e21,   costBase = 1.7e22,  growth = 1.16, style = "tower",      color = Color3.fromRGB(255, 225, 140) },
	{ id = "empire",       name = "Банановая империя",             unlock = 3.8e23,   income = 2e22,     costBase = 2e23,    growth = 1.16, style = "palace",     color = Color3.fromRGB(255, 210, 90) },
	{ id = "supercomputer",name = "Банановый суперкомпьютер",      unlock = 4.4e24,   income = 2.3e23,   costBase = 2.3e24,  growth = 1.16, style = "reactor",    color = Color3.fromRGB(120, 255, 200) },
	{ id = "blackhole",    name = "Банановая чёрная дыра",         unlock = 5e25,     income = 2.6e24,   costBase = 2.6e25,  growth = 1.16, style = "blackhole",  color = Color3.fromRGB(255, 190, 80) },
}

-- БЕСКОНЕЧНЫЕ тиры: после 24-го метода генерируются новые,
-- всё дорожающие и дорожающие (игроку приходится играть дольше).
Config.MaxTiers = 80
local lateStyles = { "blackhole", "reactor", "station", "palace", "tower", "volcano", "crystal", "sub" }
for tier = 25, Config.MaxTiers do
	local prev = Config.MethodList[#Config.MethodList]
	local income = prev.income * 12
	table.insert(Config.MethodList, {
		id = "tier" .. tier,
		name = "Банановая сингулярность " .. roman(tier - 24),
		unlock = income * 18,
		income = income,
		costBase = income * 10,
		growth = 1.16,
		style = lateStyles[(tier - 25) % #lateStyles + 1],
		color = Color3.fromHSV(((tier * 47) % 360) / 360, 0.6, 1),
	})
end

-- ====================================================================
-- ПОСТРОЙКИ ТЕРРИТОРИИ (покупаются один раз, сохраняются навсегда,
-- включая перерождения). special = строится по специальной схеме
-- (дорожка, забор и т.д.), остальные занимают слот на участке.
-- ====================================================================
Config.BuildList = {
	{ id = "path",          name = "Дорожка",                  cost = 600,          incomeMult = 0.02, style = "path",        special = true },
	{ id = "fence",         name = "Забор",                    cost = 1500,         incomeMult = 0.02, style = "fence",       special = true },
	{ id = "gate",          name = "Ворота",                   cost = 4000,         incomeMult = 0.02, style = "gate",        special = true },
	{ id = "lamp",          name = "Фонари",                   cost = 9000,         incomeMult = 0.02, style = "lamp",        special = true },
	{ id = "flowers",       name = "Клумбы",                   cost = 18000,        incomeMult = 0.02, style = "flowers",     special = true },
	{ id = "bench",         name = "Скамейки",                 cost = 35000,        incomeMult = 0.02, style = "bench" },
	{ id = "mailbox",       name = "Почтовый ящик",            cost = 60000,        incomeMult = 0.02, style = "mailbox" },
	{ id = "trees",         name = "Декоративные деревья",     cost = 120000,       incomeMult = 0.03, style = "trees" },
	{ id = "fountain",      name = "Фонтан",                   cost = 250000,       incomeMult = 0.03, style = "fountain" },
	{ id = "shed",          name = "Сарай",                    cost = 500000,       incomeMult = 0.03, style = "shed" },
	{ id = "conveyor",      name = "Конвейер",                 cost = 800000,       incomeMult = 0.04, style = "conveyor" },
	{ id = "silo",          name = "Силос",                    cost = 1200000,      incomeMult = 0.03, style = "silo" },
	{ id = "office",        name = "Офис",                     cost = 6000000,      incomeMult = 0.04, style = "office" },
	{ id = "statue",        name = "Статуя Банана",            cost = 15000000,     incomeMult = 0.05, style = "statue" },
	{ id = "pool",          name = "Бассейн",                  cost = 40000000,     incomeMult = 0.04, style = "pool" },
	{ id = "helipad",       name = "Гелипорт",                 cost = 150000000,    incomeMult = 0.05, style = "helipad" },
	{ id = "billboard",     name = "Биллборд",                 cost = 400000000,    incomeMult = 0.04, style = "billboard" },
	{ id = "roboGarden",    name = "Робо-сад",                 cost = 2e9,          incomeMult = 0.05, style = "roboGarden" },
	{ id = "monument",      name = "Золотой монумент",         cost = 1e10,         incomeMult = 0.08, style = "monument" },
	{ id = "crystalBig",    name = "Кристалл банана",          cost = 1e11,         incomeMult = 0.08, style = "crystalBig" },
	{ id = "skyscraper",    name = "Банановый небоскрёб",      cost = 1e12,         incomeMult = 0.10, style = "tower" },
	{ id = "spaceportBig",  name = "Космопорт",                cost = 2e13,         incomeMult = 0.10, style = "spaceportBig" },
	{ id = "portalBig",     name = "Портал бананов",           cost = 5e14,         incomeMult = 0.12, style = "portalGate" },
	{ id = "palaceBig",     name = "Дворец бананового короля", cost = 5e15,         incomeMult = 0.15, style = "palace" },
	{ id = "eternalGarden", name = "Вечный сад",               cost = 5e17,         incomeMult = 0.15, style = "eternal" },
	{ id = "throne",        name = "Трон банана",              cost = 1e20,         incomeMult = 0.20, style = "throne" },
}

-- ====================================================================
-- ДОНАТ. Цены в Robux, productId/passId заполняются в Roblox Dashboard
-- (см. README). Деньги считаются от текущего дохода и ограничены
-- долей от требования перерождения — экономику не сломает.
-- ====================================================================
Config.Products = {
	{ id = "bananas_small", name = "Горсть бананов",  price = 25,  incomeSeconds = 1800,  minCash = 1000,   capFraction = 0.05, productId = 0 },
	{ id = "bananas_mid",   name = "Ящик бананов",   price = 79,  incomeSeconds = 7200,  minCash = 5000,   capFraction = 0.15, productId = 0 },
	{ id = "bananas_big",   name = "Фура бананов",   price = 199, incomeSeconds = 28800, minCash = 25000,  capFraction = 0.40, productId = 0 },
}

Config.Gamepasses = {
	{ id = "double_income", name = "Золотые ладони",   price = 199, desc = "×2 ко всему доходу навсегда",      passId = 0 },
	{ id = "double_offline",name = "Временная машина", price = 149, desc = "Оффлайн-заработок ×2",             passId = 0 },
	{ id = "vip",           name = "VIP-плантация",   price = 99,  desc = "+15% ко всему доходу навсегда",    passId = 0 },
}

-- ====================================================================
-- Служебные интервалы (секунды)
-- ====================================================================
Config.StateInterval = 1.0        -- как часто сервер шлёт состояние клиенту
Config.AutoBuyInterval = 1.0      -- как часто работает авто-менеджер
Config.AutosaveInterval = 60.0    -- автосейв в DataStore
Config.ActionRateLimit = 15       -- максимум действий в секунду от игрока

-- Индексы для удобства доступа
Config.Methods = {}
for _, m in ipairs(Config.MethodList) do
	Config.Methods[m.id] = m
end
Config.Builds = {}
for _, b in ipairs(Config.BuildList) do
	Config.Builds[b.id] = b
end
Config.RP = {}
for _, r in ipairs(Config.RPUpgrades) do
	Config.RP[r.id] = r
end

return Config
