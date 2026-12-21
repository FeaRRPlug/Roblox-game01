local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UiSession = require(script.Parent:WaitForChild("UiSession"))

local UITheme = {}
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
	-- ExportedUI: outer frame, inner keyline, header and recessed canvas.
	window.BackgroundColor3 = colors.PanelTop
	corner(window, UDim.new(0, 12))
	local rim = frame(window, "InnerRim", UDim2.new(1, -6, 1, -6), colors.Outline)
	rim.BackgroundTransparency = 1
	rim.Position = UDim2.fromOffset(3, 3)
	corner(rim, UDim.new(0, 10))
	stroke(rim, colors.Outline, 2)
	local top = if headerHeight then headerHeight + 4 else 4
	local inset = frame(window, "Inset", UDim2.new(1, -8, 1, -top - 4), Color3.new(1, 1, 1))
	inset.Position = UDim2.fromOffset(4, top)
	corner(inset, UDim.new(0, 8))
	UITheme.Gradient(inset, colors.Inset, colors.PanelBottom, 90)
	if headerHeight then
		local header = frame(window, "Header", UDim2.new(1, -8, 0, headerHeight), colors.Header)
		header.Position = UDim2.fromOffset(4, 4)
		corner(header, UDim.new(0, 8))
	end
end

function UITheme.StylePlate(plate)
	plate.BackgroundColor3 = colors.Metal
	corner(plate, UDim.new(0, 8))
	local face = frame(plate, "Recess", UDim2.new(1, -4, 1, -4), Color3.new(1, 1, 1))
	face.Position = UDim2.fromOffset(2, 2)
	corner(face, UDim.new(0, 6))
	stroke(face, colors.Steel, 1)
	UITheme.Gradient(face, colors.Inset, colors.PanelBottom, 90)
end

function UITheme.CreateWindow(parent, name, size, headerHeight)
	local window = frame(parent, name, size, colors.PanelTop)
	UITheme.StyleWindow(window, headerHeight)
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

local function button(parent, name, size, content, hazard, tint)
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
	local radius = UDim.new(0, 8)
	local base = frame(control, "KeyBase", UDim2.new(1, 0, 1, -4), colors.Outline)
	base.Position = UDim2.fromOffset(0, 4)
	corner(base, radius)
	local face = frame(control, "KeyFace", base.Size, tint)
	corner(face, radius)
	stroke(face, colors.Steel, 1)

	local gradient = if hazard then UITheme.Gradient(face, colors.Yellow, colors.Orange, 90)
		else UITheme.Gradient(face, Color3.new(1, 1, 1), Color3.new(.70, .72, .76), 90)
	local stripes
	if hazard and content ~= "×" then
		local edgeWidth = 12
		stripes = Instance.new("CanvasGroup")
		stripes.Name = "SafetyStripes"
		stripes.Size = UDim2.fromScale(1, 1)
		stripes.BackgroundTransparency = 1
		stripes.BorderSizePixel = 0
		stripes.Interactable = false
		corner(stripes, radius)
		stripes.Parent = face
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
	local label = Instance.new("TextLabel")
	label.Name = "KeyLabel"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(.5, .5)
	label.Position = UDim2.fromScale(.5, .5)
	label.Size = if stripes then UDim2.new(1, -26, 1, 0) else UDim2.fromScale(1, 1)
	label.Parent = face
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
		if hazard and gradient.Enabled then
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
		gradient.Enabled = not hazard or bright
		if stripes then stripes.Visible = bright end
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

function UITheme.CreateHazardButton(parent, name, size, content)
	return button(parent, name, size, content, true)
end

function UITheme.CreateMetalButton(parent, name, size, content, tint)
	return button(parent, name, size, content, false, tint)
end

function UITheme.CreateProgressBar(parent, name, size)
	local track = frame(parent, name, size, colors.Metal)
	local groove = frame(track, "Groove", UDim2.new(1, -2, 1, -2), colors.Track)
	groove.Position = UDim2.fromOffset(1, 1)
	local fill = frame(groove, "Fill", UDim2.fromScale(0, 1), colors.Mint)
	corner(track, UDim.new(1, 0))
	corner(groove, UDim.new(1, 0))
	corner(fill, UDim.new(1, 0))
	stroke(track, colors.Steel, 1)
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
