-- ClientMain: HUD, тосты, горячие клавиши, синхронизация состояния.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local NF = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("NumberFormat"))
local UiLib = require(script.Parent:WaitForChild("UiLib"))
local Panels = require(script.Parent:WaitForChild("Panels"))

local Theme = UiLib.Theme
local player = Players.LocalPlayer

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Action = remotes:WaitForChild("Action")
local State = remotes:WaitForChild("State")
local Notify = remotes:WaitForChild("Notify")

local playerGui = player:WaitForChild("PlayerGui")

local S = nil            -- последнее состояние сервера
local displayMoney = 0   -- отображаемые деньги (с интерполяцией)
local prevRebirths = 0
local hasState = false

-- =====================================================================
-- ScreenGui
-- =====================================================================
local function makeGui(name, order)
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.ResetOnSpawn = false
	g.DisplayOrder = order
	g.IgnoreGuiInset = false
	g.Parent = playerGui
	return g
end

local hudGui = makeGui("BananaHUD", 5)
local barGui = makeGui("BananaBar", 6)
local panelGui = makeGui("BananaPanels", 10)
local overlayGui = makeGui("BananaOverlay", 20)
local toastGui = makeGui("BananaToasts", 30)

-- =====================================================================
-- HUD (левый верх)
-- =====================================================================
local hudTop = Instance.new("Frame")
hudTop.AnchorPoint = Vector2.new(0, 0)
hudTop.Position = UDim2.fromOffset(10, 10)
hudTop.Size = UDim2.fromOffset(380, 96)
hudTop.BackgroundColor3 = Theme.bg
hudTop.BackgroundTransparency = 0.15
hudTop.BorderSizePixel = 0
UiLib.round(hudTop, 12)
UiLib.stroke(hudTop, Theme.accent, 1, 0.6)
hudTop.Parent = hudGui

local moneyL = UiLib.label(hudTop, "...", {
	Position = UDim2.fromOffset(14, 6),
	Size = UDim2.new(1, -28, 0, 38),
	Font = Enum.Font.GothamBlack,
	TextSize = 32,
	TextColor3 = Theme.accent,
	TextXAlignment = Enum.TextXAlignment.Left,
})
local incomeL = UiLib.label(hudTop, "+0/сек", {
	Position = UDim2.fromOffset(14, 44),
	Size = UDim2.new(1, -28, 0, 20),
	Font = Enum.Font.Gotham,
	TextSize = 15,
	TextColor3 = Theme.green,
	TextXAlignment = Enum.TextXAlignment.Left,
})
local rebirthBarBg, rebirthBarFill = UiLib.progress(hudTop, {
	Position = UDim2.fromOffset(14, 70),
	Size = UDim2.new(1, -28, 0, 16),
	fillColor = Theme.accent,
})
local rebirthProgressL = UiLib.label(hudTop, "", {
	Position = UDim2.fromOffset(14, 70),
	Size = UDim2.new(1, -28, 0, 16),
	Font = Enum.Font.GothamBold,
	TextSize = 12,
	TextColor3 = Color3.new(1, 1, 1),
	TextXAlignment = Enum.TextXAlignment.Center,
})
UiLib.stroke(rebirthProgressL, Color3.fromRGB(20, 20, 20), 2, 0.4)

-- Правый верх
local hudRight = Instance.new("Frame")
hudRight.AnchorPoint = Vector2.new(1, 0)
hudRight.Position = UDim2.new(1, -10, 0, 10)
hudRight.Size = UDim2.fromOffset(300, 84)
hudRight.BackgroundColor3 = Theme.bg
hudRight.BackgroundTransparency = 0.15
hudRight.BorderSizePixel = 0
UiLib.round(hudRight, 12)
UiLib.stroke(hudRight, Theme.accent, 1, 0.6)
hudRight.Parent = hudGui

