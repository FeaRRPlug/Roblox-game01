local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local UITheme = {}
UITheme.Colors = table.freeze({
	PanelTop = Color3.fromRGB(22, 26, 34),
	PanelBottom = Color3.fromRGB(13, 15, 20),
	Header = Color3.fromRGB(28, 33, 43),
	Inset = Color3.fromRGB(17, 20, 26),
	Outline = Color3.fromRGB(10, 12, 15),
	Steel = Color3.fromRGB(88, 102, 122),
	Metal = Color3.fromRGB(34, 41, 52),
	Close = Color3.fromRGB(235, 68, 78),
	Text = Color3.fromRGB(240, 245, 250),
	Muted = Color3.fromRGB(177, 188, 202),
	Yellow = Color3.fromRGB(255, 178, 40),
	Orange = Color3.fromRGB(235, 125, 18),
	DarkText = Color3.fromRGB(16, 18, 22),
	Track = Color3.fromRGB(11, 13, 17),
	Mint = Color3.fromRGB(52, 245, 178),
})
UITheme.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
UITheme.Heading = Enum.Font.BuilderSansBold
UITheme.Body = Enum.Font.BuilderSansMedium

local colors = UITheme.Colors
local elements: {[string]: GuiObject} = {}

function UITheme.RegisterElement(id: string, guiObject: GuiObject)
	elements[id] = guiObject
	guiObject.Destroying:Once(function()
		if elements[id] == guiObject then elements[id] = nil end
	end)
end

function UITheme.GetElement(id: string): GuiObject?
	return elements[id]
end

local function corner(gui, radius)
	local rounded = Instance.new("UICorner")
	rounded.CornerRadius = radius
	rounded.Parent = gui
end

local function stroke(gui, color, thickness)
	local border = Instance.new("UIStroke")
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.Color = color
	border.Thickness = thickness
	border.Parent = gui
end

local function frame(parent, name, size, color)
	local gui = Instance.new("Frame")
	gui.Name = name
	gui.Size = size
	gui.BackgroundColor3 = color
	gui.BorderSizePixel = 0
	gui.Parent = parent
	return gui
end

function UITheme.Gradient(gui, top, bottom, rotation)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(top, bottom)
	gradient.Rotation = rotation or 35
	gradient.Parent = gui
	return gradient
end

function UITheme.StyleWindow(window, headerHeight)
	window.BackgroundColor3 = Color3.new(1, 1, 1)
	corner(window, UDim.new(0, 10))
	stroke(window, colors.Steel, 1.5)
	UITheme.Gradient(window, colors.PanelTop, colors.PanelBottom, 90)
	local top = if headerHeight then headerHeight + 8 else 4
	local inset = frame(window, "Inset", UDim2.new(1, -8, 1, -top - 4), colors.Inset)
	inset.Position = UDim2.fromOffset(4, top)
	corner(inset, UDim.new(0, 6))
	if headerHeight then
		local header = frame(window, "Header", UDim2.new(1, -8, 0, headerHeight), colors.Header)
		header.Position = UDim2.fromOffset(4, 4)
		corner(header, UDim.new(0, 6))
	end
end

function UITheme.CreateWindow(parent, name, size, headerHeight)
	local window = frame(parent, name, size, colors.PanelTop)
	UITheme.StyleWindow(window, headerHeight)
	return window
end

