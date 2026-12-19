-- Panels: все игровые окна и нижняя панель кнопок.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local NF = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("NumberFormat"))
local UiLib = require(script.Parent:WaitForChild("UiLib"))

local Theme = UiLib.Theme

local Panels = {}

local api -- { getState, getMoney, act, toast }
local panelLayer
local barLayer
local current = nil
local barButtons = {}
local autoBtn = nil
local rebirthBtn = nil
local glowTween = nil
local glowActive = false
local prevCanRebirth = false
local barStateSeen = false
local buildBar -- объявлено заранее: используется в Panels.init, определение ниже

-- =====================================================================
-- Основа
-- =====================================================================
local openers = {}

function Panels.init(opts)
	api = opts.api
	panelLayer = opts.panelGui
	barLayer = opts.barGui
	buildBar()
end

function Panels.close()
	if current then
		current.frame:Destroy()
		current = nil
	end
end

function Panels.toggle(name)
	if current and current.name == name then
		Panels.close()
		return
	end
	Panels.close()
	if not api.getState() then
		api.toast("Фабрика ещё загружается...", "info")
		return
	end
	local opener = openers[name]
	if opener then
		opener()
	end
end

function Panels.isOpen(name)
	return current ~= nil and current.name == name
end

local function setGlow(btn, on)
	if on and not glowActive then
		glowActive = true
		glowTween = TweenService:Create(
			btn,
			TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ BackgroundColor3 = Theme.accentDark }
		)
		glowTween:Play()
	elseif not on and glowActive then
		glowActive = false
		if glowTween then
			glowTween:Cancel()
		end
		btn.BackgroundColor3 = Theme.panelLight
	end
end

local function updateBar(S)
	-- видимость админ-кнопки
	if barButtons.admin then
		barButtons.admin.Visible = S.admin and true or false
	end
	-- авто-кнопка
	if autoBtn then
		local on = (S.autoBuy or 0) >= 1
		autoBtn.Text = on and "Авто: ВКЛ" or "Авто: ВЫКЛ"
		autoBtn.BackgroundColor3 = on and Theme.greenDark or Theme.panelLight
		autoBtn.TextColor3 = on and Color3.fromRGB(220, 255, 230) or Theme.text
	end
	-- подсветка перерождения
	if rebirthBtn then
		setGlow(rebirthBtn, S.canRebirth and true or false)
	end
	-- кнопка авто-менеджера видна всегда
	if autoBtn then
		autoBtn.Visible = true
	end
	-- всплывающее уведомление о готовности (только по переходу false -> true)
	if barStateSeen and S.canRebirth and not prevCanRebirth then
		api.toast("МОЖНО ПЕРЕРОЖДАТЬСЯ! Откройте меню «Перерождение»", "rebirth")
	end
	barStateSeen = true
	prevCanRebirth = S.canRebirth and true or false
end

function Panels.onState(S)
	updateBar(S)
	if current and current.update then
		current.update(S)
	end
end

-- =====================================================================
-- Хелперы окон
-- =====================================================================
-- Масштаб окна под ширину экрана (мобильные устройства)
local function fitToScreen(frame)
	local cam = workspace.CurrentCamera
	local vw = cam and cam.ViewportSize.X or 1200
	local scale = math.min(1, math.max(0.55, vw / 900))
	local us = Instance.new("UIScale")
	us.Scale = scale
	us.Parent = frame
	return us
end

local function makeWindow(title, subtitle)
	local frame = Instance.new("Frame")
	frame.Name = "Window"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(800, 540)
	frame.BackgroundColor3 = Theme.bg
	frame.BackgroundTransparency = 0.02
	frame.BorderSizePixel = 0
	UiLib.round(frame, 16)
	UiLib.stroke(frame, Theme.accent, 2, 0.35)

	UiLib.label(frame, title, {
		Position = UDim2.fromOffset(22, 12),
		Size = UDim2.new(1, -110, 0, 32),
		Font = Enum.Font.GothamBlack,
		TextSize = 24,
		TextColor3 = Theme.accent,
	})
	if subtitle then
		UiLib.label(frame, subtitle, {
			Position = UDim2.fromOffset(22, 44),
			Size = UDim2.new(1, -110, 0, 20),
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextColor3 = Theme.sub,
		})
	end

	local close = UiLib.button(frame, "X", {
		Position = UDim2.new(1, -54, 0, 12),
		Size = UDim2.fromOffset(42, 42),
		TextSize = 20,
		color = Theme.red,
	}, function()
		Panels.close()
	end)
	close.TextColor3 = Color3.fromRGB(255, 230, 230)

	local content = UiLib.scroll(frame, {
		Position = UDim2.fromOffset(16, subtitle and 74 or 56),
		Size = UDim2.new(1, -32, 1, subtitle and -92 or -74),
	})
	fitToScreen(frame)
	frame.Parent = panelLayer
	return frame, content
