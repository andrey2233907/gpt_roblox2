-- PlotBuilder: строит 10 участков (по одному на игрока), землю и слоты.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config.GameConfig)

local PlotBuilder = {}

local PLOT_SIZE = 160
local GAP = 20
local COLS = 5

-- Сетка слотов способов заработка (участок 160x160, локальные координаты)
local METHOD_COLS = { -62.5, -37.5, -12.5, 12.5, 37.5, 62.5 }
local METHOD_ROWS = { -68, -48, -28, -8 }
-- Сетка слотов построек (передняя половина участка)
local BUILD_COLS = { -75, -45, -15, 15, 45, 75 }
local BUILD_ROWS = { 16, 34, 52, 70 }

local function basePart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Name = props.name or "Part"
	p.Size = props.size
	p.CFrame = props.cf
	p.Color = props.color
	p.Material = props.material or Enum.Material.SmoothPlastic
	p.CanCollide = props.canCollide ~= false
	p.Parent = props.parent
	return p
end

-- Слот способа: 1-24 на земле, дальше — "небесные" ярусы над участком
local function methodSlotLocal(tier)
	if tier <= 24 then
		local idx = tier - 1
		local row = math.floor(idx / 6)
		local col = idx % 6
		return Vector3.new(METHOD_COLS[col + 1], 0, METHOD_ROWS[row + 1])
	end
	local k = tier - 25
	local row = k % 4
	local col = math.floor(k / 4) % 6
	local floorIdx = math.floor(k / 24)
	return Vector3.new(METHOD_COLS[col + 1], 18 + floorIdx * 10, METHOD_ROWS[row + 1])
end

-- Порядок слотов построек: все не-special постройки из конфига по порядку
local buildOrder = {}
for _, b in ipairs(Config.BuildList) do
	if not b.special then
		table.insert(buildOrder, b.id)
	end
end

local function buildSlotLocal(buildId)
	local idx = table.find(buildOrder, buildId)
	if not idx then
		return nil
	end
	local j = idx - 1
	local row = math.floor(j / 6)
	local col = j % 6
	return Vector3.new(BUILD_COLS[col + 1], 0, BUILD_ROWS[row + 1])
end

local function makeSign(plot)
	local sign = basePart({
		name = "PlotSign",
		size = Vector3.new(16, 4.6, 0.6),
		cf = plot.cf * CFrame.new(0, 8.4, 79),
		color = Color3.fromRGB(45, 40, 30),
		material = Enum.Material.WoodPlanks,
		canCollide = false,
		parent = plot.folder,
	})
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(640, 180)
	sg.Parent = sign
	local tl = Instance.new("TextLabel")
	tl.Name = "OwnerLabel"
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = 1
	tl.Font = Enum.Font.GothamBold
	tl.TextScaled = true
	tl.TextColor3 = Color3.fromRGB(255, 220, 90)
	tl.Text = "УЧАСТОК #" .. plot.index .. "\nСвободен"
	tl.Parent = sg
	plot.signLabel = tl
end

function PlotBuilder.createPlot(index, center, rotY, parent)
	local plot = {}
	plot.index = index
	plot.cf = CFrame.new(center) * CFrame.Angles(0, rotY, 0)
	plot.origin = center

	local folder = Instance.new("Folder")
	folder.Name = "Plot" .. index
	folder:SetAttribute("Index", index)
	folder:SetAttribute("OwnerUserId", 0)
	folder.Parent = parent
	plot.folder = folder

	local models = Instance.new("Folder")
	models.Name = "Models"
	models.Parent = folder
	plot.models = models

	-- земля участка
	basePart({
		name = "Grass",
		size = Vector3.new(PLOT_SIZE, 1, PLOT_SIZE),
		cf = plot.cf * CFrame.new(0, -0.5, 0),
		color = Color3.fromRGB(96, 168, 84),
		material = Enum.Material.Grass,
		parent = folder,
	})
	-- бордюр
	local edge = Color3.fromRGB(196, 186, 150)
	for _, e in ipairs({
		{ Vector3.new(PLOT_SIZE, 0.3, 1), Vector3.new(0, 0.15, -PLOT_SIZE / 2 + 0.5) },
		{ Vector3.new(PLOT_SIZE, 0.3, 1), Vector3.new(0, 0.15, PLOT_SIZE / 2 - 0.5) },
		{ Vector3.new(1, 0.3, PLOT_SIZE), Vector3.new(-PLOT_SIZE / 2 + 0.5, 0.15, 0) },
		{ Vector3.new(1, 0.3, PLOT_SIZE), Vector3.new(PLOT_SIZE / 2 - 0.5, 0.15, 0) },
	}) do
		basePart({
			name = "Border",
			size = e[1],
			cf = plot.cf * CFrame.new(e[2]),
			color = edge,
			material = Enum.Material.Concrete,
			canCollide = false,
			parent = folder,
		})
	end

	-- стартовая площадка (сюда телепортируем игрока)
	plot.spawnCFrame = plot.cf * CFrame.new(0, 2, 70)
	basePart({
		name = "SpawnPad",
		size = Vector3.new(12, 0.4, 10),
		cf = plot.cf * CFrame.new(0, 0.2, 70),
		color = Color3.fromRGB(255, 214, 64),
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})

	makeSign(plot)
	return plot
