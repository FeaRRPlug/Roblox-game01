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
	layer.ScreenInsets = Enum.ScreenInsets.None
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
	Ui.corner(plate, 8)
	return plate
end

function Ui.bar(parent,x,y,w,h)
	local track, fill = UITheme.CreateProgressBar(parent, "Progress", UDim2.fromOffset(w,h))
	track.Position = UDim2.fromOffset(x,y)
	return fill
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
	label.Font = if heading then UITheme.Heading else UITheme.Body
	return label
end

function Ui.press(button, surface)
	if not surface then
		surface = Ui.frame(button,0,0,0,0)
		surface.Name = "KeyFace"
		surface.Size = UDim2.fromScale(1,1)
		surface.BackgroundTransparency = 1
		local function attach(child)
			if child.Parent == button and child ~= surface and child:IsA("GuiObject") then child.Parent = surface end
		end
		for _, child in button:GetChildren() do attach(child) end
		button.ChildAdded:Connect(attach)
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
	return button
end

local function capsule(control)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = control
end

local function knob(track, size)
	local ring = Ui.frame(track,0,0,size,size,colors.Outline)
	ring.AnchorPoint = Vector2.new(.5,.5)
	ring.ZIndex = track.ZIndex + 1
	capsule(ring)
	Ui.outline(ring,colors.Steel)
	local dot = Ui.frame(ring,0,0,size-8,size-8,colors.Mint)
	dot.AnchorPoint = Vector2.new(.5,.5)
	dot.Position = UDim2.fromScale(.5,.5)
	dot.ZIndex = ring.ZIndex + 1
	capsule(dot)
	return ring, dot
end

function Ui.toggle(parent,x,y,w,h)
	local off = Color3.fromRGB(105, 75, 80)
	local track = Instance.new("TextButton")
	track.Name = "Toggle"
	track.Position = UDim2.fromOffset(x,y)
	track.Size = UDim2.fromOffset(w,h)
	track.AutoButtonColor = false
	track.BorderSizePixel = 0
	track.Text = ""
	track.TextTransparency = 1
	capsule(track)
	track.Parent = parent

	local inset = h / 2
	local caption = Ui.label(track,9,0,w-18,h,"",{size=12,heading=true})
	local ring, dot = knob(track,h-6)
	local motion = TweenInfo.new(.15,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
	local current
	local tweens = {}
	local function set(active, text)
		track.Text, caption.Text = text, text
		if current == active then return end
		local animate = current ~= nil and UiSession.effects and not GuiService.ReducedMotionEnabled
		current = active
		caption.TextColor3 = if active then colors.DarkText else colors.Text
		caption.TextXAlignment = if active then align.Left else align.Right
		local position = if active then UDim2.new(1,-inset,.5,0) else UDim2.new(0,inset,.5,0)
		local function update(target, goal)
			if tweens[target] then tweens[target]:Cancel() end
			if animate then
				tweens[target] = TweenService:Create(target,motion,goal)
				tweens[target]:Play()
			else
				for property, value in goal do target[property] = value end
			end
		end
		update(track,{BackgroundColor3 = if active then colors.Mint else colors.Metal})
		update(ring,{Position = position})
		update(dot,{BackgroundColor3 = if active then colors.Mint else off})
	end
	track.Destroying:Once(function()
		for _, tween in tweens do tween:Cancel() end
	end)
	return track, set
end

local red = colors.Close
local amber = Color3.fromRGB(255,185,45)
local lime = Color3.fromRGB(115,225,95)

function Ui.slider(parent,x,y,w,h)
	local track = Ui.frame(parent,x,y,w,h,colors.Track)
	track.Name = "Slider"
	track.Active = true
	capsule(track)
	local fill = Ui.frame(track,0,0,0,h,red)
	capsule(fill)
	local radius = h / 2
	local rail = Ui.frame(track,radius,0,0,h,colors.Track)
	rail.Size = UDim2.new(1,-h,1,0)
	rail.BackgroundTransparency = 1
	local ring, dot = knob(rail,h)
	local function set(value)
		local alpha = math.clamp(value,0,1)
		local color = if alpha <= .25 then red:Lerp(amber,alpha/.25)
			elseif alpha <= .6 then amber:Lerp(lime,(alpha-.25)/.35)
			else lime:Lerp(colors.Mint,(alpha-.6)/.4)
		ring.Position = UDim2.fromScale(alpha,.5)
		fill.Size = UDim2.new(alpha,h*(1-alpha),1,0)
		fill.BackgroundColor3, dot.BackgroundColor3 = color, color
		fill.Visible = alpha > 0
	end
	set(0)
	return track, set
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
	local close = Ui.button(box,0,14,32,28,"×",{size=17,zIndex=10,background=colors.Close,color=colors.DarkText})
	close.Position=UDim2.new(1,-46,0,14)
	close:SetAttribute("ModalClose",true)
	UITheme.RegisterElement(name .. ".close", close)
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

function Ui.languagePicker(parent,x,y,width,onChange)
	local gap = 7
	local side = (width-gap)/2
	local ru = Ui.button(parent,x,y,side,34,"Русский")
	local en = Ui.button(parent,x+side+gap,y,side,34,"English")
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
