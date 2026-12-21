local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local I18n = require(script.Parent:WaitForChild("I18n"))
local UiSession = require(script.Parent:WaitForChild("UiSession"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local UITheme=require(script.Parent:WaitForChild("UITheme"))
local colors = UITheme.Colors
local Ui = {
	ink = colors.Text,
	muted = colors.Muted,
	dark = colors.Track,
	paper = colors.PanelTop,
	inset = colors.Inset,
	line = colors.Steel,
	amber = colors.Yellow,
	amberInk = colors.DarkText,
}
local align = Enum.TextXAlignment

function Ui.screen(name, order)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = UITheme.ScreenInsets
	gui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
	gui.Parent = playerGui
	return gui
end

function Ui.backdrop(screen)
	local layer = Ui.screen(screen.Name .. "Backdrop", screen.DisplayOrder - 1)
	layer.SafeAreaCompatibility = Enum.SafeAreaCompatibility.FullscreenExtension
	layer.ClipToDeviceSafeArea = false
	layer.Enabled = screen.Enabled
	screen:GetPropertyChangedSignal("Enabled"):Connect(function()
		layer.Enabled = screen.Enabled
	end)
	screen.Destroying:Once(function() layer:Destroy() end)
	return layer
end

function Ui.corner(element, amount)
	local rounded = Instance.new("UICorner")
	rounded.CornerRadius = UDim.new(0,amount)
	rounded.Parent = element
end

function Ui.outline(element, tint)
	local stroke = Instance.new("UIStroke")
	stroke.Color = tint or Ui.line
	stroke.Transparency = .25
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = element
end

function Ui.frame(parent, x,y,w,h, tint)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(w,h)
	frame.Position = UDim2.fromOffset(x,y)
	frame.BackgroundColor3 = tint or Ui.paper
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end

function Ui.plate(parent,x,y,w,h)
	local plate = Ui.frame(parent,x,y,w,h,colors.Inset)
	UITheme.StylePlate(plate)
	return plate
end

function Ui.bar(parent,x,y,w,h)
	local track, fill = UITheme.CreateProgressBar(parent, "Progress", UDim2.fromOffset(w,h))
	track.Position = UDim2.fromOffset(x,y)
	return fill, track
end

function Ui.label(parent, x,y,w,h, content, options)
	local opts = options or {}
	local heading = opts.heading == true
	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromOffset(x,y)
	label.Size = UDim2.fromOffset(w,h)
	label.Text = content or ""
	label.TextSize = opts.size or (if heading then 20 else 14)
	label.TextColor3 = opts.color or Ui.ink
	label.BackgroundTransparency = 1
	label.TextXAlignment = if opts.center then align.Center elseif opts.right then align.Right else align.Left
	label.Parent = parent
	label.TextWrapped=h>=label.TextSize*2.15
	label.TextScaled=true
	local cap=Instance.new("UITextSizeConstraint")
	cap.MaxTextSize=label.TextSize
	cap.MinTextSize=math.min(10,cap.MaxTextSize)
	cap.Parent=label
	label.ClipsDescendants=true
	label:GetPropertyChangedSignal("TextSize"):Connect(function() cap.MaxTextSize=math.max(cap.MinTextSize,label.TextSize) end)
	label.FontFace = if heading then UITheme.Heading else UITheme.Body
	return label
end

function Ui.press(button, surface)
	if not surface then
		surface = Ui.frame(button,0,0,0,0)
		surface.Name = "KeyFace"
		surface.Size = UDim2.fromScale(1,1)
		surface.BackgroundTransparency = 1
		local function attach(child)
			if child.Parent == button and child ~= surface and surface.Parent == button and child:IsA("GuiObject") then
				child.Parent = surface
			end
		end
		for _, child in button:GetChildren() do attach(child) end
		button.ChildAdded:Connect(function(child)
			task.defer(attach, child)
		end)
	end
	UITheme.BindPress(button, surface)
end

function Ui.flash(frame)
	if GuiService.ReducedMotionEnabled or not UiSession.effects then return end
	local stroke=Instance.new("UIStroke")
	stroke.Color=Color3.fromRGB(255,199,102)
	stroke.Thickness=2
	stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
	stroke.Parent=frame
	local tween=TweenService:Create(stroke,TweenInfo.new(.48,Enum.EasingStyle.Quad,
		Enum.EasingDirection.Out),{Thickness=5,Transparency=1})
	tween.Completed:Once(function() stroke:Destroy() end)
	tween:Play()
end

function Ui.button(parent,x,y,w,h,content,options)
	local opts = options or {}
	local size = UDim2.fromOffset(w,h)
	local button = if opts.skin == "orange" then UITheme.CreateHazardButton(parent, "Button", size, content or "")
		else UITheme.CreateMetalButton(parent, "Button", size, content or "", opts.background)
	button.Position = UDim2.fromOffset(x,y)
	button.TextSize = opts.size or 14
	button.TextColor3 = opts.color or button.TextColor3
	button.TextScaled = true
	button.TextWrapped = h >= 41
	button.ZIndex = opts.zIndex or button.ZIndex
	if opts.enabled == false then
		button.Interactable = false
		button.Selectable = false
	end
	local cap = Instance.new("UITextSizeConstraint")
	cap.MinTextSize, cap.MaxTextSize = 9, button.TextSize
	cap.Parent = button
	if opts.id then UITheme.RegisterElement(opts.id, button) end
	return button
end

local function capsule(control)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = control
end

local rgb = Color3.fromRGB
local steel = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(55, 59, 66)),
	ColorSequenceKeypoint.new(.18, rgb(138, 146, 156)),
	ColorSequenceKeypoint.new(.52, rgb(49, 53, 59)),
	ColorSequenceKeypoint.new(.82, rgb(41, 44, 49)),
	ColorSequenceKeypoint.new(1, rgb(116, 124, 134)),
})
local white = Color3.new(1, 1, 1)
local switchOff = rgb(89, 101, 114)
local switchOn = colors.Mint
-- Spectrum strip from ExportedUI's sensitivity control.
local sliderSpectrum = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.new(1, .278, .341)),
	ColorSequenceKeypoint.new(.08, Color3.new(1, .278, .341)),
	ColorSequenceKeypoint.new(.28, Color3.new(1, .549, .141)),
	ColorSequenceKeypoint.new(.5, Color3.new(1, .824, .2)),
	ColorSequenceKeypoint.new(.72, Color3.new(.604, .91, .294)),
	ColorSequenceKeypoint.new(.9, Color3.new(.259, .922, .58)),
	ColorSequenceKeypoint.new(1, Color3.new(.259, .922, .58)),
})
local spectrumKeys = sliderSpectrum.Keypoints
local switchMotion = TweenInfo.new(.20, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
local sliderMotion = TweenInfo.new(.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function controlLayer(parent, name, size, tint)
	local layer = Ui.frame(parent, 0, 0, 0, 0, tint)
	layer.Name = name
	layer.Size = size
	layer.AnchorPoint = Vector2.new(.5, .5)
	layer.Position = UDim2.fromScale(.5, .5)
	capsule(layer)
	return layer
end

local function steelLayer(parent, name, size, rotation)
	local layer = controlLayer(parent, name, size, white)
	UITheme.Gradient(layer, white, white, rotation).Color = steel
	return layer
end

local function analogControl(parent, name, x, y, w, h, diameter, railHeight)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = UDim2.fromOffset(x, y)
	button.Size = UDim2.fromOffset(w, h)
	button.BackgroundTransparency = 1
	button.TextTransparency = 1
	button.Text = ""
	button.AutoButtonColor = false
	button.SelectionOrder = y
	button.Parent = parent

	local rim = steelLayer(button, "SteelRail", UDim2.new(1, 0, 0, railHeight), 75)
	local bed = controlLayer(rim, "Groove", UDim2.new(1, -3, 1, -3), rgb(21, 24, 25))
	Ui.outline(bed, rgb(39, 43, 47))
	local fill = controlLayer(bed, "Fill", UDim2.fromScale(0, 1), white)
	fill.AnchorPoint = Vector2.new(0, .5)
	fill.Position = UDim2.fromScale(0, .5)

	local ring = steelLayer(button, "SteelThumb", UDim2.fromOffset(diameter, diameter), 55)
	Ui.outline(ring, rgb(13, 15, 17))
	local bezel = controlLayer(ring, "Bezel", UDim2.new(1, -5, 1, -5), rgb(22, 25, 28))
	local face = controlLayer(bezel, "Face", UDim2.new(1, -4, 1, -4), white)
	UITheme.Gradient(face, Color3.new(.19, .21, .24), Color3.new(.08, .095, .11), 90)
	local dot = controlLayer(face, "Indicator", UDim2.fromOffset(diameter * .34, diameter * .34), switchOff)
	UITheme.Gradient(dot, white, rgb(195, 216, 213), 90)
	return button, fill, ring, dot
end

local function animateControl(control, draw)
	local position = Instance.new("NumberValue")
	position.Name = "Travel"
	position.Parent = control
	local goal, tween
	local function stop()
		if tween then tween:Cancel(); tween = nil end
	end
	position.Changed:Connect(draw)
	local reducedMotion = GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
		if GuiService.ReducedMotionEnabled and goal ~= nil then
			stop()
			position.Value = goal
		end
	end)
	control.Destroying:Once(function()
		stop()
		reducedMotion:Disconnect()
	end)
	draw(0)
	return function(value, motion)
		local first = goal == nil
		if goal == value and motion then return end
		goal = value
		stop()
		if first or not motion or GuiService.ReducedMotionEnabled then
			position.Value = value
		else
			tween = TweenService:Create(position, motion, {Value = value})
			tween:Play()
		end
	end
end

function Ui.toggle(parent,x,y,w,h)
	local diameter = math.round(w * .42)
	local button, fill, ring, dot = analogControl(parent, "Toggle", x, y, w, h, diameter, diameter + 2)
	local setPosition = animateControl(button, function(alpha)
		local stretch = math.sin(math.pi * alpha)
		ring.Position = UDim2.new(alpha, (diameter / 2 + 1) * (1 - 2 * alpha), .5, 0)
		ring.Size = UDim2.fromOffset(diameter * (1 + .62 * stretch), diameter)
		dot.Size = UDim2.fromOffset(diameter * (.34 + .66 * stretch), diameter * .34)
		dot.BackgroundColor3 = switchOff:Lerp(switchOn, math.min(1, alpha * 2))
		fill.Size = UDim2.new(alpha, diameter * (1 - alpha), 1, 0)
		fill.BackgroundColor3 = switchOn
		fill.BackgroundTransparency = 1 - math.min(1, alpha * 2)
	end)
	return button, function(active, text)
		button.Text = text
		setPosition(if active then 1 else 0, switchMotion)
	end
end

function Ui.slider(parent,x,y,w,h)
	local button, fill, ring, dot = analogControl(parent, "Slider", x, y, w, h, h, math.round(h * .72414))
	fill.ClipsDescendants = true
	fill.BackgroundTransparency = 1
	local strip = controlLayer(fill, "Spectrum", UDim2.fromScale(1, 1), white)
	strip.AnchorPoint = Vector2.zero
	strip.Position = UDim2.fromScale(0, 0)
	UITheme.Gradient(strip, white, white, 0).Color = sliderSpectrum
	local setPosition = animateControl(button, function(alpha)
		for i = 2, #spectrumKeys do
			local left, right = spectrumKeys[i - 1], spectrumKeys[i]
			if alpha <= right.Time then
				dot.BackgroundColor3 = left.Value:Lerp(right.Value, (alpha - left.Time) / (right.Time - left.Time))
				break
			end
		end
		ring.Position = UDim2.new(alpha, (h / 2) * (1 - 2 * alpha), .5, 0)
		fill.Size = UDim2.fromScale(alpha, 1)
		fill.Visible = alpha > 0
		if alpha > 0 then strip.Size = UDim2.fromScale(1 / alpha, 1) end
	end)
	return button, function(alpha, animate)
		setPosition(math.clamp(alpha, 0, 1), if animate then sliderMotion else nil)
	end
end

function Ui.followSafeArea(element, callback)
	local screen = element:FindFirstAncestorWhichIsA("ScreenGui")
	local function update()
		local size = screen.AbsoluteSize
		if size.X > 0 and size.Y > 0 then callback(size) end
	end
	local connection = screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	element.Destroying:Once(function() connection:Disconnect() end)
	update()
end

function Ui.scaleWithViewport(element, width, height)
	local scale=element:FindFirstChildOfClass("UIScale")
	if not scale then
		scale=Instance.new("UIScale")
		scale.Parent=element
	end
	Ui.followSafeArea(element,function(view)
		local value=math.max(.01,math.min(1,(view.X-18)/width,(view.Y-16)/height))
		scale:SetAttribute("BaseScale",value)
		scale.Scale=value
	end)
end

function Ui.fade(group)
	group.Visible = false
	group.Interactable = false
	group.GroupTransparency = 1
	local visible = false
	local tween
	group.Destroying:Once(function() if tween then tween:Cancel() end end)
	return function(show)
		if visible == show then return end
		visible = show
		if tween then tween:Cancel() end
		group.Interactable = show
		group.Active = show
		local transparency = if show then 0 else 1
		if GuiService.ReducedMotionEnabled or not UiSession.effects then
			group.GroupTransparency = transparency
			group.Visible = show
			return
		end
		group.Visible = true
		tween = TweenService:Create(group, TweenInfo.new(.14), {GroupTransparency = transparency})
		tween.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and not visible then group.Visible = false end
		end)
		tween:Play()
	end