end

local function rowFrame(parent, height)
	local row = Instance.new("Frame")
	row.BackgroundColor3 = Theme.panel
	row.BorderSizePixel = 0
	row.Size = UDim2.new(1, -6, 0, height)
	UiLib.round(row, 10)
	row.Parent = parent
	return row
end

local STYLE_MAX = Color3.fromRGB(60, 60, 72)

local function styleAfford(btn, affordable, baseColor)
	btn.BackgroundColor3 = affordable and baseColor or STYLE_MAX
	btn.TextColor3 = affordable and Color3.fromRGB(22, 34, 22) or Theme.sub
	btn.Active = affordable
end

-- =====================================================================
-- МАГАЗИН ЗАРАБОТКА
-- =====================================================================
local function openMethods()
	local S = api.getState()
	local money = api.getMoney()
	local frame, content = makeWindow(
		"МАГАЗИН ЗАРАБОТКА",
		"Открывайте новые методы и прокачивайте существующие. Доход: "
			.. NF.format(S.income) .. "/сек"
	)
	local rows = {}

	for _, def in ipairs(Config.MethodList) do
		local row = rowFrame(content, 62)
		local nameL = UiLib.label(row, def.name, {
			Position = UDim2.fromOffset(14, 6),
			Size = UDim2.new(1, -176, 0, 26),
			TextSize = 17,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local subL = UiLib.label(row, "", {
			Position = UDim2.fromOffset(14, 32),
			Size = UDim2.new(1, -176, 0, 22),
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextColor3 = Theme.sub,
		})
		local btn = UiLib.button(row, "", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(146, 48),
			TextSize = 15,
		}, function()
			local st = api.getState()
			local lvl = st.methods[def.id] or 0
			if lvl >= 1 then
				api.act({ type = "upgrade", id = def.id })
			else
				api.act({ type = "unlock", id = def.id })
			end
		end)
		table.insert(rows, { def = def, name = nameL, sub = subL, btn = btn })
	end

	local function update(state)
		local m = api.getMoney()
		for _, r in ipairs(rows) do
			local def = r.def
			local lvl = state.methods[def.id] or 0
			local cost = state.methodCosts[def.id]
			if lvl >= Config.MaxMethodLevel then
				r.sub.Text = "Ур. " .. lvl .. " · +" .. NF.format(def.income * lvl) .. "/сек  ·  МАКС"
				r.btn.Text = "МАКС"
				styleAfford(r.btn, false, Theme.panelLight)
			elseif lvl >= 1 then
				r.sub.Text = "Ур. " .. lvl .. " · +" .. NF.format(def.income * lvl) .. "/сек"
				r.btn.Text = "Улучшить\n" .. NF.format(cost or 0)
				styleAfford(r.btn, m >= (cost or math.huge), Theme.green)
			else
				local locked = def.requires and not state.builds[def.requires]
				if locked then
					local reqDef = Config.Builds[def.requires]
					r.sub.Text = "Закрыто · нужна постройка «" .. (reqDef and reqDef.name or "?") .. "»"
					r.btn.Text = "Нужна\nпостройка"
					styleAfford(r.btn, false, STYLE_MAX)
				else
					r.sub.Text = "Закрыто · доход +" .. NF.format(def.income) .. "/сек"
					r.btn.Text = "Открыть\n" .. NF.format(cost or 0)
					styleAfford(r.btn, m >= (cost or math.huge), Theme.accent)
				end
			end
		end
	end

	update(S)
	current = { name = "methods", frame = frame, update = update }
end
openers.methods = openMethods

-- =====================================================================
-- ТЕРРИТОРИЯ (постройки)
-- =====================================================================
local function openBuilds()
	local S = api.getState()
	local frame, content = makeWindow(
		"ОБУСТРОЙСТВО ТЕРРИТОРИИ",
		"Постройки сохраняются навсегда (даже при перерождении) и дают +% к доходу. Всего бонус: +"
			.. math.floor((S.buildMult or 0) * 100) .. "%"
	)
	local rows = {}

	for _, def in ipairs(Config.BuildList) do
		local row = rowFrame(content, 62)
		UiLib.label(row, def.name, {
			Position = UDim2.fromOffset(14, 6),
			Size = UDim2.new(1, -176, 0, 26),
			TextSize = 17,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local subL = UiLib.label(row, "", {
			Position = UDim2.fromOffset(14, 32),
			Size = UDim2.new(1, -176, 0, 22),
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextColor3 = Theme.sub,
		})
		local btn = UiLib.button(row, "", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(146, 48),
			TextSize = 15,
		}, function()
			api.act({ type = "build", id = def.id })
		end)
		table.insert(rows, { def = def, sub = subL, btn = btn })
	end

	local function update(state)
		local m = api.getMoney()
		for _, r in ipairs(rows) do
			local def = r.def
			local owned = state.builds[def.id]
			local cost = state.buildCosts[def.id]
			if owned then
				r.sub.Text = "+" .. math.floor(def.incomeMult * 100) .. "% ко всему доходу · Построено"
				r.sub.TextColor3 = Theme.green
				r.btn.Text = "Готово"
				styleAfford(r.btn, false, STYLE_MAX)
			else
				r.sub.Text = "+" .. math.floor(def.incomeMult * 100) .. "% ко всему доходу"
				r.sub.TextColor3 = Theme.sub
				r.btn.Text = "Построить\n" .. NF.format(cost or 0)
				styleAfford(r.btn, m >= (cost or math.huge), Theme.accent)
			end
		end
	end

	update(S)
	current = { name = "builds", frame = frame, update = update }
end
openers.builds = openBuilds

-- =====================================================================
-- ПЕРЕРОЖДЕНИЕ
-- =====================================================================
local function openRebirth()
	local S = api.getState()
	local frame = Instance.new("Frame")
	frame.Name = "Window"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(560, 500)
	frame.BackgroundColor3 = Theme.bg
	frame.BorderSizePixel = 0
	UiLib.round(frame, 16)
	UiLib.stroke(frame, Theme.accent, 2, 0.35)
	fitToScreen(frame)
	frame.Parent = panelLayer

	UiLib.label(frame, "ПЕРЕРОЖДЕНИЕ", {
		Position = UDim2.fromOffset(22, 14),
		Size = UDim2.new(1, -100, 0, 34),
		Font = Enum.Font.GothamBlack,
		TextSize = 26,
		TextColor3 = Theme.accent,
	})
	UiLib.button(frame, "X", {
		Position = UDim2.new(1, -54, 0, 12),
		Size = UDim2.fromOffset(42, 42),
		TextSize = 20,
		color = Theme.red,
	}, function()
		Panels.close()
	end).TextColor3 = Color3.fromRGB(255, 230, 230)

	local info = UiLib.label(frame, "", {
		Position = UDim2.fromOffset(24, 64),
		Size = UDim2.new(1, -48, 0, 26),
		TextSize = 18,
		TextColor3 = Theme.text,
	})
	local reqL = UiLib.label(frame, "", {
		Position = UDim2.fromOffset(24, 94),
		Size = UDim2.new(1, -48, 0, 22),
		Font = Enum.Font.Gotham,
		TextSize = 15,
		TextColor3 = Theme.sub,
	})
	local barBg, barFill = UiLib.progress(frame, {
		Position = UDim2.fromOffset(24, 124),
		Size = UDim2.new(1, -48, 0, 26),
		fillColor = Theme.accent,
	})
	local progressL = UiLib.label(frame, "", {
		Position = UDim2.fromOffset(24, 124),
		Size = UDim2.new(1, -48, 0, 26),
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	UiLib.stroke(progressL, Color3.fromRGB(20, 20, 20), 3, 0.3)
	local gainL = UiLib.label(frame, "", {
		Position = UDim2.fromOffset(24, 162),
		Size = UDim2.new(1, -48, 0, 30),
		Font = Enum.Font.GothamBlack,
		TextSize = 20,
		TextColor3 = Theme.green,
	})
	local rulesL = UiLib.label(frame,
		"Сбрасывается: деньги и методы заработка.\n"
			.. "Сохраняется: постройки территории, очки перерождения, RP-улучшения, прогресс наград.\n"
			.. "Чем больше заработаете за забег — тем больше очков получите!",
		{
			Position = UDim2.fromOffset(24, 204),
			Size = UDim2.new(1, -48, 0, 90),
			Font = Enum.Font.Gotham,
			TextSize = 15,
			TextColor3 = Theme.sub,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		}
	)
	local btn = UiLib.button(frame, "ПЕРЕРОДИТЬСЯ", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 310),
		Size = UDim2.fromOffset(320, 64),
		TextSize = 24,
		color = Theme.green,
	}, function()
		api.act({ type = "rebirth" })
	end)
	btn.TextColor3 = Color3.fromRGB(20, 45, 25)

	local statsL = UiLib.label(frame, "", {
		Position = UDim2.fromOffset(24, 392),
		Size = UDim2.new(1, -48, 0, 80),
		Font = Enum.Font.Gotham,
		TextSize = 15,
		TextColor3 = Theme.sub,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
	})

	local function update(state)
		info.Text = "Перерождение #" .. state.rebirths .. "  ·  Очки перерождения: " .. state.rp
		reqL.Text = "Требование заработка за забег: " .. NF.format(state.earnedRun) .. " / " .. NF.format(state.rebirthReq)
		local frac = 0
		if state.rebirthReq > 0 then
			frac = math.min(1, state.earnedRun / state.rebirthReq)
		end
		barFill.Size = UDim2.fromScale(frac, 1)
		progressL.Text = math.floor(frac * 100) .. "%"
		gainL.Text = "Награда: +" .. state.rpGainPreview .. " очков перерождения"
		btn.Text = state.canRebirth and "ПЕРЕРОДИТЬСЯ" or "Ещё не хватает"
		btn.BackgroundColor3 = state.canRebirth and Theme.green or STYLE_MAX
		btn.TextColor3 = state.canRebirth and Color3.fromRGB(20, 45, 25) or Theme.sub
		btn.Active = state.canRebirth and true or false
		statsL.Text = "Всего перерождений: " .. state.rebirths
			.. "  ·  Всего очков получено: " .. state.rpTotal
			.. "\nЗаработано за всё время: " .. NF.format(state.earnedTotal)
			.. "  ·  Участок #" .. state.plotIndex
	end

	update(S)
	current = { name = "rebirth", frame = frame, update = update }
end
openers.rebirth = openRebirth

-- =====================================================================
-- RP-МАГАЗИН
-- =====================================================================
local function openRpShop()
	local S = api.getState()
	local frame, content = makeWindow(
		"МАГАЗИН ОЧКОВ ПЕРЕРОЖДЕНИЯ",
		"Очки даются за перерождения: " .. S.rp .. " RP доступно"
	)
	local rows = {}

	for _, def in ipairs(Config.RPUpgrades) do
		local row = rowFrame(content, 74)
		UiLib.label(row, def.name, {
			Position = UDim2.fromOffset(14, 6),
			Size = UDim2.new(1, -176, 0, 24),
			TextSize = 17,
		})
		local subL = UiLib.label(row, def.desc, {
			Position = UDim2.fromOffset(14, 30),
			Size = UDim2.new(1, -176, 0, 36),
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextColor3 = Theme.sub,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
		local btn = UiLib.button(row, "", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(146, 48),
			TextSize = 15,
		}, function()
			api.act({ type = "rp", id = def.id })
		end)
		table.insert(rows, { def = def, sub = subL, btn = btn })
	end

	local function update(state)
		for _, r in ipairs(rows) do
			local def = r.def
			local lvl = state.rpUp[def.id] or 0
			local cost = state.rpCosts[def.id]
			if lvl >= def.maxLevel then
				r.sub.Text = def.desc .. "  ·  Ур. " .. lvl .. "/" .. def.maxLevel .. " (МАКС)"
				r.btn.Text = "МАКС"
				styleAfford(r.btn, false, STYLE_MAX)
			else
				r.sub.Text = def.desc .. "  ·  Ур. " .. lvl .. "/" .. def.maxLevel
				r.btn.Text = cost .. " RP"
				styleAfford(r.btn, state.rp >= (cost or math.huge), Theme.blue)
			end
		end
	end

	update(S)
	current = { name = "rp", frame = frame, update = update }
end
openers.rp = openRpShop

-- =====================================================================
-- ДРУЗЬЯ
-- =====================================================================
local function openFriends()
	local S = api.getState()
	local frame, content = makeWindow("БОНУСЫ ЗА ДРУЗЕЙ", "Играйте с друзьями — получайте больше бананов!")

	local info = UiLib.label(content,
		"Каждый друг в том же сервере даёт +15% ко всему доходу (максимум 5 друзей, до +75%).\n"
			.. "Улучшение «Командный дух» увеличивает бонус за друга.",
		{
			Size = UDim2.new(1, -6, 0, 70),
			Font = Enum.Font.Gotham,
			TextSize = 16,
			TextColor3 = Theme.sub,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		}
	)
	local multL = UiLib.label(content, "", {
		Size = UDim2.new(1, -6, 0, 40),
		Font = Enum.Font.GothamBlack,
		TextSize = 22,
		TextColor3 = Theme.accent,
	})
	local listTitle = UiLib.label(content, "Друзья в этом сервере:", {
		Size = UDim2.new(1, -6, 0, 26),
		TextSize = 17,
	})
	local listL = UiLib.label(content, "", {
		Size = UDim2.new(1, -6, 0, 140),
		Font = Enum.Font.Gotham,
		TextSize = 16,
		TextColor3 = Theme.green,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
	})
	local breakdown = UiLib.label(content, "", {
		Size = UDim2.new(1, -6, 0, 150),
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = Theme.sub,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
	})

	local function update(state)
		multL.Text = "Сейчас: ×" .. string.format("%.2f", state.friendMult) .. " за друзей (друзей: "
			.. state.friendCount .. "/" .. Config.Friend.MaxFriends .. ")"
		if #state.friends > 0 then
			listL.Text = table.concat(state.friends, ", ")
		else
			listL.Text = "Пока никого — зовите друзей в игру!"
		end
		local rpMult = 1 + 0.25 * (state.rpUp.income or 0)
		breakdown.Text = "Текущий доход: " .. NF.format(state.income) .. "/сек\n"
			.. "Базовый доход методов: " .. NF.format(state.incomeBase) .. "/сек\n"
			.. "Множитель RP («Сила банана»): ×" .. string.format("%.2f", rpMult) .. "\n"
			.. "Множитель построек: + " .. math.floor((state.buildMult or 0) * 100) .. "%\n"
			.. "Множитель друзей: ×" .. string.format("%.2f", state.friendMult) .. "\n"
			.. "Пассы: ×" .. ((state.gamepasses.double_income and 2) or 1)
				.. ((state.gamepasses.vip and " ×1.15 VIP") or "")
	end

	update(S)
	current = { name = "friends", frame = frame, update = update }
end
openers.friends = openFriends

-- =====================================================================
-- ДОНАТ
-- =====================================================================
local function openDonate()
	local S = api.getState()
	local frame, content = makeWindow(
		"ПОДДЕРЖКА ФАБРИКИ",
		"Цены в Robux. Деньги считаются от вашего дохода и ограничены — экономику не сломают."
	)

	UiLib.label(content, "Бананы за Robux:", {
		Size = UDim2.new(1, -6, 0, 26),
		TextSize = 18,
		TextColor3 = Theme.accent,
		LayoutOrder = 1,
	})
	local productRows = {}
	for i, def in ipairs(Config.Products) do
		local row = rowFrame(content, 62)
		row.LayoutOrder = 1 + i
		UiLib.label(row, def.name, {
			Position = UDim2.fromOffset(14, 6),
			Size = UDim2.new(1, -200, 0, 26),
			TextSize = 17,
		})
		local subL = UiLib.label(row, "", {
			Position = UDim2.fromOffset(14, 32),
			Size = UDim2.new(1, -200, 0, 22),
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextColor3 = Theme.sub,
		})
		local btn = UiLib.button(row, def.price .. " R$", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(150, 46),
			TextSize = 17,
			color = Theme.accent,
		}, function()
			api.act({ type = "product", id = def.id })
		end)
		btn.TextColor3 = Color3.fromRGB(40, 32, 8)
		table.insert(productRows, { def = def, sub = subL })
	end

	UiLib.label(content, "Пассы (навсегда):", {
		Size = UDim2.new(1, -6, 0, 30),
		TextSize = 18,
		TextColor3 = Theme.accent,
		LayoutOrder = 100,
	})
	local passRows = {}
	for _, def in ipairs(Config.Gamepasses) do
		local row = rowFrame(content, 74)
		row.LayoutOrder = 101 + #passRows
		UiLib.label(row, def.name, {
			Position = UDim2.fromOffset(14, 6),
			Size = UDim2.new(1, -200, 0, 24),
			TextSize = 17,
		})
		local subL = UiLib.label(row, def.desc, {
			Position = UDim2.fromOffset(14, 30),
			Size = UDim2.new(1, -200, 0, 36),
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextColor3 = Theme.sub,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
		local btn = UiLib.button(row, def.price .. " R$", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(150, 46),
			TextSize = 17,
			color = Theme.accent,
		}, function()
			api.act({ type = "pass", id = def.id })
		end)
		btn.TextColor3 = Color3.fromRGB(40, 32, 8)
		table.insert(passRows, { def = def, sub = subL, btn = btn })
	end

	local function update(state)
		for _, r in ipairs(productRows) do
			local est = state.productEstimates and state.productEstimates[r.def.id]
			r.sub.Text = "≈ +" .. NF.format(est or 0) .. " бананов сразу"
		end
		for _, r in ipairs(passRows) do
			local owned = state.gamepasses and state.gamepasses[r.def.id]
			if owned then
				r.btn.Text = "Куплено ✓"
				r.btn.BackgroundColor3 = Theme.greenDark
				r.btn.TextColor3 = Color3.fromRGB(220, 255, 230)
				r.btn.Active = false
			end
		end
	end

	update(S)
	current = { name = "donate", frame = frame, update = update }
end
openers.donate = openDonate

-- =====================================================================
-- АДМИН-МЕНЮ
-- =====================================================================
local function openAdmin()
	local S = api.getState()
	if not (S and S.admin) then
		api.toast("Это меню только для админов", "error")
		return
	end
	local frame = Instance.new("Frame")
	frame.Name = "Window"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(760, 560)
	frame.BackgroundColor3 = Theme.bg
	frame.BorderSizePixel = 0
	UiLib.round(frame, 16)
	UiLib.stroke(frame, Color3.fromRGB(255, 120, 120), 2, 0.2)
	fitToScreen(frame)
	frame.Parent = panelLayer

	UiLib.label(frame, "👑 АДМИН-МЕНЮ", {
		Position = UDim2.fromOffset(22, 12),
		Size = UDim2.new(1, -110, 0, 32),
		Font = Enum.Font.GothamBlack,
		TextSize = 24,
		TextColor3 = Color3.fromRGB(255, 150, 150),
	})
	UiLib.button(frame, "X", {
		Position = UDim2.new(1, -54, 0, 12),
		Size = UDim2.fromOffset(42, 42),
		TextSize = 20,
		color = Theme.red,
	}, function()
		Panels.close()
	end).TextColor3 = Color3.fromRGB(255, 230, 230)

	-- сумма
	UiLib.label(frame, "Сумма / количество:", {
		Position = UDim2.fromOffset(22, 56),
		Size = UDim2.fromOffset(220, 22),
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = Theme.sub,
	})
	local amountBox = Instance.new("TextBox")
	amountBox.Position = UDim2.fromOffset(22, 80)
	amountBox.Size = UDim2.fromOffset(240, 40)
	amountBox.BackgroundColor3 = Theme.panel
	amountBox.Font = Enum.Font.GothamBold
	amountBox.TextSize = 18
	amountBox.TextColor3 = Theme.accent
	amountBox.PlaceholderText = "напр. 1.5M"
	amountBox.Text = "1M"
	amountBox.ClearTextOnFocus = false
	UiLib.round(amountBox, 8)
	amountBox.Parent = frame

	local presetValues = { "1K", "1M", "100M", "1B", "1T" }
	for i, v in ipairs(presetValues) do
		UiLib.button(frame, v, {
			Position = UDim2.fromOffset(274 + (i - 1) * 54, 80),
			Size = UDim2.fromOffset(48, 40),
			TextSize = 14,
			color = Theme.panelLight,
		}, function()
			amountBox.Text = v
		end)
	end

	-- список игроков
	UiLib.label(frame, "Игроки в сервере (выберите):", {
		Position = UDim2.fromOffset(22, 132),
		Size = UDim2.fromOffset(300, 22),
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = Theme.sub,
	})
	local playersScroll = UiLib.scroll(frame, {
		Position = UDim2.fromOffset(22, 158),
		Size = UDim2.fromOffset(330, 220),
		BackgroundColor3 = Theme.panelDark,
		BorderSizePixel = 0,
	})
	UiLib.round(playersScroll, 8)
	UiLib.pad(playersScroll, 6)

	local selectedLabel = UiLib.label(frame, "Выбран: —", {
		Position = UDim2.fromOffset(22, 386),
		Size = UDim2.fromOffset(330, 22),
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextColor3 = Theme.accent,
	})
	local selectedUserId = nil
	local selectedRowBtn = nil

	local function rebuildPlayers(state)
		for _, c in ipairs(playersScroll:GetChildren()) do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		selectedUserId = nil
		selectedRowBtn = nil
		selectedLabel.Text = "Выбран: —"
		for _, p in ipairs(state.players) do
			local row = Instance.new("Frame")
			row.BackgroundColor3 = Theme.panel
			row.Size = UDim2.new(1, -4, 0, 38)
			UiLib.round(row, 6)
			row.Parent = playersScroll
			local nameL = UiLib.label(row, p.displayName .. "  (" .. p.name .. ")", {
				Position = UDim2.fromOffset(10, 0),
				Size = UDim2.new(1, -20, 1, 0),
				Font = Enum.Font.Gotham,
				TextSize = 14,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local selectBtn = Instance.new("TextButton")
			selectBtn.BackgroundTransparency = 1
			selectBtn.Text = ""
			selectBtn.Size = UDim2.fromScale(1, 1)
			selectBtn.Parent = row
			selectBtn.MouseButton1Click:Connect(function()
				selectedUserId = p.userId
				selectedLabel.Text = "Выбран: " .. p.displayName
				if selectedRowBtn then
					selectedRowBtn.Parent.BackgroundColor3 = Theme.panel
				end
				selectedRowBtn = row
				row.BackgroundColor3 = Theme.accentDark
				nameL.TextColor3 = Color3.fromRGB(30, 26, 10)
			end)
		end
	end
	rebuildPlayers(S)

	local function adminAct(action, withAmount)
		if not selectedUserId then
			api.toast("Сначала выберите игрока", "error")
			return
		end
		local payload = { type = "admin", action = action, target = selectedUserId }
		if withAmount then
			payload.amount = amountBox.Text
		end
		api.act(payload)
	end

	-- кнопки действий
	local actions = {
		{ label = "Выдать деньги", action = "giveMoney", amount = true, color = Theme.green },
		{ label = "Задать деньги", action = "setMoney", amount = true, color = Theme.panelLight },
		{ label = "Выдать RP", action = "giveRP", amount = true, color = Theme.blue },
		{ label = "Телепорт ко мне", action = "toMe", amount = false, color = Theme.panelLight },
		{ label = "Заморозить", action = "freeze", amount = false, color = Theme.panelLight },
		{ label = "Кик", action = "kick", amount = false, color = Theme.red },
	}
	for i, a in ipairs(actions) do
		local col = (i - 1) % 3
		local rowIdx = math.floor((i - 1) / 3)
		local b = UiLib.button(frame, a.label, {
			Position = UDim2.fromOffset(380 + col * 124, 60 + rowIdx * 52),
			Size = UDim2.fromOffset(116, 44),
			TextSize = 14,
			color = a.color,
		}, function()
			adminAct(a.action, a.amount)
		end)
		if a.color == Theme.green then
			b.TextColor3 = Color3.fromRGB(22, 44, 26)
		elseif a.color == Theme.red then
			b.TextColor3 = Color3.fromRGB(255, 230, 230)
		end
	end

	UiLib.button(frame, "Выдать ВСЕМ игрокам", {
		Position = UDim2.fromOffset(380, 170),
		Size = UDim2.fromOffset(364, 44),
		TextSize = 16,
		color = Theme.accent,
	}, function()
		api.act({ type = "admin", action = "giveAll", amount = amountBox.Text })
	end).TextColor3 = Color3.fromRGB(40, 32, 8)

	-- управление админами
	UiLib.label(frame, "Список админов (ID):", {
		Position = UDim2.fromOffset(380, 230),
		Size = UDim2.fromOffset(300, 22),
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = Theme.sub,
	})
	local adminListL = UiLib.label(frame, "", {
		Position = UDim2.fromOffset(380, 254),
		Size = UDim2.fromOffset(364, 74),
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = Theme.accent,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
	})
	local adminBox = Instance.new("TextBox")
	adminBox.Position = UDim2.fromOffset(380, 336)
	adminBox.Size = UDim2.fromOffset(230, 40)
	adminBox.BackgroundColor3 = Theme.panel
	adminBox.Font = Enum.Font.GothamBold
	adminBox.TextSize = 16
	adminBox.TextColor3 = Theme.text
	adminBox.PlaceholderText = "ID или имя игрока"
	adminBox.Text = ""
	adminBox.ClearTextOnFocus = false
	UiLib.round(adminBox, 8)
	adminBox.Parent = frame

	UiLib.button(frame, "Добавить", {
		Position = UDim2.fromOffset(618, 336),
		Size = UDim2.fromOffset(62, 40),
		TextSize = 14,
		color = Theme.green,
	}, function()
		api.act({ type = "admin", action = "addAdmin", target = adminBox.Text })
	end).TextColor3 = Color3.fromRGB(22, 44, 26)
	UiLib.button(frame, "Удалить", {
		Position = UDim2.fromOffset(686, 336),
		Size = UDim2.fromOffset(58, 40),
		TextSize = 14,
		color = Theme.red,
	}, function()
		api.act({ type = "admin", action = "removeAdmin", target = adminBox.Text })
	end).TextColor3 = Color3.fromRGB(255, 230, 230)

	local hint = UiLib.label(frame,
		"Совет: добавляйте админов в список в игре — он сохраняется и виден всем админам.\n"
			.. "Также можно прописать ID в GameConfig.lua (Config.Admins).",
		{
			Position = UDim2.fromOffset(22, 480),
			Size = UDim2.new(1, -44, 0, 60),
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextColor3 = Theme.sub,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		}
	)

	local function update(state)
		if state.adminList then
			adminListL.Text = table.concat(state.adminList, ", ")
			if #state.adminList == 0 then
				adminListL.Text = "пусто"
			end
		end
		if #state.players > 0 and not selectedUserId then
			-- обновляем список игроков, если он изменился (вошёл/вышел)
			local needsRebuild = false
			for _, c in ipairs(playersScroll:GetChildren()) do
				if c:IsA("Frame") then
					needsRebuild = true
					break
				end
			end
			-- не перестраиваем, если игрок уже выбран — только при пустом списке строк
		end
	end

	update(S)
	current = { name = "admin", frame = frame, update = update }
end
openers.admin = openAdmin

-- =====================================================================
-- НИЖНЯЯ ПАНЕЛЬ
-- =====================================================================
buildBar = function()
	local frame = Instance.new("Frame")
	frame.Name = "BottomBar"
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Position = UDim2.new(0.5, 0, 1, -6)
	frame.Size = UDim2.fromOffset(0, 56)
	frame.AutomaticSize = Enum.AutomaticSize.X
	frame.BackgroundTransparency = 1
	UiLib.list(frame, 6, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	fitToScreen(frame)
	frame.Parent = barLayer

	local defs = {
		{ key = "methods", label = "Магазин", hint = "B" },
		{ key = "builds", label = "Территория", hint = "T" },
		{ key = "rebirth", label = "Перерождение" },
		{ key = "rp", label = "RP-магазин", hint = "U" },
		{ key = "friends", label = "Друзья", hint = "H" },
		{ key = "donate", label = "Донат" },
		{ key = "admin", label = "Админ", adminOnly = true },
	}
	for order, d in ipairs(defs) do
		local text = d.label .. (d.hint and ("\n[" .. d.hint .. "]") or "")
		local b = UiLib.button(frame, text, {
			Size = UDim2.fromOffset(116, 54),
			TextSize = 14,
			LayoutOrder = order,
		}, function()
			Panels.toggle(d.key)
		end)
		if d.adminOnly then
			b.Visible = false
		end
		barButtons[d.key] = b
		if d.key == "rebirth" then
			rebirthBtn = b
		end
	end

	-- кнопка авто-менеджера справа
	autoBtn = UiLib.button(barLayer, "Авто: ВЫКЛ", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -10, 1, -6),
		Size = UDim2.fromOffset(120, 44),
		TextSize = 14,
	}, function()
		api.act({ type = "autoBuy" })
	end)
	autoBtn.Visible = true -- состояние приходит в onState
end

-- показывать кнопку авто всегда (уровень RP влияет только на работу)
function Panels.setAutoVisible(visible)
	if autoBtn then
		autoBtn.Visible = visible
	end
end

return Panels
