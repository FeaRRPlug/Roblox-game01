local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UiSession = require(script.Parent:WaitForChild("UiSession"))
local atlasIcon = require(script.Parent:WaitForChild("IconAtlas"))

local UITheme = {}
local exported = ReplicatedStorage:WaitForChild("ExportedUI")
UITheme.Colors = table.freeze({
	PanelTop = Color3.new(.239, .255, .29),
	PanelBottom = Color3.fromRGB(22, 25, 34),
	Header = Color3.new(.11, .122, .157),
	Inset = Color3.fromRGB(26, 28, 33),
	Outline = Color3.new(.129, .133, .153),
	Steel = Color3.fromRGB(132, 140, 153),
	Metal = Color3.fromRGB(38, 42, 51),
	Close = Color3.fromRGB(255, 164, 32),
	Text = Color3.fromRGB(233, 229, 218),
	Muted = Color3.fromRGB(177, 188, 202),
	Yellow = Color3.fromRGB(252, 188, 82),
	Orange = Color3.fromRGB(251, 163, 29),
	DarkText = Color3.fromRGB(16, 18, 22),
	Track = Color3.fromRGB(11, 13, 17),
	Mint = Color3.new(.325, .945, .714),
})
UITheme.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
local family = "rbxasset://fonts/families/Montserrat.json"
UITheme.Heading = Font.new(family, Enum.FontWeight.Bold)
UITheme.Body = Font.new(family, Enum.FontWeight.Medium)
UITheme.Action = Font.new(family, Enum.FontWeight.Heavy)

local colors = UITheme.Colors
local buttonContentOffset = 5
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

local function frame(parent, name, size, color)
	local gui = Instance.new("Frame")
	gui.Name = name
	gui.Size = size
	gui.BackgroundColor3 = color
	gui.BorderSizePixel = 0
	gui.Parent = parent
	return gui
end

function UITheme.Template(screen, ...)
	local node = exported:WaitForChild(screen)
	for _, name in {...} do
		node = node:WaitForChild(name)
	end
	return node
end

function UITheme.CloneVisual(source)
	local visual = source:Clone()
	visual.Active = false
	visual.Selectable = false
	for _, child in visual:GetDescendants() do
		if child:IsA("UIAspectRatioConstraint") then
			child:Destroy()
		elseif child:IsA("GuiObject") then
			child.Active = false
			child.Selectable = false
		end
	end
	return visual
end

local function layer(source, parent, name, size, position)
	local visual = UITheme.CloneVisual(source)
	visual.Name = name
	visual.AnchorPoint = Vector2.zero
	visual.Position = position or UDim2.fromOffset(0, 0)
	visual.Size = size
	visual.Parent = parent
	return visual
end

local function from(parent, name)
	return parent:WaitForChild(name)
end

local template = UITheme.Template
function UITheme.CreatePlate(parent, name, size, source)
	source = source or template("8. Настройки", "Строка: Эффекты")
	local balance = source:FindFirstChild("Rectangle 58") ~= nil
	local plate = layer(from(source, if balance then "Rectangle 58" else "Rectangle 55"), nil, name, size)
	plate.BackgroundColor3 = colors.Outline
	local rim = layer(from(source, if balance then "Rectangle 60" else "Rectangle 56"), plate,
		"InnerRim", UDim2.new(1, -2, 1, -2), UDim2.fromOffset(1, 1))
	rim.BackgroundTransparency = 1
	rim.UIStroke.Color = colors.Steel
	local inset = layer(from(source, if balance then "Rectangle 59" else "Rectangle 57"), plate,
		"Inset", UDim2.new(1, -4, 1, -4), UDim2.fromOffset(2, 2))
	-- The exported white placeholder is a recessed surface behind live text.
	inset.BackgroundColor3 = colors.Inset
	plate.Parent = parent
	return plate
end