end

function Ui.loading(name, order, height)
	local screen=Ui.screen(name,order)
	local background=Ui.frame(Ui.backdrop(screen),0,0,0,0,colors.Track)
	background.Size=UDim2.fromScale(1,1)
	local group=Instance.new("CanvasGroup")
	group.Size=UDim2.fromOffset(410,height)
	group.AnchorPoint=Vector2.new(.5,.5)
	group.Position=UDim2.fromScale(.5,.5)
	group.BackgroundTransparency=1
	group.Parent=screen
	Ui.scaleWithViewport(group,410,height)
	local card=UITheme.CreateWindow(group,"Loading",UDim2.new(1,-8,1,-8))
	card.Position=UDim2.fromOffset(4,4)
	Ui.frame(card,23,24,30,3,colors.Mint)
	local title=Ui.label(card,23,40,356,36,"",{heading=true,size=32})
	local status=Ui.label(card,23,96,356,23,"",{color=colors.Muted})
	local fill=Ui.bar(card,23,125,356,8)
	local progressTween
	local function progress(amount)
		if progressTween then progressTween:Cancel() end
		progressTween=TweenService:Create(fill,TweenInfo.new(.3,Enum.EasingStyle.Quad),{Size=UDim2.fromScale(amount,1)})
		progressTween:Play()
	end
	local function finish()
		if progressTween then progressTween:Cancel() end
		fill.Size=UDim2.fromScale(1,1)
		group.Interactable=false
		local fade=TweenInfo.new(.32,Enum.EasingStyle.Quad)
		TweenService:Create(background,fade,{BackgroundTransparency=1}):Play()
		local tween=TweenService:Create(group,fade,{GroupTransparency=1})
		tween.Completed:Once(function() screen:Destroy() end)
		tween:Play()
	end
	return card,title,status,progress,finish
