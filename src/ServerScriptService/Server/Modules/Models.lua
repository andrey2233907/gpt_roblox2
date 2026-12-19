-- Models: процедурные модели построек и способов заработка.
-- Всё строится из простых деталей, внешние ассеты не нужны.
local Models = {}

local PartType = Enum.PartType
local Material = Enum.Material

local PAL = {
	brown = Color3.fromRGB(120, 78, 45),
	darkBrown = Color3.fromRGB(88, 56, 34),
	wood = Color3.fromRGB(150, 100, 62),
	green = Color3.fromRGB(72, 168, 82),
	darkGreen = Color3.fromRGB(44, 118, 58),
	yellow = Color3.fromRGB(255, 214, 64),
	red = Color3.fromRGB(206, 72, 72),
	darkRed = Color3.fromRGB(150, 62, 58),
	blue = Color3.fromRGB(74, 132, 220),
	water = Color3.fromRGB(84, 164, 242),
	sky = Color3.fromRGB(120, 205, 255),
	gray = Color3.fromRGB(152, 152, 158),
	lightGray = Color3.fromRGB(205, 205, 212),
	darkGray = Color3.fromRGB(72, 72, 80),
	white = Color3.fromRGB(236, 236, 242),
	gold = Color3.fromRGB(255, 196, 62),
	dimGold = Color3.fromRGB(206, 164, 78),
	neonCyan = Color3.fromRGB(80, 240, 255),
	neonGreen = Color3.fromRGB(120, 255, 140),
	neonPurple = Color3.fromRGB(202, 120, 255),
	neonOrange = Color3.fromRGB(255, 152, 62),
	neonPink = Color3.fromRGB(255, 110, 200),
	neonYellow = Color3.fromRGB(255, 240, 90),
	rock = Color3.fromRGB(120, 118, 112),
}