local rpL = UiLib.label(hudRight, "RP: 0 · Перерождений: 0", {
	Position = UDim2.fromOffset(12, 8),
	Size = UDim2.new(1, -24, 0, 26),
	Font = Enum.Font.GothamBlack,
	TextSize = 18,
	TextColor3 = Theme.accent,
	TextXAlignment = Enum.TextXAlignment.Right,
})
local rewardL = UiLib.label(hudRight, "", {
	Position = UDim2.fromOffset(12, 36),
	Size = UDim2.new(1, -24, 0, 20),
	Font = Enum.Font.Gotham,
	TextSize = 14,
	TextColor3 = Theme.green,
	TextXAlignment = Enum.TextXAlignment.Right,
})
local plotL = UiLib.label(hudRight, "", {
	Position = UDim2.fromOffset(12, 58),
	Size = UDim2.new(1, -24, 0, 20),
	Font = Enum.Font.Gotham,
	TextSize = 14,
	TextColor3 = Theme.sub,
	TextXAlignment = Enum.TextXAlignment.Right,
})

-- =====================================================================
-- Тосты (уведомления)
-- =====================================================================
local toastContainer = Instance.new("Frame")
toastContainer.AnchorPoint = Vector2.new(0.5, 0)
toastContainer.Position = UDim2.new(0.5, 0, 0, 14)
toastContainer.Size = UDim2.fromOffset(460, 0)
toastContainer.AutomaticSize = Enum.AutomaticSize.Y
toastContainer.BackgroundTransparency = 1
UiLib.list(toastContainer, 6, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top)
toastContainer.Parent = toastGui

local toastCount = 0
local toastOrder = 0

local TOAST_STYLES = {
	info = { bg = Theme.panel, fg = Theme.text },
	reward = { bg = Theme.greenDark, fg = Color3.fromRGB(225, 255, 232) },
	error = { bg = Color3.fromRGB(150, 48, 48), fg = Color3.fromRGB(255, 232, 232) },
	rebirth = { bg = Theme.accent, fg = Color3.fromRGB(45, 34, 6) },
}

