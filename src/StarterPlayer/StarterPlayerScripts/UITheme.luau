local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UiSession = require(script.Parent:WaitForChild("UiSession"))

local UITheme = {}
local exported = ReplicatedStorage:WaitForChild("ExportedUI")
UITheme.Colors = table.freeze({
	PanelTop = Color3.new(.239, .255, .29),
	PanelBottom = Color3.new(.08, .095, .11),
	Header = Color3.new(.11, .122, .157),
	Inset = Color3.new(.129, .133, .153),
	Outline = Color3.new(.129, .133, .153),
	Steel = Color3.new(.18, .184, .2),
	Metal = Color3.new(.267, .271, .29),
	Close = Color3.fromRGB(235, 68, 78),
	Text = Color3.fromRGB(240, 245, 250),
	Muted = Color3.fromRGB(177, 188, 202),
	Yellow = Color3.fromRGB(252, 188, 82),
	Orange = Color3.fromRGB(251, 163, 29),
	DarkText = Color3.fromRGB(16, 18, 22),
	Track = Color3.fromRGB(11, 13, 17),
	Mint = Color3.new(.325, .945, .714),
})
UITheme.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
UITheme.Heading = Font.new("rbxasset://fonts/families/GolosText.json", Enum.FontWeight.Bold)
UITheme.Body = Font.new("rbxasset://fonts/families/GolosText.json")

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
local panelNames = {
	settings = "8. Настройки",
	programTrial = "9. Испытание двигателя",
	spaceProgram = "13. Космическая программа",
	islandInvite = "14. Команда острова",
	rocket = "15. Ракета · Арес",
	yardContracts = "17. Контракты",
	refinery = "18. Разборочная станция",
	premiumStore = "19. Магазин",
	upgrades = "21. Исследования",
	rebirthShop = "22. Мастерская",
	yardDrones = "23. Станция дронов (вкладки)",
	collection = "24. Коллекция лома",
	expedition = "1. Европа · Запуск",
	iceMenu = "34. Оттаивание",
	Panel = "7. Обучение 2/5",
	Loading = "5. Главное меню",
	RocketProgress = "26. Чертёж ракеты",
	RouteWaypoint = "33. Навигация к станции",
	Cargo = "30. Рюкзак",
	Toast = "37. Уведомления",
	Signal = "4. Сигнал из неизвестной системы",
	Event = "20. Золотой час",
}

function UITheme.CreatePlate(parent, name, size, source)
	source = source or template("8. Настройки", "Строка: Звук")
	local balance = source:FindFirstChild("Rectangle 58") ~= nil
	local plate = layer(from(source, if balance then "Rectangle 58" else "Rectangle 55"), nil, name, size)
	local rim = layer(from(source, if balance then "Rectangle 60" else "Rectangle 56"), plate,
		"InnerRim", UDim2.new(1, -2, 1, -2), UDim2.fromOffset(1, 1))
	rim.BackgroundTransparency = 1
	local inset = layer(from(source, if balance then "Rectangle 59" else "Rectangle 57"), plate,
		"Inset", UDim2.new(1, -4, 1, -4), UDim2.fromOffset(2, 2))
	-- The exported white placeholder is a recessed surface behind live text.
	inset.BackgroundColor3 = colors.Inset
	plate.Parent = parent
	return plate
end

function UITheme.CreateWindow(parent, name, size, headerHeight)
	local source = template(panelNames[name] or "24. Коллекция лома")
	local namedOuter = source:FindFirstChild("Рамка внешняя")
	local outer = namedOuter or from(source, "Rectangle 51")
	local window = layer(outer, nil, name, size)
	layer(from(source, if namedOuter then "Обводка внутренняя" else "Rectangle 52"), window,
		"InnerRim", UDim2.new(1, -6, 1, -6), UDim2.fromOffset(3, 3))
	local top = if headerHeight then headerHeight + 4 else 4
	local inset = layer(from(source, if namedOuter then "Полотно фон" else "Rectangle 54"), window,
		"Inset", UDim2.new(1, -8, 1, -top - 4), UDim2.fromOffset(4, top))
	inset.BackgroundColor3 = colors.Inset
	if headerHeight then
		layer(from(source, if namedOuter then "Шапка фон" else "Rectangle 53"), window,
			"Header", UDim2.new(1, -8, 0, headerHeight), UDim2.fromOffset(4, 4))
	end
	window.Parent = parent
	return window
end