function UITheme.CreateWindow(parent, name, size, headerHeight)
	local source = template("8. Настройки")
	local window = layer(from(source, "Рамка внешняя"), nil, name, size)
	window.BackgroundColor3 = colors.PanelBottom
	local edge = Instance.new("UIStroke")
	edge.Color = colors.Steel
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = window
	local rim = layer(from(source, "Обводка внутренняя"), window,
		"InnerRim", UDim2.new(1, -6, 1, -6), UDim2.fromOffset(3, 3))
	rim.BackgroundTransparency = 1
	rim.UIStroke.Color = colors.Steel:Lerp(colors.Track, .5)
	local top = if headerHeight then headerHeight + 4 else 5
	local inset = layer(from(source, "Полотно фон"), window, "Inset",
		UDim2.new(1, -10, 1, -top - 5), UDim2.fromOffset(5, top))
	inset.BackgroundColor3 = colors.Inset
	if headerHeight then
		local header = layer(from(source, "Шапка фон"), window, "Header",
			UDim2.new(1, -10, 0, headerHeight), UDim2.fromOffset(5, 4))
		header.BackgroundColor3 = colors.PanelBottom
		local divider = frame(header, "Divider", UDim2.new(1, 0, 0, 1), colors.Steel)
		divider.Position = UDim2.new(0, 0, 1, -1)
	end
	window.Parent = parent
	return window
end

