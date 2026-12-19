-- DataManager: сохранение/загрузка прогресса (DataStore) и список админов.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config.GameConfig)

local DataManager = {}

local store = nil
local adminStore = nil
local enabled = false
local adminCache = nil

local STORE_NAME = "BananaTycoon_" .. Config.Version
local ADMIN_KEY = "adminList"

local function deepCopy(t)
	local copy = {}
	for k, v in pairs(t) do
		if type(v) == "table" then
			copy[k] = deepCopy(v)
		else
			copy[k] = v
		end
	end
	return copy
end

function DataManager.template()
	return {
		money = Config.StartMoney,
		rebirths = 0,
		rp = 0,
		rpTotal = 0,
		earnedRun = 0,
		earnedTotal = 0,
		methods = { palm = 1 },
		builds = {},
		rpUp = {},
		playTime = 0,
		rewardCount = 0,
		plotSlot = 0,
		autoBuy = 0,
		receipts = {},
		lastSeen = os.time(),
	}
end

local function normalize(data)
	local base = DataManager.template()
	for k, v in pairs(base) do
		if data[k] == nil then
			data[k] = v
		end
	end
	if type(data.methods) ~= "table" then
		data.methods = { palm = 1 }
	end
	if type(data.builds) ~= "table" then
		data.builds = {}
	end
	if type(data.rpUp) ~= "table" then
		data.rpUp = {}
	end
	if type(data.receipts) ~= "table" then
		data.receipts = {}
	end
	if not data.methods.palm or data.methods.palm < 1 then
		data.methods.palm = 1
	end
	return data
end

function DataManager.init()
	local ok, err = pcall(function()
		store = DataStoreService:GetDataStore(STORE_NAME)
		adminStore = DataStoreService:GetDataStore(STORE_NAME .. "_meta")
		-- проверка доступности (в Studio без API-доступа будет ошибка)
		store:GetAsync("__ping__")
	end)
	if ok then
		enabled = true
	else
		enabled = false
		warn("[DataManager] DataStore недоступен (включите API-доступ в Game Settings -> Security). Прогресс не будет сохраняться. Ошибка: " .. tostring(err))
	end
end

function DataManager.isEnabled()
	return enabled
end

function DataManager.load(player)
	if not enabled then
		return normalize(DataManager.template()), nil
	end
	local key = "p_" .. player.UserId
	local ok, saved = pcall(function()
		return store:GetAsync(key)
	end)
	if not ok then
		warn("[DataManager] Ошибка загрузки " .. key .. ": " .. tostring(saved))
		return normalize(DataManager.template()), "load_error"
	end
	if type(saved) ~= "table" then
		return normalize(DataManager.template()), nil
	end
	return normalize(saved), nil
end

function DataManager.save(player, data)
	if not enabled then
		return false
	end
	data.lastSeen = os.time()
	local key = "p_" .. player.UserId
	local ok, err = pcall(function()
		store:SetAsync(key, data)
	end)
	if not ok then
		warn("[DataManager] Ошибка сохранения " .. key .. ": " .. tostring(err))
	end
	return ok
end

-- =====================================================================
-- Список админов (конфиг + DataStore, добавленные в игре)
-- =====================================================================
function DataManager.getAdmins()
	if adminCache then
		return adminCache
	end
	adminCache = {}
	for _, id in ipairs(Config.Admins) do
		adminCache[id] = true
	end
	if enabled and adminStore then
		local ok, list = pcall(function()
			return adminStore:GetAsync(ADMIN_KEY)
		end)
		if ok and type(list) == "table" then
			for _, id in ipairs(list) do
				adminCache[id] = true
			end
		end
	end
	return adminCache
end

local function persistAdmins()
	if not (enabled and adminStore and adminCache) then
		return
	end
	local list = {}
	for id in pairs(adminCache) do
		table.insert(list, id)
	end
	task.spawn(function()
		pcall(function()
			adminStore:SetAsync(ADMIN_KEY, list)
		end)
	end)
end

function DataManager.addAdmin(userId)
	local admins = DataManager.getAdmins()
	admins[userId] = true
	persistAdmins()
end

function DataManager.removeAdmin(userId)
	local admins = DataManager.getAdmins()
	admins[userId] = nil
	-- нельзя удалить админа из конфига через игру
	for _, id in ipairs(Config.Admins) do
		if id == userId then
			admins[userId] = true
			return false
		end
	end
	persistAdmins()
	return true
end

function DataManager.isAdmin(userId)
	local admins = DataManager.getAdmins()
	return admins[userId] == true
end

function DataManager.adminList()
	local admins = DataManager.getAdmins()
	local list = {}
	for id in pairs(admins) do
		table.insert(list, id)
	end
	table.sort(list)
	return list
end

return DataManager