local hoverMotion = TweenInfo.new(.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local pressMotion = TweenInfo.new(.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local releaseMotion = TweenInfo.new(.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

function UITheme.BindPress(control, face, color, glyph)
	local rest = face.Position
	local hovered, held = false, nil
	local offset = 0
	local releaseConnection
	local faceTween, glyphTween
	local function update(motion, targetOffset)
		offset = targetOffset
		if faceTween then faceTween:Cancel() end
		if glyphTween then glyphTween:Cancel() end
		local animate = UiSession.effects and not GuiService.ReducedMotionEnabled
		local enabled = control.Active and control.Interactable
		local bright = enabled and hovered and not held
		local position = rest + UDim2.fromOffset(0, if animate and enabled then offset else 0)
		local tint = color and color(bright)
		local scale = if bright and animate then .86 else 1
		if animate then
			faceTween = TweenService:Create(face, motion, {Position = position, BackgroundColor3 = tint})
			faceTween:Play()
			if glyph then
				glyphTween = TweenService:Create(glyph, motion, {Scale = scale})
				glyphTween:Play()
			end
		else
			face.Position = position
			if tint then face.BackgroundColor3 = tint end
			if glyph then glyph.Scale = scale end
		end
	end
	local function release()
		if releaseConnection then releaseConnection:Disconnect() end
		releaseConnection, held = nil, nil
		update(releaseMotion, 0)
	end
	control.MouseEnter:Connect(function()
		hovered = true
		if not held then update(hoverMotion, -1) end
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
		update(pressMotion, 4)
	end)
	control.InputEnded:Connect(function(input)
		if input == held then release() end
	end)
	control:GetPropertyChangedSignal("Active"):Connect(release)
	control:GetPropertyChangedSignal("Interactable"):Connect(release)
	control.Destroying:Once(function()
		if releaseConnection then releaseConnection:Disconnect() end
		if faceTween then faceTween:Cancel() end
		if glyphTween then glyphTween:Cancel() end
	end)
	return function()
		update(hoverMotion, offset)
	end
end

local function button(parent, name, size, content, hazard, tint, source)
	tint = tint or colors.Metal
	local control = Instance.new("TextButton")
	control.Name = name
	control.Size = size
	control.Text = content
	control.FontFace = UITheme.Heading
	control.TextSize = 16
	control.BorderSizePixel = 0
	control.BackgroundTransparency = 1
	control.TextTransparency = 1
	control.AutoButtonColor = false
	control.Selectable = true
	local metal = template("24. Коллекция лома", "Вкладка: Трофеи")
	local action = template("7. Обучение 2/5", "Кнопка: Далее >")
	local close = content == "×"
	local faceSize = UDim2.new(1, 0, 1, -4)
	local base = layer(from(metal, "Rectangle 58"), control, "KeyBase", faceSize, UDim2.fromOffset(0, 4))
	base.BackgroundColor3 = colors.Outline
	local faceSource = if source then source
		elseif close then template("24. Коллекция лома", "Кнопка выход (v2)", "Поверхность")
		elseif hazard then from(action, "Поверхность") else from(metal, "Rectangle 59")
	local face = layer(faceSource, control, "KeyFace", faceSize)
	local gradient = face:FindFirstChildOfClass("UIGradient")
	local stripes = {}
	if hazard and not close and not source then
		for _, strip in action:GetChildren() do
			if strip.Name == "Трипалоски" then
				local side = #stripes
				local decoration = UITheme.CloneVisual(strip)
				decoration.AnchorPoint = Vector2.new(side, .5)
				decoration.Position = UDim2.fromScale(side, .5)
				decoration.Size = UDim2.new(0, 12, 1, 0)
				for index = 1, 3 do
					local band = decoration["Rectangle " .. (72 + index)]
					band.AnchorPoint = Vector2.new(.5, .5)
					band.Position = UDim2.fromScale(.5, index / 4)
					band.Size = UDim2.fromOffset(14, 2)
				end
				decoration.Parent = face
				table.insert(stripes, decoration)
			end
		end
	end
	local label = layer(from(from(action, "Контент"), "Текст"), face, "KeyLabel",
		if #stripes > 0 then UDim2.new(1, -26, 1, 0) else UDim2.fromScale(1, 1),
		UDim2.fromOffset(if #stripes > 0 then 13 else 0, 0))
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.ClipsDescendants = true
	control.TextXAlignment = label.TextXAlignment
	control.TextYAlignment = label.TextYAlignment
	local glyph
	if content == "×" then
		glyph = Instance.new("UIScale")
		glyph.Parent = label
	end
	for _, property in {"Text", "TextColor3", "TextSize", "TextScaled", "TextWrapped",
		"FontFace", "TextXAlignment", "TextYAlignment", "RichText", "AutoLocalize"} do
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
				child.Parent = face
			end
		end)
	end)
	local function syncLayer()
		base.ZIndex = control.ZIndex
		face.ZIndex = control.ZIndex
		label.ZIndex = face.ZIndex + 1
	end
	control:GetPropertyChangedSignal("ZIndex"):Connect(syncLayer)
	syncLayer()

	local function keyColor(hovered)
		if gradient and gradient.Enabled then
			local shade = if hovered then 1 else 1 / 1.08
			return Color3.new(shade, shade, shade)
		end
		return if hovered then control.BackgroundColor3:Lerp(Color3.new(1, 1, 1), .08) else control.BackgroundColor3
	end
	local function updateStyle()
		local enabled = control.Active and control.Interactable
		local bright = hazard and enabled
		control.BackgroundColor3 = if bright then Color3.new(1, 1, 1) elseif enabled then tint else colors.Metal
		control.TextColor3 = if bright then colors.DarkText elseif enabled then colors.Text else colors.Muted
		if gradient then gradient.Enabled = bright end
		for _, decoration in stripes do decoration.Visible = bright end
	end
	updateStyle()
	face.BackgroundColor3 = keyColor(false)
	local refresh = UITheme.BindPress(control, face, keyColor, glyph)
	control:GetPropertyChangedSignal("BackgroundColor3"):Connect(refresh)
	local function refreshStyle()
		updateStyle()
		refresh()
	end
	control:GetPropertyChangedSignal("Active"):Connect(refreshStyle)
	control:GetPropertyChangedSignal("Interactable"):Connect(refreshStyle)
	control.Parent = parent
	return control
end

function UITheme.CreateHazardButton(parent, name, size, content, source)
	return button(parent, name, size, content, true, nil, source)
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
