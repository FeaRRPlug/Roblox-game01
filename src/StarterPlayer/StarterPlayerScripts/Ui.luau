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

function Ui.plate(parent,x,y,w,h,source)
	local plate = UITheme.CreatePlate(parent,"Plate",UDim2.fromOffset(w,h),source)
	plate.Position = UDim2.fromOffset(x,y)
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
	local label = UITheme.CloneVisual(opts.source or UITheme.Template("7. Обучение 2/5", "Обучение 2 / 5"))
	label.AnchorPoint = Vector2.zero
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
	local button = if opts.skin == "orange" then UITheme.CreateHazardButton(parent, "Button", size, content or "", opts.source)
		else UITheme.CreateMetalButton(parent, "Button", size, content or "", opts.background, opts.source)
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

local switchOff = Color3.fromRGB(89, 101, 114)
local switchOn = colors.Mint
local switchMotion = TweenInfo.new(.20, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
local sliderMotion = TweenInfo.new(.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function analogControl(source, parent, name, x, y, w, h)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = UDim2.fromOffset(x, y)
	button.Size = UDim2.fromOffset(w, h)
	button.BackgroundTransparency = 1
	button.TextTransparency = 1
	button.Text = ""
	button.AutoButtonColor = false
	button.SelectionOrder = y

	local skin = UITheme.CloneVisual(source)
	skin.Name = "ExportedSkin"
	skin.AnchorPoint = Vector2.zero
	skin.Position = UDim2.fromScale(0, 0)
	skin.Size = UDim2.fromScale(1, 1)
	local rail = skin["Внешняя рамка"]
	rail.BackgroundColor3 = colors.Metal
	skin["Желоб"].BackgroundColor3 = colors.Track

	local thumb = skin["Бегунок"]
	thumb.AnchorPoint = Vector2.new(.5, .5)
	local rim = thumb:FindFirstChild("Кольцо") or thumb["Внешнее кольцо"]
	rim.BackgroundColor3 = colors.PanelTop
	rim.Size = UDim2.fromScale(1, 1)
	skin.Parent = button
	button.Parent = parent
	return button, skin, thumb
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

function Ui.toggle(parent,x,y,w,h,row)
	local source = row:WaitForChild("Тумблер: " .. string.sub(row.Name, #"Строка: " + 1))
	local diameter = math.min(h, math.round(w * .42))
	local button, skin, ring = analogControl(source, parent, "Toggle", x, y, w, h)
	local dot = ring["Индикатор"]
	local fill = skin["Подсветка"]
	fill.AnchorPoint = Vector2.new(0, .5)
	fill.Position = UDim2.new(0, 2, .5, 0)
	local setPosition = animateControl(button, function(alpha)
		local stretch = math.sin(math.pi * alpha)
		ring.Position = UDim2.new(alpha, (diameter / 2 + 1) * (1 - 2 * alpha), .5, 0)
		ring.Size = UDim2.fromOffset(diameter * (1 + .62 * stretch), diameter)
		dot.Size = UDim2.fromOffset(diameter * (.34 + .66 * stretch), diameter * .34)
		dot.BackgroundColor3 = switchOff:Lerp(switchOn, math.min(1, alpha * 2))
		fill.Size = UDim2.new(alpha, diameter * (1 - alpha) - 4, .8, 0)
		fill.BackgroundColor3 = switchOn
		fill.BackgroundTransparency = 1 - math.min(1, alpha * 2)
	end)
	return button, function(active, text)
		button.Text = text
		setPosition(if active then 1 else 0, switchMotion)
	end
end

function Ui.slider(parent,x,y,w,h)
	local source = UITheme.Template("8. Настройки", "Строка: Чувствительность", "Ползунок: Чувствительность")
	local button, skin, ring = analogControl(source, parent, "Slider", x, y, w, h)
	ring.Size = UDim2.fromOffset(h, h)
	local dot = ring["Индикатор"]
	dot.BackgroundTransparency = 0
	dot["Спектр диода"].Visible = false
	local fill = skin["Заполнение"]
	fill.AnchorPoint = Vector2.new(0, .5)
	fill.Position = UDim2.fromScale(0, .5)
	fill.ClipsDescendants = true
	local strip = fill["Спектр полосы"]
	strip.AnchorPoint = Vector2.zero
	strip.Position = UDim2.fromScale(0, 0)
	local spectrumKeys = strip:FindFirstChildOfClass("UIGradient").Color.Keypoints
	local setPosition = animateControl(button, function(alpha)
		for i = 2, #spectrumKeys do
			local left, right = spectrumKeys[i - 1], spectrumKeys[i]
			if alpha <= right.Time then
				dot.BackgroundColor3 = left.Value:Lerp(right.Value, (alpha - left.Time) / (right.Time - left.Time))
				break
			end
		end
		ring.Position = UDim2.new(alpha, (h / 2) * (1 - 2 * alpha), .5, 0)
		fill.Size = UDim2.fromScale(alpha, .51724)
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

	local box = UITheme.CreateWindow(cover,name,UDim2.fromOffset(w,h),40)
	UITheme.RegisterElement(name, box)
	box.AnchorPoint = Vector2.new(.5,.5)
	box.Position = UDim2.fromScale(.5,.5)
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