local function button(parent, name, size, content, hazard, tint)
	tint = tint or colors.Metal
	local control = Instance.new("TextButton")
	control.Name = name
	control.Size = size
	control.Text = content
	control.Font = UITheme.Heading
	control.TextSize = 16
	control.BorderSizePixel = 0
	control.AutoButtonColor = false
	control.Selectable = true
	control.Parent = parent
	local radius = UDim.new(0, 8)
	corner(control, radius)
	stroke(control, colors.Outline, 1.5)

	local gradient
	local stripes
	if hazard then
		local edgeWidth = 12
		local textInset = edgeWidth + 4
		local padding = Instance.new("UIPadding")
		padding.PaddingLeft = UDim.new(0, textInset)
		padding.PaddingRight = UDim.new(0, textInset)
		padding.Parent = control
		control.ClipsDescendants = true
		gradient = UITheme.Gradient(control, colors.Yellow, colors.Orange, 90)
		-- UICorner on a TextButton rounds its background. CanvasGroup masks the stripes.
		stripes = Instance.new("CanvasGroup")
		stripes.Name = "SafetyStripes"
		stripes.Size = UDim2.new(1, textInset * 2, 1, 0)
		stripes.Position = UDim2.fromOffset(-textInset, 0)
		stripes.BackgroundTransparency = 1
		stripes.BorderSizePixel = 0
		stripes.Interactable = false
		corner(stripes, radius)
		stripes.Parent = control
		for side = 0, 1 do
			local edge = frame(stripes, if side == 0 then "Left" else "Right", UDim2.new(0, edgeWidth, 1, 0), Color3.new())
			edge.BackgroundTransparency = 1
			edge.ClipsDescendants = true
			edge.AnchorPoint = Vector2.new(side, 0)
			edge.Position = UDim2.fromScale(side, 0)
			for index = 1, 3 do
				local stripe = frame(edge, "Stripe", UDim2.fromOffset(12, 2), colors.Outline)
				stripe.BackgroundTransparency = .25
				stripe.AnchorPoint = Vector2.new(.5, .5)
				stripe.Position = UDim2.fromScale(.5, index / 4)
				stripe.Rotation = -45
			end
		end
	end
	local scale = Instance.new("UIScale")
	scale.Parent = control
	local tween
	local hovered, pressed = false, false
	local function updateStyle()
		local enabled = control.Interactable
		local bright = hazard and enabled
		control.BackgroundColor3 = if bright then Color3.new(1, 1, 1) elseif enabled then tint else colors.Metal
		control.TextColor3 = if bright then colors.DarkText elseif enabled then colors.Text else colors.Muted
		if gradient then gradient.Enabled = bright end
		if stripes then stripes.Visible = bright end
	end
	local function update()
		local enabled = control.Interactable
		if tween then tween:Cancel() end
		local target = if not enabled then 1 elseif pressed then .96 elseif hovered then 1.035 else 1
		if GuiService.ReducedMotionEnabled then
			scale.Scale = 1
		else
			tween = TweenService:Create(scale, TweenInfo.new(.12), {Scale = target})
			tween:Play()
		end
	end
	local function isActivation(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonA
	end
	control.MouseEnter:Connect(function()
		hovered = true
		update()
	end)
	control.MouseLeave:Connect(function()
		hovered, pressed = false, false
		update()
	end)
	control.InputBegan:Connect(function(input)
		if isActivation(input) then
			pressed = true
			update()
		end
	end)
	control.InputEnded:Connect(function(input)
		if isActivation(input) then
			pressed = false
			update()
		end
	end)
	control:GetPropertyChangedSignal("Interactable"):Connect(function()
		pressed = false
		updateStyle()
		update()
	end)
	control.Destroying:Once(function() if tween then tween:Cancel() end end)
	updateStyle()
	return control
end

function UITheme.CreateHazardButton(parent, name, size, content)
	return button(parent, name, size, content, true)
end

function UITheme.CreateMetalButton(parent, name, size, content, tint)
	return button(parent, name, size, content, false, tint)
end

function UITheme.CreateProgressBar(parent, name, size)
	local track = frame(parent, name, size, colors.Track)
	local fill = frame(track, "Fill", UDim2.fromScale(0, 1), colors.Mint)
	corner(track, UDim.new(1, 0))
	corner(fill, UDim.new(1, 0))
	return track, fill
end

local branchIcons = {
	radius={"..#..",".###.","##.##",".###.","..#.."},
	cap={".###.","#####","##.##","#####","#####"},
	force={"#...#","##.##",".###.","..#..","..#.."},
	income={".###.","##.##",".###.","##.##",".###."},
	press={"#####","..#..","#####",".###.","#####"},
	luck={"..#..","#.#.#",".###.","##.##","#...#"},
	impulse={"...##","..##.",".###.","..#..",".#..."},
	drone={"#...#",".###.","#####",".###.","#...#"},
	dismantle={"##..#",".##.#","..##.","..###","...##"},
	automation={".#.#.","#####","#.#.#","#####",".#.#."},
	overload={"..#..",".###.","#####",".###.","#.#.#"},
	pressEngineering={"##.##","##.##",".....","#####",".###."},
	movement={"...##","..##.","#####","..##.","...##"},
}

function UITheme.BranchIcon(parent, branch, accent)
	local icon=frame(parent,"BranchIcon",UDim2.fromOffset(40,40),colors.Track)
	icon.AnchorPoint=Vector2.new(.5,0)
	icon.Position=UDim2.new(.5,0,0,1)
	corner(icon,UDim.new(0,5))
	stroke(icon,accent,1)
	for row,line in branchIcons[branch] do
		for column=1,5 do
			if line:sub(column,column)=="#" then
				local pixel=frame(icon,"Pixel",UDim2.fromOffset(5,5),accent)
				pixel.Position=UDim2.fromOffset(5+(column-1)*6,5+(row-1)*6)
				corner(pixel,UDim.new(0,1))
			end
		end
	end
	return icon
end

return UITheme