end

-- Строит весь мир: землю, 10 участков, приветственный билборд.
function PlotBuilder.createAll()
	-- убираем дефолтный базис и спавн из нового места
	for _, obj in ipairs(workspace:GetChildren()) do
		if (obj.Name == "Baseplate" and obj:IsA("BasePart")) or obj:IsA("SpawnLocation") then
			obj:Destroy()
		end
	end

	local world = Instance.new("Folder")
	world.Name = "World"
	world.Parent = workspace

	-- общая земля
	basePart({
		name = "Ground",
		size = Vector3.new(1500, 1, 1500),
		cf = CFrame.new(0, -1.05, 0),
		color = Color3.fromRGB(74, 124, 64),
		material = Enum.Material.Grass,
		parent = world,
	})

	-- приветственный билборд в центре
	local board = basePart({
		name = "WelcomeBoard",
		size = Vector3.new(46, 11, 1),
		cf = CFrame.new(0, 7, 0),
		color = Color3.fromRGB(38, 34, 26),
		material = Enum.Material.WoodPlanks,
		canCollide = false,
		parent = world,
	})
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.CanvasSize = Vector2.new(900, 240)
		sg.Parent = board
		local tl = Instance.new("TextLabel")
		tl.Size = UDim2.fromScale(1, 1)
		tl.BackgroundTransparency = 1
		tl.Font = Enum.Font.GothamBlack
		tl.TextScaled = true
		tl.TextColor3 = Color3.fromRGB(255, 214, 64)
		tl.Text = "БАНАНОВАЯ ФАБРИКА\nTycoon"
		tl.Parent = sg
	end

	local plots = {}
	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = world

	for i = 1, Config.MaxPlayers do
		local row = math.floor((i - 1) / COLS)
		local col = (i - 1) % COLS
		local x = (col - (COLS - 1) / 2) * (PLOT_SIZE + GAP)
		local z = (row == 0) and -110 or 110
		local rotY = (row == 0) and 0 or math.pi
		plots[i] = PlotBuilder.createPlot(i, Vector3.new(x, 0, z), rotY, plotsFolder)
	end
	return plots
end

-- Локальные координаты слотов
function PlotBuilder.methodSlot(plot, tier)
	return methodSlotLocal(tier)
end

function PlotBuilder.buildSlot(plot, buildDef)
	if buildDef.special then
		return Vector3.new(0, 0, 0)
	end
	return buildSlotLocal(buildDef.id)
end

-- Ставит модель в участок (model построен вокруг начала координат)
function PlotBuilder.place(plot, model, localPos)
	local base = plot.cf * CFrame.new(localPos or Vector3.new(0, 0, 0))
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CFrame = base * d.CFrame
		end
	end
	model.Parent = plot.models
	return model
end

function PlotBuilder.setOwner(plot, userId, displayName)
	plot.folder:SetAttribute("OwnerUserId", userId or 0)
	if plot.signLabel then
		if userId and userId > 0 then
			plot.signLabel.Text = "УЧАСТОК #" .. plot.index .. "\n" .. tostring(displayName or "?")
		else
			plot.signLabel.Text = "УЧАСТОК #" .. plot.index .. "\nСвободен"
		end
	end
end

function PlotBuilder.clearModels(plot)
	for _, child in ipairs(plot.models:GetChildren()) do
		child:Destroy()
	end
end

return PlotBuilder