local hoverMotion = TweenInfo.new(.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local pressMotion = TweenInfo.new(.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local releaseMotion = TweenInfo.new(.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

function UITheme.BindPress(control, face, color)
	local rest = face.Position
	local hovered, held = false, nil
	local offset = 0
	local releaseConnection
	local faceTween
	local function update(motion, targetOffset)
		offset = targetOffset
		if faceTween then faceTween:Cancel() end
		local animate = UiSession.effects and not GuiService.ReducedMotionEnabled
		local enabled = control.Active and control.Interactable
		local bright = enabled and hovered and not held
		local position = rest + UDim2.fromOffset(0, if animate and enabled then offset else 0)
		local tint = color and color(bright)
		if animate then
			local goal = {Position = position}
			if tint then goal.BackgroundColor3 = tint end
			faceTween = TweenService:Create(face, motion, goal)
			faceTween:Play()
		else
			face.Position = position
			if tint then face.BackgroundColor3 = tint end
		end
	end
	local function release()
		if releaseConnection then releaseConnection:Disconnect() end
		releaseConnection, held = nil, nil
		update(releaseMotion, 0)
	end
	control.MouseEnter:Connect(function()
		hovered = true
		if not held then update(hoverMotion, 0) end
	end)
	control.MouseLeave:Connect(function()
		hovered = false
		release()
	end)
	control.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if held or not control.Active or not control.Interactable then return end
		if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch
			and input.KeyCode ~= Enum.KeyCode.ButtonA then return end
		held = input
		releaseConnection = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
			if held == input and (input.UserInputState == Enum.UserInputState.End
				or input.UserInputState == Enum.UserInputState.Cancel) then
				release()
			end
		end)
		update(pressMotion, 3)
	end)
	control.InputEnded:Connect(function(input)
		if input == held then release() end
	end)
	control:GetPropertyChangedSignal("Active"):Connect(release)
	control:GetPropertyChangedSignal("Interactable"):Connect(release)
	control.Destroying:Once(function()
		if releaseConnection then releaseConnection:Disconnect() end
		if faceTween then faceTween:Cancel() end
	end)
	return function()
		update(hoverMotion, offset)
	end
end

local function button(parent, name, size, content, hazard, tint, source, striped)
	tint = tint or colors.Inset
	local control = Instance.new("TextButton")
	control.Name = name
	control.Size = size
	control.Text = content
	control.FontFace = if hazard then UITheme.Action else UITheme.Heading
	control.TextSize = 16
	control.BorderSizePixel = 0
	control.BackgroundTransparency = 1
	control.TextTransparency = 1
	control.AutoButtonColor = false
	control.Active = true
	control.Selectable = true
	local metal = template("24. Коллекция лома", "Вкладка: Трофеи")
	local action = template("7. Обучение 2/5", "Кнопка: Далее >")
	local close = hazard and content == "X"
	local tab = control:GetAttributeChangedSignal("SelectedTab")
	local faceSize = UDim2.new(1, 0, 1, -3)
	local base = layer(from(metal, "Rectangle 58"), control, "Bevel", faceSize, UDim2.fromOffset(0, 3))
	local faceSource = if close then template("8. Настройки", "Кнопка выход", "Поверхность")
		elseif hazard then source or from(action, "Поверхность") else source or from(metal, "Rectangle 59")
	local face = layer(faceSource, control, "Surface", faceSize)
	face.ClipsDescendants = false
	for _, layerGui in {base, face} do
		layerGui.AnchorPoint = Vector2.new(.5, 0)
		layerGui.Position = UDim2.new(.5, 0, 0, layerGui.Position.Y.Offset)
	end
	local edge = face:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	edge.Color = if hazard then colors.Yellow else colors.Steel
	edge.Parent = face
	local gradient
	if hazard then
		gradient = face:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(Color3.fromRGB(255, 199, 100), colors.Close)
		gradient.Rotation = 90
		gradient.Parent = face
	end
	local stripes = {}
	local gutter = 0
	if hazard and not close and striped then
		gutter = math.clamp(math.floor(size.X.Offset * .14), 20, 38)
		local mask = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(.16, 0), NumberSequenceKeypoint.new(.17, 1),
			NumberSequenceKeypoint.new(.32, 1), NumberSequenceKeypoint.new(.33, 0),
			NumberSequenceKeypoint.new(.48, 0), NumberSequenceKeypoint.new(.49, 1),
			NumberSequenceKeypoint.new(.64, 1), NumberSequenceKeypoint.new(.65, 0),
			NumberSequenceKeypoint.new(.80, 0), NumberSequenceKeypoint.new(.81, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		for side = 0, 1 do
			local strip = frame(face, "HazardStripe", UDim2.new(0, gutter, 1, 0), colors.DarkText)
			strip.AnchorPoint = Vector2.new(side, 0)
			strip.Position = UDim2.fromScale(side, 0)
			face:FindFirstChildOfClass("UICorner"):Clone().Parent = strip
			local bands = Instance.new("UIGradient")
			bands.Rotation = 45
			bands.Transparency = mask
			bands.Parent = strip
			table.insert(stripes, strip)
		end
	end
	local foreground = frame(face, "Foreground", UDim2.fromScale(1, 1), colors.Track)
	foreground.BackgroundTransparency = 1
	local label = Instance.new("TextLabel")
	label.Name = "Caption"
	label.Active = false
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(.5, .5)
	label.Position = UDim2.fromScale(.5, .5)
	label.Size = UDim2.new(1, -2 * gutter - 8, 1, -2)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.ClipsDescendants = true
	label.Parent = foreground
	if close and atlasIcon(foreground, "close", 17, UDim2.fromScale(.5, .5)) then
		label.Visible = false
	end
	control.TextXAlignment = label.TextXAlignment
	control.TextYAlignment = label.TextYAlignment
	for _, property in {"Text", "TextColor3", "TextSize", "TextScaled", "TextWrapped",
		"FontFace", "RichText", "AutoLocalize"} do
		local function sync() label[property] = control[property] end
		control:GetPropertyChangedSignal(property):Connect(sync)
		sync()
	end
	control.ChildAdded:Connect(function(child)
		task.defer(function()
			if child.Parent ~= control or child == face or child == base or face.Parent ~= control then return end
			if child:IsA("UIPadding") or child:IsA("UITextSizeConstraint") then
				child.Parent = label
			elseif child:IsA("GuiObject") then
				child.ZIndex = foreground.ZIndex
				child.Parent = foreground
			end
		end)
	end)
	local function syncLayer()
		base.ZIndex = control.ZIndex
		face.ZIndex = base.ZIndex + 1
		for _, stripe in stripes do stripe.ZIndex = face.ZIndex end
		foreground.ZIndex = face.ZIndex + buttonContentOffset
		for _, child in foreground:GetChildren() do
			child.ZIndex = foreground.ZIndex
		end
	end
	control:GetPropertyChangedSignal("ZIndex"):Connect(syncLayer)
	syncLayer()

	local function keyColor(hovered)
		if gradient and gradient.Enabled then
			local shade = if hovered then 1 else .98
			return Color3.new(shade, shade, shade)
		end
		return if hovered then control.BackgroundColor3:Lerp(Color3.new(1, 1, 1), .08) else control.BackgroundColor3
	end
	local function updateStyle()
		local enabled = control.Active and control.Interactable
		local bright = enabled and (hazard or control:GetAttribute("SelectedTab")==true)
		if bright and not gradient then
			gradient=Instance.new("UIGradient")
			gradient.Color=ColorSequence.new(Color3.fromRGB(255,199,100),colors.Close)
			gradient.Rotation=90
			gradient.Parent=face
		end
		control.BackgroundColor3 = if bright then Color3.new(1, 1, 1) elseif enabled then tint else colors.Metal
		control.TextColor3 = if not enabled then colors.Muted
			elseif bright and not control:GetAttribute("Stacked") then colors.DarkText else colors.Text
		base.BackgroundColor3 = if bright then Color3.fromRGB(147, 75, 12) else colors.Outline
		edge.Color = if bright then colors.Yellow else colors.Steel
		if gradient then gradient.Enabled = bright end
		for _, decoration in stripes do decoration.Visible = bright end
	end
	updateStyle()
	face.BackgroundColor3 = keyColor(false)
	local refresh = UITheme.BindPress(control, face, keyColor)
	control:GetPropertyChangedSignal("BackgroundColor3"):Connect(refresh)
	local function refreshStyle()
		updateStyle()
		refresh()
	end
	control:GetPropertyChangedSignal("Active"):Connect(refreshStyle)
	control:GetPropertyChangedSignal("Interactable"):Connect(refreshStyle)
	tab:Connect(refreshStyle)
	control:GetAttributeChangedSignal("Stacked"):Connect(refreshStyle)
	control.Parent = parent
	return control
end

function UITheme.CreateHazardButton(parent, name, size, content, source, striped)
	return button(parent, name, size, content, true, nil, source, striped)
end

function UITheme.CreateMetalButton(parent, name, size, content, tint, source)
	return button(parent, name, size, content, false, tint, source)
end

function UITheme.CreateProgressBar(parent, name, size, source)
	source = source or template("3. Новая находка", "Полоса прогресса 100%")
	local track = layer(from(source, "Внешняя рамка"), parent, name, size)
	track.BackgroundColor3 = colors.Metal
	local groove = layer(from(source, "Желоб"), track, "Groove",
		UDim2.new(1, -2, 1, -2), UDim2.fromOffset(1, 1))
	groove.BackgroundColor3 = colors.Track
	local fill = layer(from(source, "Заполнение"), groove, "Fill", UDim2.fromScale(0, 1))
	fill.BackgroundColor3 = colors.Mint
	return track, fill
end

local icons = {
	radius={"..#..",".###.","##.##",".###.","..#.."},
	cap={".###.","#...#","#####","#.#.#","#####"},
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
	launch={"..#..",".###.",".#.#.","#####","#.#.#"},
	growth={"....#","...##","..###","..###","#####"},
	settings={"..#..","#.#.#",".#.#.","#.#.#","..#.."},
	research={".###.","..#..","..#..",".#.#.","#####"},
	collection={".###.","#...#","#####","#...#","#####"},
	shop={".###.","#####","#.#.#","#...#","#####"},
	orders={"#.###",".....","#.###",".....","#.###"},
	target={".###.","#...#","#.#.#","#...#",".###."},
	effects={"..#..","..#..","#####","..#..","..#.."},
	skins={"..##.##..",".##...##.","###...###","#########","..##.##..","..#...#..","..##.##..","..#####..","..#####.."},
	thermal={"....#....","...##....","...###.#.",".#.#####.",".####.###","####..###","###....##",".###..##.","..#####.."},
	swarm={"..##.##..","....#....","...###...","....#....",".........","#.#...#.#",".#.....#.","###...###",".#.....#."},
	navigation={".......##",".....####","...#####.",".#######.","#####.##.","...#.##..","...####..","....##...","....#...."},
	quantum={".##...##.","#..#.#..#","#...#...#",".#.....#.","..#.#.#..",".#.....#.","#...#...#","#..#.#..#",".##...##."},
	smelting={"....#....",".#..#..#.","..#...#..","...###...","..#####..",".........",".##...##.","####.####","####.####"},
	music={".####",".#..#",".#..#","##.##","##.##"},
	magnet={"##.##","##.##","#...#","#...#",".###."},
	play={"#....","###..","#####","###..","#...."},
	square={"#####","#...#","#...#","#...#","#####"},
	triangle={"..#..",".#.#.",".#.#.","#...#","#####"},
	circle={".###.","#...#","#...#","#...#",".###."},
	full={".###.","#####","#####","#####","#####"},
	low={".###.","#...#","#...#","#...#","#####"},
	snow={"#.#.#",".###.","#####",".###.","#.#.#"},
	ice={"..#..",".#.#.","#.#.#","#.#.#",".###."},
	close={"#...#",".#.#.","..#..",".#.#.","#...#"},
	coin={".###.","#.#.#","#####","#.#.#",".###."},
	workshop={"....#",".#..#","##.##","#.#.#","#####"},
	language={".###.","#.#.#","#####","#.#.#",".###."},
	invite={".#...","###.#",".#.##","###.#","###.."},
}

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

function UITheme.CreateIcon(parent, kind, size, position, color)
	local sprite = atlasIcon(parent, kind, size, position)
	if sprite then return sprite end
	local icon = frame(nil, "Icon", UDim2.fromOffset(size, size), color)
	icon.BackgroundTransparency = 1
	icon.AnchorPoint = Vector2.new(.5, .5)
	icon.Position = position
	local pattern=icons[kind] or icons.target
	local n=#pattern
	local run=if n==5 then "#" else "#+"
	for row,line in pattern do
		local first,last=string.find(line,run)
		while first do
			local pixel=frame(icon,"Pixel",UDim2.fromScale((last-first+1)/n,1/n),color)
			pixel.Position=UDim2.fromScale((first-1)/n,(row-1)/n)
			if n==5 then
				pixel.Size=UDim2.fromScale(.18,.18)
				corner(pixel,UDim.new(0,1))
			end
			first,last=string.find(line,run,last+1)
		end
	end
	icon.Parent = parent
	return icon
end

function UITheme.ButtonIcon(button, kind)
	local face = button.Surface
	local foreground = face.Foreground
	local caption = foreground.Caption
	local icon = UITheme.CreateIcon(foreground, kind, 20, UDim2.fromScale(.5, .5), button.TextColor3)
	icon.ZIndex = foreground.ZIndex
	local function arrange()
		if button:GetAttribute("Stacked") then
			face.Size = UDim2.fromOffset(44, 41)
			button.Bevel.Size = face.Size
			icon.Visible = true
			icon.Size = UDim2.fromOffset(32, 32)
			icon.Position = UDim2.fromScale(.5, .5)
			caption.Size = UDim2.fromOffset(110, 17)
			caption.Position = UDim2.new(.5, 0, 1, 13)
			return
		end
		face.Size = UDim2.new(1, 0, 1, -3)
		button.Bevel.Size = face.Size
		local width = button.AbsoluteSize.X
		if kind=="skins" then caption.Visible=width>=70 end
		if kind=="skins" and width<100 then
			local compact=width<70
			local side=if compact then 25 else 18
			icon.Visible=true
			icon.Size=UDim2.fromOffset(side,side)
			icon.Position=if compact then UDim2.fromScale(.5,.5) else UDim2.new(0,15,.5,0)
			caption.Position=UDim2.new(.5,11,.5,0)
			caption.Size=UDim2.new(1,-30,1,-2)
			return
		end
		local inset = if width < 100 then 4 elseif width < 150 then 23 else 30
		icon.Visible = inset > 4
		local side = if inset == 23 then 17 else 21
		icon.Size = UDim2.fromOffset(side, side)
		caption.Size = UDim2.new(1, -2 * inset, 1, -2)
		caption.Position = UDim2.fromScale(.5, .5)
		-- Measure the rendered translation, keeping equal room on both sides of the text.
		local fraction = math.min(1, caption.TextBounds.X / math.max(1, caption.AbsoluteSize.X))
		icon.Position = UDim2.new(.5 - .5 * fraction, inset * fraction - side / 2 - 4, .5, 0)
	end
	button:GetAttributeChangedSignal("Stacked"):Connect(arrange)
	button:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	caption:GetPropertyChangedSignal("TextBounds"):Connect(arrange)
	arrange()
	if icon:IsA("Frame") then
		-- Stacked captions sit outside the button, while the glyph stays on the bright face.
		local gradient = face:FindFirstChildOfClass("UIGradient")
		local function tintGlyph()
			local ink = if gradient and gradient.Enabled then colors.DarkText else button.TextColor3
			if button.Name=="SkinsShortcut" then ink=colors.Mint end
			for _, pixel in icon:GetChildren() do pixel.BackgroundColor3 = ink end
		end
		button:GetPropertyChangedSignal("TextColor3"):Connect(tintGlyph)
		if gradient then gradient:GetPropertyChangedSignal("Enabled"):Connect(tintGlyph) end
		tintGlyph()
	end
end

function UITheme.BranchIcon(parent, branch, accent)
	local icon=frame(parent,"BranchIcon",UDim2.fromOffset(40,40),colors.Track)
	icon.AnchorPoint=Vector2.new(.5,0)
	icon.Position=UDim2.new(.5,0,0,1)
	corner(icon,UDim.new(0,5))
	stroke(icon,accent,1)
	UITheme.CreateIcon(icon,branch,30,UDim2.fromScale(.5,.5),accent)
	return icon
end

return UITheme
