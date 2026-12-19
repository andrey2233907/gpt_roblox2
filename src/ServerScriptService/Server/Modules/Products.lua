-- Products: донат (Developer Products + Game Passes).
-- Деньги считаются от текущего дохода и ограничены долей от требования
-- перерождения — экономику донат не ломает.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config.GameConfig)
local NumberFormat = require(ReplicatedStorage.Config.NumberFormat)
local Economy = require(script.Parent.Economy)

local Products = {}

local ctx = nil

-- Сколько денег даст товар (одна и та же формула для UI и выдачи)
function Products.cashAmount(session, def)
	local req = Economy.rebirthRequirement(session.data.rebirths)
	local amount = math.max(def.minCash, session.income * def.incomeSeconds)
	local cap = math.max(req * def.capFraction, def.minCash)
	return math.floor(math.min(amount, cap))
end

local function findProductByRobuxId(productId)
	for _, def in ipairs(Config.Products) do
		if def.productId == productId then
			return def
		end
	end
	return nil
end

local function findPassByRobuxId(passId)
	for _, def in ipairs(Config.Gamepasses) do
		if def.passId == passId then
			return def
		end
	end
	return nil
end

-- =====================================================================
-- Загрузка купленных пассов при входе
-- =====================================================================
function Products.loadPasses(session)
	session.passes = session.passes or {}
	for _, def in ipairs(Config.Gamepasses) do
		if def.passId and def.passId > 0 then
			local ok, owned = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(session.player.UserId, def.passId)
			end)
			session.passes[def.id] = ok and owned or false
		else
			session.passes[def.id] = false
		end
	end
end

-- =====================================================================
-- Промпты покупки
-- =====================================================================
function Products.promptProduct(session, defId)
	local def = nil
	for _, p in ipairs(Config.Products) do
		if p.id == defId then
			def = p
			break
		end
	end
	if not def then
		ctx.notify(session, "Товар не найден", "error")
		return
	end
	if not def.productId or def.productId == 0 then
		ctx.notify(session, "Товар ещё не привязан в Roblox Dashboard (см. README)", "error")
		return
	end
	MarketplaceService:PromptProductPurchase(session.player, def.productId)
end

function Products.promptPass(session, defId)
	local def = nil
	for _, p in ipairs(Config.Gamepasses) do
		if p.id == defId then
			def = p
			break
		end
	end
	if not def then
		ctx.notify(session, "Пасс не найден", "error")
		return
	end
	if session.passes and session.passes[def.id] then
		ctx.notify(session, "У вас уже есть этот пасс", "info")
		return
	end
	if not def.passId or def.passId == 0 then
		ctx.notify(session, "Пасс ещё не привязан в Roblox Dashboard (см. README)", "error")
		return
	end
	MarketplaceService:PromptGamePassPurchase(session.player, def.passId)
end

-- =====================================================================
-- Выдача товара
-- =====================================================================
local function grantProduct(session, def)
	local amount = Products.cashAmount(session, def)
	session.data.money = session.data.money + amount
	session.data.earnedTotal = session.data.earnedTotal + amount
	ctx.notify(session, "Спасибо за поддержку! +" .. NumberFormat.format(amount) .. " бананов", "reward")
	Economy.computeIncome(session)
	ctx.pushState(session.player)
end

-- =====================================================================
-- Настройка
-- =====================================================================
function Products.setup(context)
	ctx = context

	MarketplaceService.ProcessReceipt = function(receiptInfo)
		local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local session = ctx.getSession(player)
		if not session then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		-- защита от повторной выдачи
		for _, id in ipairs(session.data.receipts) do
			if id == receiptInfo.PurchaseId then
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end
		local def = findProductByRobuxId(receiptInfo.ProductId)
		if not def then
			warn("[Products] Неизвестный ProductId: " .. tostring(receiptInfo.ProductId))
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		grantProduct(session, def)
		table.insert(session.data.receipts, receiptInfo.PurchaseId)
		if #session.data.receipts > 50 then
			table.remove(session.data.receipts, 1)
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		local session = ctx.getSession(player)
		if not session then
			return
		end
		local def = findPassByRobuxId(passId)
		if not def then
			return
		end
		session.passes = session.passes or {}
		session.passes[def.id] = true
		Economy.computeIncome(session)
		ctx.notify(session, "Пасс активирован: " .. def.name .. "!", "reward")
		ctx.pushState(player)
	end)
end

return Products
