-- UiLib: вспомогательные функции для построения интерфейса из кода.
local UiLib = {}

UiLib.Theme = {
	bg = Color3.fromRGB(20, 20, 28),
	panel = Color3.fromRGB(32, 32, 45),
	panelLight = Color3.fromRGB(46, 46, 64),
	panelDark = Color3.fromRGB(26, 26, 36),
	accent = Color3.fromRGB(255, 214, 64),
	accentDark = Color3.fromRGB(210, 168, 40),
	green = Color3.fromRGB(86, 220, 120),
	greenDark = Color3.fromRGB(46, 140, 78),
	red = Color3.fromRGB(235, 88, 88),
	blue = Color3.fromRGB(96, 156, 255),
	text = Color3.fromRGB(245, 245, 250),
	sub = Color3.fromRGB(172, 172, 194),
}

local Theme = UiLib.Theme

function UiLib.new(className, props)
	local inst = Instance.new(className)
	if props then
		for k, v in pairs(props) do
			inst[k] = v
		end
	end
	return inst
end

function UiLib.round(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
	return c
end

function UiLib.stroke(inst, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.accent
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

function UiLib.pad(inst, px)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, px)
	p.PaddingBottom = UDim.new(0, px)
	p.PaddingLeft = UDim.new(0, px)
	p.PaddingRight = UDim.new(0, px)
	p.Parent = inst
	return p
end

function UiLib.list(inst, gap, hAlign, vAlign)
	local l = Instance.new("UIListLayout")
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, gap or 6)
	l.HorizontalAlignment = hAlign or Enum.HorizontalAlignment.Left
	l.VerticalAlignment = vAlign or Enum.VerticalAlignment.Top
	l.Parent = inst
	return l
end

function UiLib.label(parent, text, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = Theme.text
	l.TextSize = 16
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.Text = text or ""
	if props then
		for k, v in pairs(props) do
			l[k] = v
		end
	end
	l.Parent = parent
	return l
end

function UiLib.button(parent, text, props, onClick)
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.BackgroundColor3 = Theme.panelLight
	b.Font = Enum.Font.GothamBold
	b.TextColor3 = Theme.text
	b.TextSize = 16
	b.Text = text or ""
	b.TextWrapped = true
	local normalColor = Theme.panelLight
	if props then
		for k, v in pairs(props) do
			if k ~= "color" then
				b[k] = v
			end
		end
		if props.color then
			normalColor = props.color
			b.BackgroundColor3 = props.color
		end
	end
	UiLib.round(b, 8)

	local function lighten(c, f)
		return Color3.new(
			math.min(1, c.R + f),
			math.min(1, c.G + f),
			math.min(1, c.B + f)
		)
	end
	b.MouseEnter:Connect(function()
		if b.Active then
			b.BackgroundColor3 = lighten(normalColor, 0.08)
		end
	end)
	b.MouseLeave:Connect(function()
		b.BackgroundColor3 = normalColor
	end)
	if onClick then
		b.MouseButton1Click:Connect(function()
			onClick(b)
		end)
	end
	b.Parent = parent
	return b
end

function UiLib.scroll(parent, props)
	local s = Instance.new("ScrollingFrame")
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 6
	s.ScrollBarImageColor3 = Theme.accent
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.CanvasSize = UDim2.new(0, 0, 0, 0)
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.ScrollingEnabled = true
	if props then
		for k, v in pairs(props) do
			s[k] = v
		end
	end
	UiLib.list(s, 6)
	s.Parent = parent
	return s
end

-- Прогресс-бар
function UiLib.progress(parent, props)
	local bg = Instance.new("Frame")
	bg.Name = "ProgressBG"
	bg.BackgroundColor3 = Theme.panelDark
	bg.BorderSizePixel = 0
	if props then
		for k, v in pairs(props) do
			if k ~= "fillColor" then
				bg[k] = v
			end
		end
	end
	UiLib.round(bg, 999)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = props and props.fillColor or Theme.accent
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	UiLib.round(fill, 999)
	fill.Parent = bg
	bg.Parent = parent
	return bg, fill
end

return UiLib