end

function Ui.modal(parent, name, w,h,adaptive)
	local cover = Instance.new("Frame")
	cover.Name = name
	cover.Size = UDim2.fromScale(1,1)
	cover.BackgroundTransparency = 1
	cover.BorderSizePixel = 0
	cover.Active = true
	cover.Visible = false
	cover.Parent = parent

	local box = Ui.frame(cover,0,0,w,h,Ui.paper)
	UITheme.RegisterElement(name, box)
	box.AnchorPoint = Vector2.new(.5,.5)
	box.Position = UDim2.fromScale(.5,.5)
	UITheme.StyleWindow(box, 40)
	if type(adaptive)=="function" then
		Ui.followSafeArea(box,function(view) adaptive(box,view) end)
	elseif adaptive then
		local scale = Instance.new("UIScale")
		scale.Parent = box
		Ui.followSafeArea(box,function(view)
			local width, height = math.max(1,view.X-18), math.max(1,view.Y-16)
			local fit = math.min(1,width/math.min(w,280),height/math.min(h,280))
			box.Size = UDim2.fromOffset(math.min(w,width/fit),math.min(h,height/fit))
			scale.Scale = fit
		end)
	else
		Ui.scaleWithViewport(box,w,h)
	end
	local close = Ui.button(box,0,14,32,28,"×",{size=17,zIndex=10,skin="orange",id=name .. ".close"})
	close.Position=UDim2.new(1,-46,0,14)
	close:SetAttribute("ModalClose",true)
	close.ZIndex=10
	close.Activated:Connect(function()
		UiSession.show(nil)
	end)
	local function visibility()
		cover.Visible = UiSession.started and UiSession.modal == name
	end
	UiSession.Changed:Connect(visibility)
	visibility()
	return box
end

function Ui.languagePicker(parent,x,y,width,id,onChange)
	local gap = 7
	local side = (width-gap)/2
	local ru = Ui.button(parent,x,y,side,34,"Русский",{id=id .. ".ru"})
	local en = Ui.button(parent,x+side+gap,y,side,34,"English",{id=id .. ".en"})
	for code, button in {ru=ru,en=en} do
		button.Activated:Connect(function()
			I18n.set(code)
			if onChange then
				onChange()
			end
		end)
	end
	local function update()
		for code, button in {ru=ru,en=en} do
			local current = I18n.code() == code
			button.BackgroundColor3 = if current then Ui.amber else Ui.inset
			button.TextColor3 = if current then Ui.amberInk else Ui.ink
		end
	end
	I18n.Changed:Connect(update)
	update()
end

return Ui