local function add(m, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = props.size
	local cf = CFrame.new(props.pos[1], props.pos[2], props.pos[3])
	local rot = props.rot
	if rot then
		cf = cf * CFrame.Angles(math.rad(rot[1] or 0), math.rad(rot[2] or 0), math.rad(rot[3] or 0))
	end
	p.CFrame = cf
	p.Color = props.color or PAL.gray
	p.Material = props.material or Material.SmoothPlastic
	p.Transparency = props.transparency or 0
	if props.shape then
		p.Shape = props.shape
	end
	if props.name then
		p.Name = props.name
	end
	p.Parent = m
	return p
end

-- Параллелепипед
local function box(m, sx, sy, sz, x, y, z, color, opts)
	opts = opts or {}
	return add(m, {
		size = Vector3.new(sx, sy, sz), pos = { x, y, z }, rot = opts.rot,
		color = color, material = opts.material, transparency = opts.transparency, name = opts.name,
	})
end

-- Сфера
local function ball(m, d, x, y, z, color, opts)
	opts = opts or {}
	return add(m, {
		size = Vector3.new(d, d, d), pos = { x, y, z }, rot = opts.rot,
		color = color, shape = PartType.Ball,
		material = opts.material, transparency = opts.transparency, name = opts.name,
	})
end

-- Цилиндр: ось вдоль X, либо vertical=true (вдоль Y)
local function cyl(m, length, dia, x, y, z, color, opts)
	opts = opts or {}
	local rot = opts.rot
	if opts.vertical and not rot then
		rot = { 0, 0, 90 }
	end
	return add(m, {
		size = Vector3.new(length, dia, dia), pos = { x, y, z }, rot = rot,
		color = color, shape = PartType.Cylinder,
		material = opts.material, transparency = opts.transparency, name = opts.name,
	})
end

local function surfaceText(part, text, textColor, bg)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(700, 200)
	sg.Parent = part
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = bg and 0 or 1
	if bg then
		tl.BackgroundColor3 = bg
	end
	tl.TextColor3 = textColor or Color3.new(1, 1, 1)
	tl.Font = Enum.Font.GothamBold
	tl.TextScaled = true
	tl.Text = text
	tl.Parent = sg
	return tl
end

-- =====================================================================
-- СТИЛИ
-- =====================================================================
local styles = {}

-- Пальма
styles.palm = function(m, s, c)
	cyl(m, 9 * s, 1.2 * s, 0, 4.5 * s, 0, PAL.brown, { vertical = true })
	cyl(m, 1.6 * s, 7.4 * s, 0, 9.4 * s, 0, PAL.green, { vertical = true })
	cyl(m, 1.2 * s, 5.2 * s, 0, 10.6 * s, 0, PAL.darkGreen, { vertical = true })
	ball(m, 3.6 * s, 0, 11.4 * s, 0, PAL.green)
	ball(m, 1.3 * s, 1.7 * s, 8.7 * s, 1.0 * s, PAL.neonYellow)
	ball(m, 1.3 * s, -1.5 * s, 8.5 * s, 1.2 * s, PAL.neonYellow)
	ball(m, 1.2 * s, 0.4 * s, 8.3 * s, -1.8 * s, PAL.neonYellow)
end

-- Тележка
styles.cart = function(m, s, c)
	box(m, 5 * s, 2.6 * s, 8 * s, 0, 2.9 * s, 0, c or PAL.wood)
	box(m, 5.4 * s, 0.5 * s, 8.4 * s, 0, 4.3 * s, 0, PAL.darkBrown)
	for _, sx in ipairs({ -2.6, 2.6 }) do
		for _, sz in ipairs({ -2.6, 2.6 }) do
			cyl(m, 0.7 * s, 2.2 * s, sx * s, 1.1 * s, sz * s, PAL.darkGray)
		end
	end
	box(m, 0.4 * s, 0.4 * s, 4 * s, 0, 4.6 * s, -6 * s, PAL.darkBrown, { rot = { -28, 0, 0 } })
	ball(m, 3 * s, 0, 5.6 * s, 0.6 * s, PAL.neonYellow)
	ball(m, 2 * s, -1.2 * s, 5.2 * s, -1.6 * s, PAL.yellow)
	ball(m, 2 * s, 1.4 * s, 5.2 * s, -1.2 * s, PAL.yellow)
end

-- Стойка с соком
styles.stand = function(m, s, c)
	box(m, 7 * s, 0.4 * s, 5 * s, 0, 0.2 * s, 0, PAL.darkBrown)
	box(m, 6 * s, 2.4 * s, 1.2 * s, 0, 1.6 * s, 1.7 * s, PAL.wood)
	box(m, 6 * s, 4 * s, 0.4 * s, 0, 2.4 * s, -2.1 * s, c or PAL.yellow)
	box(m, 0.3 * s, 4.6 * s, 0.3 * s, -3 * s, 2.3 * s, 1.9 * s, PAL.darkBrown)
	box(m, 0.3 * s, 4.6 * s, 0.3 * s, 3 * s, 2.3 * s, 1.9 * s, PAL.darkBrown)
	box(m, 7.6 * s, 0.4 * s, 5.6 * s, 0, 4.7 * s, 0, PAL.red)
	box(m, 7.6 * s, 0.3 * s, 1.4 * s, 0, 4.2 * s, 2.9 * s, PAL.white, { rot = { -18, 0, 0 } })
	box(m, 4.4 * s, 1 * s, 0.3 * s, 0, 5.5 * s, -1.6 * s, PAL.neonYellow)
	for i = -1, 1 do
		cyl(m, 1 * s, 0.6 * s, i * 1.4 * s, 3.1 * s, 1.7 * s, PAL.neonOrange, { vertical = true })
	end
end

-- Пекарня
styles.house = function(m, s, c)
	box(m, 8 * s, 6 * s, 7 * s, 0, 3 * s, 0, c or PAL.wood)
	box(m, 8.8 * s, 0.4 * s, 4.6 * s, 0, 7 * s, -1.9 * s, PAL.darkRed, { rot = { -32, 0, 0 } })
	box(m, 8.8 * s, 0.4 * s, 4.6 * s, 0, 7 * s, 1.9 * s, PAL.darkRed, { rot = { 32, 0, 0 } })
	box(m, 1.9 * s, 3 * s, 0.3 * s, 0, 1.5 * s, 3.6 * s, PAL.darkBrown)
	box(m, 1.5 * s, 1.5 * s, 0.2 * s, -2.5 * s, 3.4 * s, 3.6 * s, PAL.neonYellow)
	box(m, 1.5 * s, 1.5 * s, 0.2 * s, 2.5 * s, 3.4 * s, 3.6 * s, PAL.neonYellow)
	box(m, 3.4 * s, 0.9 * s, 0.2 * s, 0, 4.8 * s, 3.6 * s, PAL.neonYellow)
	box(m, 1.1 * s, 3.4 * s, 1.1 * s, 2.6 * s, 7.8 * s, -2 * s, PAL.gray)
	ball(m, 1.6 * s, 2.6 * s, 9.8 * s, -2 * s, PAL.lightGray, { transparency = 0.4 })
	ball(m, 2.1 * s, 2.6 * s, 11 * s, -2 * s, PAL.lightGray, { transparency = 0.55 })
end

-- Кафе (двухэтажное)
styles.house2 = function(m, s, c)
	box(m, 9 * s, 5 * s, 8 * s, 0, 2.5 * s, 0, c or PAL.pink or Color3.fromRGB(255, 150, 175))
	box(m, 7.5 * s, 4 * s, 6.5 * s, 0, 7 * s, 0, c or Color3.fromRGB(255, 170, 190))
	box(m, 8.4 * s, 0.4 * s, 5.4 * s, 0, 9.4 * s, -1.4 * s, PAL.darkRed, { rot = { -30, 0, 0 } })
	box(m, 8.4 * s, 0.4 * s, 5.4 * s, 0, 9.4 * s, 1.4 * s, PAL.darkRed, { rot = { 30, 0, 0 } })
	box(m, 9.6 * s, 0.3 * s, 1.6 * s, 0, 4.5 * s, 4.4 * s, PAL.red, { rot = { -16, 0, 0 } })
	box(m, 2 * s, 3.2 * s, 0.3 * s, 0, 1.6 * s, 4.1 * s, PAL.darkBrown)
	box(m, 1.5 * s, 1.5 * s, 0.2 * s, -3 * s, 3 * s, 4.1 * s, PAL.neonCyan)
	box(m, 1.5 * s, 1.5 * s, 0.2 * s, 3 * s, 3 * s, 4.1 * s, PAL.neonCyan)
	box(m, 1.4 * s, 1.4 * s, 0.2 * s, -2 * s, 7.2 * s, 3.3 * s, PAL.neonYellow)
	box(m, 1.4 * s, 1.4 * s, 0.2 * s, 2 * s, 7.2 * s, 3.3 * s, PAL.neonYellow)
	box(m, 5 * s, 1.2 * s, 0.3 * s, 0, 8.6 * s, 3.3 * s, PAL.neonYellow)
	ball(m, 1.4 * s, 0, 10.6 * s, 0, PAL.neonPink)
end

-- Фабрика
styles.factory = function(m, s, c)
	box(m, 14 * s, 7 * s, 10 * s, 0, 3.5 * s, 0, PAL.gray)
	box(m, 8 * s, 3.5 * s, 6 * s, 0, 8.7 * s, 0, PAL.lightGray)
	box(m, 14.4 * s, 0.6 * s, 10.4 * s, 0, 7.3 * s, 0, c or PAL.gold)
	for _, sx in ipairs({ -4.5, 4.5 }) do
		cyl(m, 6 * s, 1.7 * s, sx * s, 10.5 * s, -3 * s, PAL.darkGray, { vertical = true })
		ball(m, 2 * s, sx * s, 14 * s, -3 * s, PAL.lightGray, { transparency = 0.5 })
		ball(m, 2.6 * s, sx * s, 15.6 * s, -3 * s, PAL.lightGray, { transparency = 0.65 })
	end
	for i = -1, 1 do
		box(m, 1.8 * s, 1.8 * s, 0.2 * s, i * 3.4 * s, 4.4 * s, 5.1 * s, PAL.neonCyan)
	end
	box(m, 3 * s, 3.6 * s, 0.3 * s, 0, 1.8 * s, 5.1 * s, PAL.darkGray)
end

-- Завод чипов (фабрика + силосы)
styles.factorySilo = function(m, s, c)
	box(m, 11 * s, 6.5 * s, 8 * s, -2 * s, 3.25 * s, 0, PAL.gray)
	box(m, 11.4 * s, 0.6 * s, 8.4 * s, -2 * s, 6.8 * s, 0, c or PAL.neonOrange)
	for _, sz in ipairs({ -2.2, 2.2 }) do
		cyl(m, 9 * s, 2.8 * s, 6.5 * s, 4.5 * s, sz * s, PAL.lightGray, { vertical = true })
		ball(m, 2.8 * s, 6.5 * s, 9.2 * s, sz * s, PAL.lightGray)
	end
	box(m, 2.4 * s, 1.1 * s, 1.1 * s, 4.4 * s, 7.4 * s, 0, PAL.darkGray)
	for i = -1, 1 do
		box(m, 1.6 * s, 1.6 * s, 0.2 * s, -2 + i * 3 * s, 4 * s, 4.1 * s, PAL.neonYellow)
	end
	box(m, 2.6 * s, 3.2 * s, 0.3 * s, -2 * s, 1.6 * s, 4.1 * s, PAL.darkGray)
end

-- Лаборатория мороженого (купол)
styles.lab = function(m, s, c)
	cyl(m, 1.3 * s, 10.4 * s, 0, 0.65 * s, 0, PAL.gray, { vertical = true })
	ball(m, 8.4 * s, 0, 3.3 * s, 0, c or PAL.sky, { transparency = 0.35 })
	cyl(m, 0.4 * s, 11 * s, 0, 1.2 * s, 0, PAL.neonCyan, { vertical = true, transparency = 0.2 })
	for i = 0, 2 do
		local a = i * 2.094
		cyl(m, 3 * s, 0.7 * s, math.cos(a) * 4.4 * s, 4.6 * s, math.sin(a) * 4.4 * s, PAL.neonPink, { vertical = true, transparency = 0.25 })
	end
	cyl(m, 2.6 * s, 0.3 * s, 0, 7.6 * s, 0, PAL.darkGray, { vertical = true })
	ball(m, 1 * s, 0, 9.2 * s, 0, PAL.neonPink)
end

-- Космодром
styles.spaceport = function(m, s, c)
	box(m, 14 * s, 1 * s, 14 * s, 0, 0.5 * s, 0, PAL.gray)
	cyl(m, 0.3 * s, 10 * s, 0, 1.15 * s, 0, PAL.darkGray, { vertical = true })
	box(m, 1 * s, 0.15 * s, 4.6 * s, -1.8 * s, 1.35 * s, 0, PAL.white)
	box(m, 1 * s, 0.15 * s, 4.6 * s, 1.8 * s, 1.35 * s, 0, PAL.white)
	box(m, 4.6 * s, 0.15 * s, 1.1 * s, 0, 1.35 * s, 0, PAL.white)
	cyl(m, 9 * s, 2.7 * s, 0, 5.9 * s, 0, PAL.white, { vertical = true })
	ball(m, 2.7 * s, 0, 10.6 * s, 0, PAL.red)
	for i = 0, 2 do
		local a = i * 2.094
		box(m, 0.3 * s, 2.6 * s, 1.7 * s, math.sin(a) * 1.9 * s, 2.7 * s, math.cos(a) * 1.9 * s, PAL.red, { rot = { 0, math.deg(a), 0 } })
	end
	ball(m, 1.8 * s, 0, 1.7 * s, 0, PAL.neonOrange, { transparency = 0.35 })
	ball(m, 1.2 * s, 0, 0.9 * s, 0, PAL.neonYellow, { transparency = 0.3 })
end

-- Ракета
styles.rocket = function(m, s, c)
	cyl(m, 12 * s, 3.3 * s, 0, 6.6 * s, 0, PAL.white, { vertical = true })
	cyl(m, 0.9 * s, 3.4 * s, 0, 8.8 * s, 0, PAL.red, { vertical = true })
	ball(m, 3.3 * s, 0, 12.9 * s, 0, PAL.red)
	ball(m, 1.1 * s, 0, 9.4 * s, 1.7 * s, PAL.neonCyan)
	for i = 0, 3 do
		local a = i * 1.5708
		box(m, 0.4 * s, 3 * s, 2 * s, math.sin(a) * 2.1 * s, 2.1 * s, math.cos(a) * 2.1 * s, PAL.red, { rot = { 0, math.deg(a), 0 } })
	end
	ball(m, 2.2 * s, 0, 0.9 * s, 0, PAL.neonOrange, { transparency = 0.35 })
	ball(m, 1.5 * s, 0, 0.2 * s, 0, PAL.neonYellow, { transparency = 0.4 })
end

-- Орбитальная станция
styles.station = function(m, s, c)
	cyl(m, 11 * s, 4.2 * s, 0, 6 * s, 0, PAL.lightGray)
	ball(m, 4.2 * s, 5.6 * s, 6 * s, 0, PAL.white)
	for _, sx in ipairs({ -1, 1 }) do
		box(m, 5 * s, 0.2 * s, 7 * s, sx * 8.4 * s, 6.4 * s, 0, PAL.neonCyan, { transparency = 0.3 })
		box(m, 2.4 * s, 0.3 * s, 0.3 * s, sx * 5.6 * s, 6.2 * s, 0, PAL.darkGray)
	end
	ball(m, 2.2 * s, 0, 3.4 * s, 0, PAL.darkGray)
	cyl(m, 3 * s, 0.3 * s, 0, 8.8 * s, 0, PAL.darkGray, { vertical = true })
	ball(m, 1 * s, 0, 10.5 * s, 0, PAL.neonPink)
	for i = 0, 2 do
		local a = i * 2.094
		ball(m, 1.1 * s, math.cos(a) * 3 * s, 6 * s + math.sin(a) * 3 * s, 0, PAL.neonYellow)
	end
end

-- Лунная шахта
styles.mine = function(m, s, c)
	ball(m, 6 * s, 0, 1.3 * s, 0, PAL.rock)
	ball(m, 4.4 * s, 3.8 * s, 1 * s, 2.6 * s, PAL.rock)
	ball(m, 3.8 * s, -3.4 * s, 0.9 * s, -2.2 * s, PAL.lightGray)
	box(m, 0.8 * s, 9 * s, 0.8 * s, -5.4 * s, 4.5 * s, 0, PAL.darkGray)
	box(m, 7 * s, 0.7 * s, 0.7 * s, -2.2 * s, 8.8 * s, 0, PAL.darkGray)
	box(m, 0.15 * s, 3.2 * s, 0.15 * s, 1.1 * s, 7.1 * s, 0, PAL.darkGray)
	box(m, 1.1 * s, 1.1 * s, 1.1 * s, 1.1 * s, 5.2 * s, 0, PAL.gold)
	for _, p in ipairs({ { 1.6, 1.4, 1.4 }, { -1.8, 1.2, 1.2 }, { 0.4, 1.2, -2.4 } }) do
		ball(m, p[3] * s, p[1] * s, p[2] * s, p[4] and p[4] * s or 0, PAL.neonYellow)
	end
end

-- Завод нано-бананов
styles.lab2 = function(m, s, c)
	cyl(m, 1.3 * s, 9.4 * s, 0, 0.65 * s, 0, PAL.darkGray, { vertical = true })
	cyl(m, 6 * s, 3.2 * s, 0, 3.6 * s, 0, PAL.gray, { vertical = true })
	ball(m, 3.6 * s, 0, 7.2 * s, 0, c or PAL.neonPurple, { transparency = 0.3 })
	cyl(m, 0.3 * s, 10.2 * s, 0, 5.6 * s, 0, PAL.neonPurple, { vertical = true, transparency = 0.45 })
	for i = 0, 4 do
		local a = i * 1.2566
		ball(m, 1.2 * s, math.cos(a) * 4.6 * s, 6.4 * s + math.sin(a) * 1.2 * s, math.sin(a) * 4.6 * s, PAL.neonPurple)
	end
	cyl(m, 3 * s, 0.25 * s, 0, 9.4 * s, 0, PAL.darkGray, { vertical = true })
	ball(m, 1.1 * s, 0, 11.1 * s, 0, PAL.neonPink)
end

-- Дроны
styles.drones = function(m, s, c)
	box(m, 6 * s, 0.4 * s, 6 * s, 0, 0.2 * s, 0, PAL.darkGray)
	box(m, 4 * s, 0.1 * s, 0.6 * s, 0, 0.45 * s, 0, PAL.neonCyan)
	box(m, 0.6 * s, 0.1 * s, 4 * s, 0, 0.45 * s, 0, PAL.neonCyan)
	local spots = { { 3.6, 5, 3.6 }, { -3.6, 5, -3.6 }, { 3.6, 5, -3.6 }, { -3.6, 5, 3.6 } }
	for _, p in ipairs(spots) do
		ball(m, 1.7 * s, p[1] * s, p[2] * s, p[3] * s, c or PAL.neonCyan)
		ball(m, 0.9 * s, p[1] * s, (p[2] - 1) * s, p[3] * s, PAL.darkGray)
		cyl(m, 0.15 * s, 2.6 * s, p[1] * s, (p[2] + 1) * s, p[3] * s, PAL.lightGray, { vertical = true })
		box(m, 0.3 * s, 4.2 * s, 0.3 * s, p[1] * s, (p[2] - 3.1) * s, p[3] * s, PAL.neonCyan, { transparency = 0.75 })
	end
	ball(m, 2.4 * s, 0, 7.4 * s, 0, PAL.neonCyan)
	cyl(m, 0.15 * s, 3.6 * s, 0, 8.6 * s, 0, PAL.lightGray, { vertical = true })
	box(m, 0.4 * s, 6.4 * s, 0.4 * s, 0, 4 * s, 0, PAL.neonCyan, { transparency = 0.75 })
end

-- Реактор
styles.reactor = function(m, s, c)
	cyl(m, 1.7 * s, 7.4 * s, 0, 0.85 * s, 0, PAL.darkGray, { vertical = true })
	ball(m, 6.8 * s, 0, 5 * s, 0, c or PAL.neonGreen, { transparency = 0.35 })
	ball(m, 3.2 * s, 0, 5 * s, 0, PAL.white, { transparency = 0.15 })
	for i = 0, 2 do
		local a = i * 2.094
		cyl(m, 5 * s, 0.7 * s, math.cos(a) * 3.9 * s, 3.6 * s, math.sin(a) * 3.9 * s, PAL.neonOrange, { vertical = true })
		ball(m, 1.1 * s, math.cos(a) * 3.9 * s, 6.3 * s, math.sin(a) * 3.9 * s, PAL.neonOrange)
	end
	cyl(m, 0.4 * s, 7.6 * s, 0, 8 * s, 0, PAL.gray, { vertical = true })
	cyl(m, 2.8 * s, 0.3 * s, 0, 9.6 * s, 0, PAL.darkGray, { vertical = true })
	ball(m, 1.1 * s, 0, 11.3 * s, 0, PAL.red)
end

-- Подводная ферма
styles.sub = function(m, s, c)
	cyl(m, 0.5 * s, 13.5 * s, 0, 0.25 * s, 0, PAL.water, { vertical = true, transparency = 0.45 })
	cyl(m, 8.8 * s, 3.5 * s, 0, 2.6 * s, 0, c or PAL.yellow)
	box(m, 1.7 * s, 1.7 * s, 1.7 * s, 0.6 * s, 4.9 * s, 0, PAL.darkGray)
	cyl(m, 1.3 * s, 0.4 * s, 1.1 * s, 6.2 * s, 0, PAL.darkGray, { vertical = true })
	for _, x in ipairs({ -2.6, 0, 2.6 }) do
		ball(m, 1 * s, x, 2.9 * s, 1.6 * s, PAL.neonCyan)
	end
	cyl(m, 0.3 * s, 2.3 * s, -4.5 * s, 2.6 * s, 0, PAL.darkGray)
	box(m, 0.4 * s, 1.4 * s, 2.6 * s, -4.2 * s, 2.6 * s, 0, PAL.darkGray)
	box(m, 0.4 * s, 1.4 * s, 2.6 * s, 4.2 * s, 1.6 * s, 0, PAL.yellow, { rot = { 0, 0, 20 } })
end

-- Вулкан
styles.volcano = function(m, s, c)
	cyl(m, 2.6 * s, 11.5 * s, 0, 1.3 * s, 0, Color3.fromRGB(86, 58, 42), { vertical = true })
	cyl(m, 2.6 * s, 8.6 * s, 0, 3.9 * s, 0, Color3.fromRGB(96, 64, 46), { vertical = true })
	cyl(m, 2.6 * s, 6 * s, 0, 6.5 * s, 0, Color3.fromRGB(76, 52, 40), { vertical = true })
	cyl(m, 0.4 * s, 4 * s, 0, 7.9 * s, 0, PAL.neonOrange, { vertical = true, transparency = 0.15 })
	ball(m, 1.7 * s, 0.5 * s, 8.4 * s, 0, PAL.neonOrange, { transparency = 0.3 })
	ball(m, 1.3 * s, -0.7 * s, 8.9 * s, 0.4 * s, PAL.neonYellow, { transparency = 0.35 })
	box(m, 0.9 * s, 5 * s, 0.3 * s, 3.6 * s, 4 * s, 0, PAL.neonOrange, { transparency = 0.25, rot = { 0, 0, 14 } })
	box(m, 0.8 * s, 4.4 * s, 0.3 * s, -2.6 * s, 4.2 * s, 2.6 * s, PAL.neonOrange, { transparency = 0.25, rot = { 0, 45, -12 } })
	ball(m, 2.4 * s, 0, 10.6 * s, 0, PAL.lightGray, { transparency = 0.55 })
	ball(m, 3.2 * s, 0, 12.4 * s, 0, PAL.lightGray, { transparency = 0.7 })
end

-- Инкубатор драконов
styles.egg = function(m, s, c)
	cyl(m, 1.1 * s, 9.5 * s, 0, 0.55 * s, 0, PAL.darkBrown, { vertical = true })
	cyl(m, 0.7 * s, 10.4 * s, 0, 1.2 * s, 0, PAL.brown, { vertical = true })
	ball(m, 4.8 * s, 0, 3.5 * s, 0, PAL.white)
	ball(m, 3.6 * s, 0, 5 * s, 0, PAL.white)
	box(m, 0.35 * s, 1.8 * s, 0.35 * s, 1.3 * s, 5.4 * s, 1.1 * s, PAL.neonGreen, { rot = { 0, 30, 24 } })
	box(m, 0.3 * s, 1.3 * s, 0.3 * s, -1 * s, 4.9 * s, 1.4 * s, PAL.neonGreen, { rot = { 15, -20, -30 } })
	ball(m, 2.2 * s, 3.4 * s, 2.3 * s, 1.6 * s, c or PAL.neonYellow)
	ball(m, 2 * s, -3.2 * s, 2.1 * s, -1.4 * s, PAL.white)
	cyl(m, 0.25 * s, 8 * s, 0, 0.35 * s, 0, PAL.neonGreen, { vertical = true, transparency = 0.55 })
end

-- Кристаллическая ферма
local function buildCrystal(m, s, c)
	cyl(m, 1.5 * s, 8.5 * s, 0, 0.75 * s, 0, PAL.rock, { vertical = true })
	ball(m, 5.4 * s, 0, 1.4 * s, 0, PAL.darkGray)
	local spikes = { 0, 1.1, 2.2, 3.3, 4.4 }
	for _, a in ipairs(spikes) do
		box(m, 1 * s, 5 * s, 1 * s, math.cos(a) * 2.1 * s, 3 * s, math.sin(a) * 2.1 * s, c or PAL.neonCyan, { rot = { 0, math.deg(a), 26 }, material = Enum.Material.Neon })
	end
	box(m, 1.3 * s, 7.4 * s, 1.3 * s, 0, 4.4 * s, 0, c or PAL.neonCyan, { rot = { 0, 0, 8 }, material = Enum.Material.Neon })
	ball(m, 1.3 * s, 2.6 * s, 1.6 * s, -2.2 * s, PAL.neonYellow)
end
styles.crystal = buildCrystal
styles.crystalBig = function(m, s, c)
	buildCrystal(m, s * 1.5, c or PAL.neonPink)
end

-- Телепортёр
styles.portalGate = function(m, s, c)
	cyl(m, 1.1 * s, 11.5 * s, 0, 0.55 * s, 0, PAL.gray, { vertical = true })
	for i = 0, 7 do
		local a = i * 0.7854
		box(m, 1.5 * s, 2.7 * s, 0.9 * s, math.cos(a) * 4.3 * s, 5.4 * s + math.sin(a) * 4.3 * s, 0, c or PAL.neonPurple, { rot = { 0, 0, math.deg(a) + 90 }, material = Enum.Material.Neon })
	end
	add(m, {
		size = Vector3.new(0.35 * s, 7.9 * s, 7.9 * s), pos = { 0, 5.4 * s, 0 }, rot = { 0, 90, 0 },
		color = PAL.neonPurple, shape = PartType.Cylinder, transparency = 0.5, material = Enum.Material.Neon,
	})
	box(m, 2.4 * s, 1.3 * s, 3.2 * s, -4.3 * s, 0.65 * s, 0, PAL.darkGray)
	box(m, 2.4 * s, 1.3 * s, 3.2 * s, 4.3 * s, 0.65 * s, 0, PAL.darkGray)
	for i = 0, 2 do
		local a = i * 2.094
		ball(m, 1 * s, math.cos(a) * 4.3 * s, 5.4 * s + math.sin(a) * 4.3 * s, 0.6 * s, PAL.neonPink)
	end
end

-- Небоскрёб / банк
styles.tower = function(m, s, c)
	box(m, 7.5 * s, 7 * s, 7.5 * s, 0, 3.5 * s, 0, PAL.gray)
	box(m, 6 * s, 5 * s, 6 * s, 0, 9.5 * s, 0, PAL.lightGray)
	box(m, 4.5 * s, 4 * s, 4.5 * s, 0, 14 * s, 0, PAL.gray)
	box(m, 0.8 * s, 5.4 * s, 0.2 * s, -2 * s, 3.6 * s, 3.8 * s, PAL.neonCyan, { transparency = 0.25 })
	box(m, 0.8 * s, 5.4 * s, 0.2 * s, 0, 3.6 * s, 3.8 * s, PAL.neonCyan, { transparency = 0.25 })
	box(m, 0.8 * s, 5.4 * s, 0.2 * s, 2 * s, 3.6 * s, 3.8 * s, PAL.neonCyan, { transparency = 0.25 })
	box(m, 0.7 * s, 3.8 * s, 0.2 * s, -1.4 * s, 9.6 * s, 3.1 * s, PAL.neonCyan, { transparency = 0.25 })
	box(m, 0.7 * s, 3.8 * s, 0.2 * s, 1.4 * s, 9.6 * s, 3.1 * s, PAL.neonCyan, { transparency = 0.25 })
	box(m, 0.6 * s, 2.8 * s, 0.2 * s, 0, 14 * s, 2.3 * s, PAL.neonYellow, { transparency = 0.2 })
	cyl(m, 0.7 * s, 5.2 * s, 0, 16.4 * s, 0, c or PAL.gold, { vertical = true })
	cyl(m, 4 * s, 0.3 * s, 0, 18.7 * s, 0, PAL.darkGray, { vertical = true })
	ball(m, 1 * s, 0, 21 * s, 0, PAL.neonOrange)
end

-- Дворец
styles.palace = function(m, s, c)
	box(m, 12 * s, 6 * s, 8 * s, 0, 3 * s, 0, PAL.white)
	box(m, 12.8 * s, 0.4 * s, 5.6 * s, 0, 6.8 * s, -1.5 * s, c or PAL.gold, { rot = { -28, 0, 0 } })
	box(m, 12.8 * s, 0.4 * s, 5.6 * s, 0, 6.8 * s, 1.5 * s, c or PAL.gold, { rot = { 28, 0, 0 } })
	for _, sx in ipairs({ -5.4, 5.4 }) do
		for _, sz in ipairs({ -3.4, 3.4 }) do
			cyl(m, 9 * s, 2.3 * s, sx * s, 4.5 * s, sz * s, PAL.white, { vertical = true })
			ball(m, 2.4 * s, sx * s, 9.4 * s, sz * s, c or PAL.gold)
		end
	end
	ball(m, 4.6 * s, 0, 7.6 * s, 0, c or PAL.gold)
	for i = -2, 2 do
		cyl(m, 4 * s, 0.6 * s, i * 1.4 * s, 2 * s, 4.3 * s, PAL.lightGray, { vertical = true })
	end
	box(m, 2.6 * s, 3.6 * s, 0.3 * s, 0, 1.8 * s, 4.1 * s, PAL.red)
	ball(m, 1 * s, 0, 10.9 * s, 0, PAL.neonYellow)
end

-- Чёрная дыра
styles.blackhole = function(m, s, c)
	cyl(m, 1.6 * s, 3.4 * s, 0, 0.8 * s, 0, PAL.darkGray, { vertical = true })
	cyl(m, 5 * s, 0.7 * s, 0, 4 * s, 0, PAL.darkGray, { vertical = true })
	ball(m, 7.2 * s, 0, 7.6 * s, 0, Color3.fromRGB(14, 14, 26))
	cyl(m, 0.4 * s, 12.4 * s, 0, 7.6 * s, 0, c or PAL.neonOrange, { vertical = true, transparency = 0.35, material = Enum.Material.Neon })
	add(m, {
		size = Vector3.new(0.3 * s, 10.4 * s, 10.4 * s), pos = { 0, 7.6 * s, 0 }, rot = { 20, 0, 0 },
		color = PAL.neonYellow, shape = PartType.Cylinder, transparency = 0.5, material = Enum.Material.Neon,
	})
	for i = 0, 2 do
		local a = i * 2.094
		ball(m, 1.1 * s, math.cos(a) * 6.4 * s, 7.6 * s, math.sin(a) * 6.4 * s, PAL.neonOrange)
	end
end

-- Вечный сад
styles.eternal = function(m, s, c)
	cyl(m, 0.6 * s, 10.5 * s, 0, 0.3 * s, 0, PAL.neonGreen, { vertical = true, transparency = 0.5, material = Enum.Material.Neon })
	cyl(m, 6 * s, 1.3 * s, 0, 3.3 * s, 0, PAL.neonOrange, { vertical = true, transparency = 0.2, material = Enum.Material.Neon })
	ball(m, 4.8 * s, 0, 7.2 * s, 0, PAL.neonCyan, { transparency = 0.25, material = Enum.Material.Neon })
	ball(m, 3.6 * s, 1.6 * s, 6 * s, 1.2 * s, PAL.neonGreen, { transparency = 0.25, material = Enum.Material.Neon })
	ball(m, 3.4 * s, -1.8 * s, 6.4 * s, -1 * s, c or PAL.neonYellow, { transparency = 0.3, material = Enum.Material.Neon })
	for i = 0, 3 do
		local a = i * 1.5708
		ball(m, 1 * s, math.cos(a) * 4.8 * s, 3 + (i % 2) * 3.4, math.sin(a) * 4.8 * s, PAL.neonCyan, { material = Enum.Material.Neon })
	end
	for i = 0, 2 do
		local a = i * 2.094
		box(m, 3.6 * s, 0.4 * s, 0.8 * s, math.cos(a) * 1.8 * s, 0.3 * s, math.sin(a) * 1.8 * s, PAL.darkBrown, { rot = { 0, math.deg(a), 0 } })
	end
end

-- Трон
styles.throne = function(m, s, c)
	box(m, 7.5 * s, 0.6 * s, 5.5 * s, 0, 0.3 * s, 0, PAL.dimGold)
	box(m, 6 * s, 0.6 * s, 4.4 * s, 0, 0.9 * s, 0, PAL.gold)
	box(m, 4.6 * s, 0.6 * s, 3.4 * s, 0, 1.5 * s, 0, PAL.gold)
	box(m, 3.6 * s, 1 * s, 2.8 * s, 0, 2.3 * s, 0, PAL.gold)
	box(m, 3.1 * s, 0.5 * s, 2.3 * s, 0, 3.05 * s, 0, PAL.red)
	box(m, 3.8 * s, 5.6 * s, 0.7 * s, 0, 5.4 * s, -1.2 * s, c or PAL.gold)
	box(m, 3.2 * s, 4.6 * s, 0.3 * s, 0, 5.4 * s, -0.85 * s, PAL.red)
	box(m, 0.6 * s, 1.7 * s, 2.5 * s, -1.9 * s, 3.5 * s, 0, PAL.gold)
	box(m, 0.6 * s, 1.7 * s, 2.5 * s, 1.9 * s, 3.5 * s, 0, PAL.gold)
	for i = -2, 2 do
		ball(m, 0.8 * s, i * 0.8 * s, 8.5 * s + (i % 2 == 0 and 0.3 or 0), -1.2 * s, PAL.gold)
	end
	ball(m, 1.1 * s, 0, 9.4 * s, -1.2 * s, PAL.neonYellow, { material = Enum.Material.Neon })
end

-- =====================================================================
-- ПОСТРОЙКИ ТЕРРИТОРИИ
-- =====================================================================

-- Дорожка (специальная: от входа к участку)
styles.path = function(m, s, c)
	local z = 76
	while z >= -16 do
		box(m, 6, 0.16, 4, 0, 0.08, z, Color3.fromRGB(214, 208, 192), { material = Enum.Material.Concrete })
		z = z - 4.4
	end
end

-- Забор по периметру (специальный)
styles.fence = function(m, s, c)
	local col = PAL.darkBrown
	local half = 78
	-- задняя и боковые секции
	box(m, 156, 0.4, 0.4, 0, 1.4, -half, col)
	box(m, 156, 0.4, 0.4, 0, 3.2, -half, col)
	box(m, 0.4, 0.4, 156, -half, 1.4, 0, col)
	box(m, 0.4, 0.4, 156, -half, 3.2, 0, col)
	box(m, 0.4, 0.4, 156, half, 1.4, 0, col)
	box(m, 0.4, 0.4, 156, half, 3.2, 0, col)
	-- передняя (с проходом по центру)
	box(m, 68, 0.4, 0.4, -44, 1.4, half, col)
	box(m, 68, 0.4, 0.4, 44, 1.4, half, col)
	box(m, 68, 0.4, 0.4, -44, 3.2, half, col)
	box(m, 68, 0.4, 0.4, 44, 3.2, half, col)
	-- столбики
	for x = -78, 78, 16 do
		if math.abs(x) > 12 then
			box(m, 0.7, 4.2, 0.7, x, 2.1, half, col)
		end
		box(m, 0.7, 4.2, 0.7, x, 2.1, -half, col)
	end
	for z2 = -62, 62, 16 do
		box(m, 0.7, 4.2, 0.7, -half, 2.1, z2, col)
		box(m, 0.7, 4.2, 0.7, half, 2.1, z2, col)
	end
end

-- Ворота (специальные)
styles.gate = function(m, s, c)
	box(m, 1.4, 7.2, 1.4, -10.5, 3.6, 78, PAL.white)
	box(m, 1.4, 7.2, 1.4, 10.5, 3.6, 78, PAL.white)
	box(m, 23.4, 1.1, 1.1, 0, 7.6, 78, PAL.white)
	local banner = box(m, 17, 3.2, 0.5, 0, 9.6, 78, PAL.gold)
	surfaceText(banner, "БАНАНОВАЯ ФАБРИКА", Color3.fromRGB(70, 45, 10))
	box(m, 2.4, 1.4, 0.15, -11.5, 6.4, 78, PAL.red)
	box(m, 2.4, 1.4, 0.15, 11.5, 6.4, 78, PAL.red)
end

-- Фонари (специальные)
styles.lamp = function(m, s, c)
	for _, x in ipairs({ -72, 72 }) do
		for _, z in ipairs({ -72, 72 }) do
			cyl(m, 5.2, 0.45, x, 2.6, z, PAL.darkGray, { vertical = true })
			cyl(m, 0.5, 1.5, x, 0.25, z, PAL.darkGray, { vertical = true })
			ball(m, 1.5, x, 5.6, z, PAL.neonOrange, { material = Enum.Material.Neon })
		end
	end
end

-- Клумбы (специальные)
styles.flowers = function(m, s, c)
	local spots = { { -14, 60 }, { 14, 60 }, { -14, 36 }, { 14, 36 }, { -14, 12 }, { 14, 12 } }
	local petals = { PAL.neonPink, PAL.neonYellow, PAL.red, PAL.white }
	for _, p in ipairs(spots) do
		cyl(m, 0.9, 3.6, p[1], 0.45, p[2], PAL.green, { vertical = true })
		for i = 1, 4 do
			local a = i * 1.5708
			ball(m, 1.1, p[1] + math.cos(a) * 1, 1.1, p[2] + math.sin(a) * 1, petals[i])
		end
		ball(m, 1, p[1], 1.5, p[2], PAL.neonYellow)
	end
end

-- Скамейки
styles.bench = function(m, s, c)
	box(m, 4.2, 0.4, 1.5, 0, 1.3, 0, PAL.wood)
	box(m, 4.2, 1.5, 0.3, 0, 2.2, -0.65, PAL.wood, { rot = { -10, 0, 0 } })
	for _, sx in ipairs({ -1.7, 1.7 }) do
		for _, sz in ipairs({ -0.5, 0.5 }) do
			box(m, 0.35, 1.3, 0.35, sx, 0.65, sz, PAL.darkGray)
		end
	end
end

-- Почтовый ящик
styles.mailbox = function(m, s, c)
	cyl(m, 3.2, 0.45, 0, 1.6, 0, PAL.darkGray, { vertical = true })
	box(m, 1.9, 1.3, 1.4, 0, 3.7, 0, PAL.red)
	box(m, 2.1, 0.3, 1.6, 0, 4.45, 0, PAL.darkRed)
	box(m, 0.15, 0.9, 0.7, 1.1, 4.5, 0, PAL.neonYellow)
end

-- Декоративные деревья
styles.trees = function(m, s, c)
	local spots = { { 0, 0, 1 }, { 2.8, -2.4, 0.85 }, { -3, 1.9, 0.9 } }
	for _, p in ipairs(spots) do
		local sc = p[3]
		cyl(m, 4.2 * sc, 1 * sc, p[1], 2.1 * sc, p[2], PAL.brown, { vertical = true })
		ball(m, 4.6 * sc, p[1], 4.9 * sc, p[2], PAL.green)
		ball(m, 3.2 * sc, p[1] + 1.4 * sc, 5.8 * sc, p[2] - 1 * sc, PAL.darkGreen)
	end
end

-- Фонтан
styles.fountain = function(m, s, c)
	cyl(m, 1.5, 11.4, 0, 0.75, 0, Color3.fromRGB(176, 176, 182), { vertical = true })
	cyl(m, 0.9, 10.2, 0, 1.6, 0, PAL.water, { vertical = true, transparency = 0.4 })
	cyl(m, 2.6, 2, 0, 2.8, 0, Color3.fromRGB(176, 176, 182), { vertical = true })
	cyl(m, 0.5, 4.8, 0, 4.2, 0, Color3.fromRGB(176, 176, 182), { vertical = true })
	ball(m, 1.8, 0, 5.3, 0, PAL.water, { transparency = 0.15 })
	for i = 0, 3 do
		local a = i * 1.5708
		ball(m, 1.2, math.cos(a) * 4.2, 2, math.sin(a) * 4.2, PAL.neonCyan, { transparency = 0.35 })
	end
end

-- Сарай
styles.shed = function(m, s, c)
	box(m, 6.4, 4.6, 5.2, 0, 2.3, 0, PAL.wood)
	box(m, 7.2, 0.4, 3.8, 0, 5.3, -1.1, PAL.darkRed, { rot = { -30, 0, 0 } })
	box(m, 7.2, 0.4, 3.8, 0, 5.3, 1.1, PAL.darkRed, { rot = { 30, 0, 0 } })
	box(m, 1.7, 2.9, 0.3, -1.2, 1.45, 2.7, PAL.darkBrown)
	box(m, 1.3, 1.3, 0.2, 1.6, 3, 2.7, PAL.neonYellow)
end

-- Силос
styles.silo = function(m, s, c)
	for _, sx in ipairs({ -2.2, 2.2 }) do
		cyl(m, 10, 3.2, sx, 5, 0, PAL.lightGray, { vertical = true })
		ball(m, 3.2, sx, 10.2, 0, PAL.lightGray)
		cyl(m, 0.5, 3.8, sx, 0.25, 0, PAL.gray, { vertical = true })
	end
	box(m, 2.4, 1.2, 1.2, 0, 7.6, 0, PAL.darkGray)
	box(m, 0.5, 8, 0.15, 4.4, 4.4, 0, PAL.darkGray)
	for y = 2, 7, 1.4 do
		box(m, 0.15, 0.15, 1, 4.4, y, 0, PAL.darkGray)
	end
end

-- Конвейер
styles.conveyor = function(m, s, c)
	box(m, 3.6, 0.5, 16.5, 0, 1.6, 0, PAL.darkGray)
	local z = -7
	while z <= 7 do
		cyl(m, 3.8, 0.6, 0, 2.15, z, PAL.gray)
		z = z + 2
	end
	box(m, 0.3, 0.7, 16.5, -1.8, 2.2, 0, c or PAL.gold)
	box(m, 0.3, 0.7, 16.5, 1.8, 2.2, 0, c or PAL.gold)
	for _, sx in ipairs({ -1.4, 1.4 }) do
		for _, lz in ipairs({ -6.5, 0, 6.5 }) do
			box(m, 0.45, 1.6, 0.45, sx, 0.8, lz, PAL.darkGray)
		end
	end
	box(m, 2.4, 0.12, 14, 0, 2.5, 0, PAL.neonGreen, { transparency = 0.6 })
end

-- Офис
styles.office = function(m, s, c)
	box(m, 9.4, 8.2, 7.4, 0, 4.1, 0, Color3.fromRGB(224, 227, 234))
	box(m, 8.6, 6, 0.2, 0, 4.2, 3.7, PAL.neonCyan, { transparency = 0.5 })
	box(m, 0.2, 6, 6.6, 4.8, 4.2, 0, PAL.neonCyan, { transparency = 0.5 })
	box(m, 1.9, 3.2, 0.25, -2.6, 1.6, 3.8, PAL.darkGray)
	box(m, 10, 0.5, 8, 0, 8.5, 0, PAL.darkGray)
	local sign = box(m, 5.4, 1.1, 0.2, 1.2, 7.4, 3.8, PAL.gold)
	surfaceText(sign, "BANANA HQ", Color3.fromRGB(50, 35, 5))
	cyl(m, 2.4, 0.25, -4, 9.9, 0, PAL.darkGray, { vertical = true })
	ball(m, 0.8, -4, 11.3, 0, PAL.neonPink)
end

-- Статуя Банана
styles.statue = function(m, s, c)
	box(m, 5.2, 1.7, 5.2, 0, 0.85, 0, Color3.fromRGB(172, 172, 178))
	box(m, 3.8, 1.3, 3.8, 0, 2.3, 0, Color3.fromRGB(196, 196, 202))
	-- банан-полумесец
	local R = 2.7
	local cy = 7.7
	for i = 0, 4 do
		local a = math.rad(-64 + i * 32)
		local x = math.sin(a) * R
		local y = cy - math.cos(a) * R
		cyl(m, 1.9, 1.05, x, y, 0, c or PAL.gold, { rot = { 0, 0, math.deg(a) } })
	end
	cyl(m, 0.9, 0.7, math.sin(math.rad(-72)) * R, cy - math.cos(math.rad(-72)) * R, 0, PAL.darkGreen, { rot = { 0, 0, -72 } })
	for i = -1, 1 do
		ball(m, 0.9, i * 1.5, 3.3, 1.4, PAL.neonYellow)
	end
end

-- Бассейн
styles.pool = function(m, s, c)
	box(m, 13.4, 0.9, 9.4, 0, 0.45, 0, Color3.fromRGB(196, 196, 202))
	box(m, 11.8, 0.7, 7.8, 0, 0.7, 0, PAL.water, { transparency = 0.4 })
	box(m, 11.2, 0.3, 7.2, 0, 0.5, 0, Color3.fromRGB(60, 130, 210), { transparency = 0.3 })
	for _, x in ipairs({ 3.7, 5 }) do
		cyl(m, 1.9, 0.28, x, 1.5, 4.4, PAL.white, { vertical = true })
	end
	box(m, 1.3, 0.16, 0.16, 4.35, 1.3, 4.4, PAL.white)
	box(m, 1.3, 0.16, 0.16, 4.35, 2, 4.4, PAL.white)
	ball(m, 1.8, -3.6, 1.5, 1, PAL.neonOrange)
end

-- Гелипорт
styles.helipad = function(m, s, c)
	cyl(m, 0.55, 15.4, 0, 0.28, 0, Color3.fromRGB(74, 74, 82), { vertical = true })
	cyl(m, 0.1, 14.2, 0, 0.58, 0, PAL.lightGray, { vertical = true })
	box(m, 1.5, 0.15, 5.8, -2, 0.68, 0, PAL.white)
	box(m, 1.5, 0.15, 5.8, 2, 0.68, 0, PAL.white)
	box(m, 5.6, 0.15, 1.5, 0, 0.68, 0, PAL.white)
	for i = 0, 7 do
		local a = i * 0.7854
		ball(m, 0.7, math.cos(a) * 7.2, 0.7, math.sin(a) * 7.2, PAL.neonOrange, { material = Enum.Material.Neon })
	end
end

-- Биллборд
styles.billboard = function(m, s, c)
	for _, x in ipairs({ -4.6, 4.6 }) do
		cyl(m, 9.4, 0.75, x, 4.7, 0, PAL.darkGray, { vertical = true })
	end
	local panel = box(m, 13.4, 6.8, 0.6, 0, 11, 0, PAL.white)
	box(m, 14, 0.5, 0.7, 0, 14.6, 0, c or PAL.gold)
	box(m, 14, 0.5, 0.7, 0, 7.4, 0, c or PAL.gold)
	box(m, 0.5, 7.6, 0.7, -7, 11, 0, c or PAL.gold)
	box(m, 0.5, 7.6, 0.7, 7, 11, 0, c or PAL.gold)
	surfaceText(panel, "ЕШЬ БАНАНЫ!", Color3.fromRGB(40, 140, 60))
end

-- Робо-сад
styles.roboGarden = function(m, s, c)
	box(m, 11.4, 0.5, 8.4, 0, 0.25, 0, Color3.fromRGB(96, 172, 92))
	local spots = { { -3.4, -1.8 }, { 0, 2.4 }, { 3.4, -1.4 } }
	for _, p in ipairs(spots) do
		cyl(m, 2.8, 0.55, p[1], 1.6, p[2], PAL.gray, { vertical = true })
		ball(m, 2.6, p[1], 3.5, p[2], PAL.neonGreen, { material = Enum.Material.Neon })
		ball(m, 0.9, p[1] - 0.9, 0.7, p[2], PAL.darkGray)
		ball(m, 0.9, p[1] + 0.9, 0.7, p[2], PAL.darkGray)
	end
	box(m, 1.6, 1.2, 1.2, 3.6, 1.1, 2.9, PAL.lightGray)
	ball(m, 1.1, 3.6, 2.3, 2.9, PAL.neonCyan)
	box(m, 1, 0.2, 0.2, 2.8, 1.5, 2.9, PAL.gray)
	box(m, 1, 0.2, 0.2, 4.4, 1.5, 2.9, PAL.gray)
	cyl(m, 0.7, 0.16, 3.6, 3.1, 2.9, PAL.darkGray, { vertical = true })
	ball(m, 0.4, 3.6, 3.6, 2.9, PAL.red)
end

-- Золотой монумент
styles.monument = function(m, s, c)
	box(m, 7.2, 1.5, 7.2, 0, 0.75, 0, PAL.dimGold)
	box(m, 5.2, 1.1, 5.2, 0, 2, 0, PAL.gold)
	cyl(m, 9.4, 1.9, 0, 7.2, 0, PAL.gold, { vertical = true })
	cyl(m, 0.9, 2.8, 0, 12.3, 0, PAL.dimGold, { vertical = true })
	ball(m, 3.4, 0, 14.4, 0, PAL.gold)
	ball(m, 2.1, 0, 14.4, 0, PAL.neonYellow, { transparency = 0.35, material = Enum.Material.Neon })
	for i = 0, 3 do
		local a = i * 1.5708 + 0.7854
		ball(m, 1, math.cos(a) * 2.6, 3.1, math.sin(a) * 2.6, PAL.neonYellow)
	end
end

-- Портал бананов (большой)
styles.portalBig = function(m, s, c)
	local sc = s * 1.35
	styles.portalGate(m, sc, c or PAL.neonPink)
end

-- Космопорт (большой)
styles.spaceportBig = function(m, s, c)
	local sc = s * 1.3
	styles.spaceport(m, sc, c or PAL.neonCyan)
end

-- =====================================================================
-- Публичное API
-- =====================================================================
-- opts: { scale = число, color = Color3, name = string }
function Models.build(styleName, opts)
	opts = opts or {}
	local m = Instance.new("Model")
	m.Name = opts.name or styleName
	local gen = styles[styleName]
	if gen then
		gen(m, opts.scale or 1, opts.color)
	else
		-- неизвестный стиль — простая заглушка, чтобы ничего не падало
		box(m, 4, 4, 4, 0, 2, 0, PAL.gray)
	end
	return m
end

Models.Palette = PAL

return Models