local function toast(msg, kind)
	kind = kind or "info"
	local style = TOAST_STYLES[kind] or TOAST_STYLES.info
	toastOrder = toastOrder + 1

	local f = Instance.new("Frame")
	f.BackgroundColor3 = style.bg
	f.BorderSizePixel = 0
	f.Size = UDim2.fromOffset(440, 0)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.LayoutOrder = toastOrder
	UiLib.round(f, 10)
	UiLib.stroke(f, Theme.accent, 1, kind == "rebirth" and 0 or 0.7)

	local lbl = UiLib.label(f, msg, {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -28, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = kind == "rebirth" and Enum.Font.GothamBlack or Enum.Font.GothamBold,
		TextSize = kind == "rebirth" and 20 or 16,
		TextColor3 = style.fg,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	lbl.Size = UDim2.new(1, -28, 0, 0)
	lbl.AutomaticSize = Enum.AutomaticSize.Y
	f.Parent = toastContainer

	-- появление
	local scale = Instance.new("UIScale")
	scale.Scale = 0.7
	scale.Parent = f
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()

	toastCount = toastCount + 1
	if toastCount > 6 then
		local oldest = nil
		for _, child in ipairs(toastContainer:GetChildren()) do
			if child:IsA("Frame") and (not oldest or child.LayoutOrder < oldest.LayoutOrder) then
				oldest = child
			end
		end
		if oldest then
			oldest:Destroy()
		end
	end

	task.delay(4, function()
		if f.Parent then
			local t = TweenService:Create(f, TweenInfo.new(0.3), { BackgroundTransparency = 1 })
			local t2 = TweenService:Create(lbl, TweenInfo.new(0.3), { TextTransparency = 1 })
			t:Play()
			t2:Play()
			t.Completed:Wait()
			f:Destroy()
		end
	end)
end

-- =====================================================================
-- Всплывающее окно оффлайн-заработка
-- =====================================================================
local function showOfflinePopup(amount)
	local overlay = Instance.new("Frame")
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.new(0, 0, 0)
	overlay.BackgroundTransparency = 0.5
	overlay.BorderSizePixel = 0
	overlay.Parent = overlayGui

	local win = Instance.new("Frame")
	win.AnchorPoint = Vector2.new(0.5, 0.5)
	win.Position = UDim2.fromScale(0.5, 0.5)
	win.Size = UDim2.fromOffset(460, 240)
	win.BackgroundColor3 = Theme.bg
	win.BorderSizePixel = 0
	UiLib.round(win, 16)
	UiLib.stroke(win, Theme.accent, 2, 0.2)
	win.Parent = overlay

	UiLib.label(win, "ОФФЛАЙН-ЗАРАБОТОК", {
		Position = UDim2.fromOffset(20, 20),
		Size = UDim2.new(1, -40, 0, 34),
		Font = Enum.Font.GothamBlack,
		TextSize = 24,
		TextColor3 = Theme.accent,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	UiLib.label(win, "Пока вас не было, фабрика работала без вас и заработала:", {
		Position = UDim2.fromOffset(24, 64),
		Size = UDim2.new(1, -48, 0, 44),
		Font = Enum.Font.Gotham,
		TextSize = 16,
		TextColor3 = Theme.sub,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	UiLib.label(win, "+" .. NF.format(amount) .. " бананов", {
		Position = UDim2.fromOffset(24, 110),
		Size = UDim2.new(1, -48, 0, 40),
		Font = Enum.Font.GothamBlack,
		TextSize = 30,
		TextColor3 = Theme.green,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local btn = UiLib.button(win, "ЗАБРАТЬ", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 166),
		Size = UDim2.fromOffset(220, 52),
		TextSize = 22,
		color = Theme.green,
	}, function()
		Action:FireServer({ type = "ackOffline" })
		overlay:Destroy()
	end)
	btn.TextColor3 = Color3.fromRGB(20, 45, 25)
end

-- =====================================================================
-- Эффект перерождения
-- =====================================================================
local function playRebirthFlash(rebirthNumber)
	task.spawn(function()
		local flash = Instance.new("Frame")
		flash.Size = UDim2.fromScale(1, 1)
		flash.BackgroundColor3 = Theme.accent
		flash.BackgroundTransparency = 1
		flash.BorderSizePixel = 0
		flash.Parent = overlayGui

		local lbl = Instance.new("TextLabel")
		lbl.AnchorPoint = Vector2.new(0.5, 0.5)
		lbl.Position = UDim2.fromScale(0.5, 0.5)
		lbl.Size = UDim2.fromOffset(600, 120)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBlack
		lbl.TextSize = 64
		lbl.TextColor3 = Color3.fromRGB(50, 38, 4)
		lbl.Text = "ПЕРЕРОЖДЕНИЕ #" .. rebirthNumber .. "!"
		lbl.TextStrokeColor3 = Color3.new(1, 1, 1)
		lbl.TextStrokeTransparency = 0.4
		lbl.Parent = flash

		local scale = Instance.new("UIScale")
		scale.Scale = 0.3
		scale.Parent = lbl

		TweenService:Create(flash, TweenInfo.new(0.25), { BackgroundTransparency = 0.35 }):Play()
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		task.wait(1.4)
		TweenService:Create(flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		local out = TweenService:Create(lbl, TweenInfo.new(0.5), { TextTransparency = 1 })
		out:Play()
		out.Completed:Wait()
		flash:Destroy()
	end)
end

-- =====================================================================
-- Обработка состояния
-- =====================================================================
local function onState(payload)
	local prev = S
	S = payload

	-- деньги: интерполируем от серверного времени
	local now = workspace:GetServerTimeNow()
	displayMoney = payload.money + (payload.income or 0) * math.max(0, now - (payload.serverTime or now))

	if not hasState then
		hasState = true
		if payload.offlinePending and payload.offlinePending > 0 then
			showOfflinePopup(payload.offlinePending)
		end
		prevRebirths = payload.rebirths or 0
	elseif payload.rebirths and payload.rebirths > prevRebirths then
		playRebirthFlash(payload.rebirths)
		prevRebirths = payload.rebirths
	end

	Panels.onState(payload)
end

State.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	local ok, err = pcall(onState, payload)
	if not ok then
		warn("[Client] Ошибка обработки состояния: " .. tostring(err))
	end
end)

Notify.OnClientEvent:Connect(function(payload)
	if type(payload) == "table" and payload.msg then
		toast(payload.msg, payload.kind)
	elseif type(payload) == "string" then
		toast(payload, "info")
	end
end)

-- =====================================================================
-- API для панелей
-- =====================================================================
local api = {
	getState = function()
		return S
	end,
	getMoney = function()
		return displayMoney
	end,
	act = function(tbl)
		Action:FireServer(tbl)
	end,
	toast = toast,
}

Panels.init({
	api = api,
	panelGui = panelGui,
	barGui = barGui,
})

-- =====================================================================
-- Горячие клавиши
-- =====================================================================
local hotkeys = {
	[Enum.KeyCode.B] = "methods",
	[Enum.KeyCode.T] = "builds",
	[Enum.KeyCode.U] = "rp",
	[Enum.KeyCode.H] = "friends",
	[Enum.KeyCode.G] = "donate",
	[Enum.KeyCode.R] = "rebirth",
}

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.Escape then
		Panels.close()
		return
	end
	local panel = hotkeys[input.KeyCode]
	if panel then
		Panels.toggle(panel)
	end
end)

-- =====================================================================
-- Живое обновление HUD
-- =====================================================================
local function fmtTime(seconds)
	seconds = math.max(0, math.floor(seconds))
	local m = math.floor(seconds / 60)
	local s = seconds % 60
	return m .. ":" .. string.format("%02d", s)
end

local hudAccum = 0
RunService.RenderStepped:Connect(function(dt)
	if not S then
		return
	end
	hudAccum = hudAccum + dt
	if hudAccum < 0.1 then
		return
	end
	hudAccum = 0

	local now = workspace:GetServerTimeNow()
	local est = S.money + (S.income or 0) * math.max(0, now - (S.serverTime or now))
	displayMoney = est

	moneyL.Text = NF.format(est)
	incomeL.Text = "+" .. NF.format(S.income or 0) .. "/сек"

	local frac = 0
	if S.rebirthReq and S.rebirthReq > 0 then
		frac = math.min(1, (S.earnedRun or 0) / S.rebirthReq)
	end
	rebirthBarFill.Size = UDim2.fromScale(frac, 1)
	rebirthProgressL.Text = NF.format(S.earnedRun or 0) .. " / " .. NF.format(S.rebirthReq or 0)
		.. "  (" .. math.floor(frac * 100) .. "%)"

	rpL.Text = "RP: " .. (S.rp or 0) .. " · Перерождений: " .. (S.rebirths or 0)

	local playTime = (S.playTime or 0) + math.max(0, now - (S.serverTime or now))
	local remain = (S.nextRewardAt or 0) - playTime
	if remain > 0 then
		rewardL.Text = "Награда за время: " .. fmtTime(remain) .. " (+" .. NF.format(S.nextRewardAmount or 0) .. ")"
	else
		rewardL.Text = "Награда за время: готова!"
	end
	plotL.Text = "Участок #" .. (S.plotIndex or 0)
end)

-- =====================================================================
-- Старт
-- =====================================================================
Action:FireServer({ type = "hello" })

task.spawn(function()
	while true do
		task.wait(15)
		if hasState then
			Action:FireServer({ type = "hello" })
		end
	end
end)

print("[Client] Банановая фабрика загружена")
