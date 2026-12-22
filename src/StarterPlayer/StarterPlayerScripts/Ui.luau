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
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextXAlignment = if opts.center then align.Center elseif opts.right then align.Right else align.Left
	label.FontFace = if heading then UITheme.Heading else UITheme.Body
	label.Parent = parent
	label.TextWrapped=h>=label.TextSize*2.15
	label.TextScaled=true
	local cap=Instance.new("UITextSizeConstraint")
	cap.MaxTextSize=label.TextSize
	cap.MinTextSize=math.min(10,cap.MaxTextSize)
	cap.Parent=label
	label.ClipsDescendants=true
	label:GetPropertyChangedSignal("TextSize"):Connect(function() cap.MaxTextSize=math.max(cap.MinTextSize,label.TextSize) end)
	return label
end

function Ui.press(button, surface)
	if not surface then
		surface = Ui.frame(button,0,0,0,0)
		surface.Name = "PressContent"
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
	local button = if opts.skin == "orange" then UITheme.CreateHazardButton(parent, "Button", size, content or "", opts.source, opts.striped)
		else UITheme.CreateMetalButton(parent, "Button", size, content or "", opts.background, opts.source)
	button.Position = UDim2.fromOffset(x,y)
	button.TextSize = opts.size or (if h >= 40 then 17 else 15)
	button.TextColor3 = opts.color or button.TextColor3
	button.TextScaled = true
	button.TextWrapped = h >= 32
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
	thumb.ZIndex = rail.ZIndex + 5
	thumb.AnchorPoint = Vector2.new(.5, .5)
	local rim = thumb:FindFirstChild("Кольцо") or thumb["Внешнее кольцо"]
	rim.BackgroundColor3 = colors.PanelTop
	rim.Size = UDim2.fromScale(1, 1)
	skin.Parent = button
	button.Parent = parent
	return button, skin, thumb
end

function Ui.animateControl(control, draw)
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
	local setPosition = Ui.animateControl(button, function(alpha)
		ring.Position = UDim2.new(alpha, (diameter / 2 + 1) * (1 - 2 * alpha), .5, 0)
		ring.Size = UDim2.fromOffset(diameter, diameter)
		dot.Size = UDim2.fromOffset(diameter * .34, diameter * .34)
		dot.BackgroundColor3 = switchOff:Lerp(switchOn, alpha)
		fill.Size = UDim2.new(1, -4, .78, 0)
		fill.BackgroundColor3 = switchOn
		fill.BackgroundTransparency = 1 - alpha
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
	for _, child in skin:GetChildren() do
		if child:IsA("GuiObject") and child.Name:sub(1, #"Зона") == "Зона" then child.Visible = false end
	end
	local gradient = strip:FindFirstChildOfClass("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(244, 77, 81)),
		ColorSequenceKeypoint.new(.5, Color3.fromRGB(255, 207, 59)),
		ColorSequenceKeypoint.new(1, colors.Mint),
	})
	local spectrumKeys = gradient.Color.Keypoints
	local setPosition = Ui.animateControl(button, function(alpha)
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

function Ui.compactHud(view, touch)
	return view.X >= 460 and (view.Y < 440 or (touch and view.Y < 556))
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
	group.Size=UDim2.fromOffset(340,height)
	group.AnchorPoint=Vector2.new(.5,.5)
	group.Position=UDim2.fromScale(.5,.5)
	group.BackgroundTransparency=1
	group.Parent=screen
	Ui.scaleWithViewport(group,340,height)
	local card=UITheme.CreateWindow(group,"Loading",UDim2.new(1,-8,1,-8))
	card.Position=UDim2.fromOffset(4,4)
	local logo=Ui.plate(card,16,16,300,66,UITheme.Template("5. Главное меню", "Логотип игры"))
	UITheme.CreateIcon(logo,"magnet",34,UDim2.fromOffset(31,33),colors.Yellow)
	local title=Ui.label(logo,54,0,232,66,"",{heading=true,size=25,color=colors.Yellow})
	local status=Ui.label(card,24,height-64,284,24,"",{color=colors.Muted,center=true})
	local fill=Ui.bar(card,26,height-33,280,8)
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

function Ui.modal(parent, name, w,h,adaptive,minHeight)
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
			local fit = math.min(1,width/math.min(w,280),height/math.min(h,minHeight or 280))
			box.Size = UDim2.fromOffset(math.min(w,width/fit),math.min(h,height/fit))
			scale.Scale = fit
		end)
	else
		Ui.scaleWithViewport(box,w,h)
	end
	local close = Ui.button(box,0,9,30,30,"X",{size=17,zIndex=10,skin="orange",id=name .. ".close"})
	close.Position=UDim2.new(1,-40,0,9)
	close:SetAttribute("ModalClose",true)
	close.Activated:Connect(function()
		UiSession.show(nil)
	end)
	local function visibility()
		cover.Visible = (UiSession.started or name == "settings") and UiSession.modal == name
	end
	UiSession.Changed:Connect(visibility)
	visibility()
	return box
end

function Ui.modalTitle(box, icon, right)
	UITheme.CreateIcon(box,icon,23,UDim2.fromOffset(27,24),Ui.amber)
	local title=Ui.label(box,45,5,0,37,"",{heading=true,size=24})
	title.Size=UDim2.new(1,-45-(right or 48),0,37)
	return title
end

function Ui.tabSelected(button, selected)
	button:SetAttribute("SelectedTab",selected)
end

function Ui.crew(parent, x,y,width,height,source)
	local cards={}
	local row=Ui.frame(parent,x,y,width,height)
	row.BackgroundTransparency=1
	local grid=Instance.new("UIGridLayout")
	grid.CellSize=UDim2.new(.25,-6,1,0)
	grid.CellPadding=UDim2.fromOffset(8,0)
	grid.SortOrder=Enum.SortOrder.LayoutOrder
	grid.Parent=row
	local cardWidth=width/4-6
	for i=1,4 do
		local plate=Ui.plate(row,0,0,0,0,source)
		plate.LayoutOrder=i
		local icon=Ui.label(plate,5,4,cardWidth-10,height-32,"",{heading=true,size=26,center=true})
		local name=Ui.label(plate,4,height-27,cardWidth-8,23,"",{heading=true,size=13,center=true})
		local portrait=Instance.new("ImageLabel")
		portrait.Name="CrewPortrait"
		portrait.BackgroundTransparency=1
		portrait.AnchorPoint=Vector2.new(.5,.5)
		portrait.Position=UDim2.new(.5,0,.5,-10)
		local diameter=math.min(54,height-34)
		portrait.Size=UDim2.fromOffset(diameter,diameter)
		Ui.corner(portrait,diameter/2)
		portrait.Parent=plate
		cards[i]={plate=plate,icon=icon,name=name,portrait=portrait}
	end
	return function(players)
		for i,card in cards do
			local member=players[i]
			card.icon.Text=if member then "" else "+"
			local thumbnail=if member then ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(member.UserId) else ""
			if card.portrait.Image~=thumbnail then card.portrait.Image=thumbnail end
			card.portrait.Visible=member~=nil
			card.icon.TextColor3=if member then colors.Yellow else colors.Muted
			card.name.Text=if member then member.DisplayName else I18n.t("island.empty")
			card.plate.InnerRim.UIStroke.Color=if member then colors.Mint else colors.Steel
		end
	end
end

function Ui.languagePicker(parent,x,y,width,id,onChange,icon)
	local picker = Ui.button(parent,x,y,width,38,"",{id=id,zIndex=7})
	if icon then UITheme.ButtonIcon(picker, "language") end
	local arrow = UITheme.CreateIcon(picker,"play",10,UDim2.new(1,-14,.5,0),Ui.ink)
	arrow.Rotation = 90
	if not icon then picker.Surface.Foreground.Caption.Size = UDim2.new(1,-44,1,-2) end
	local menu = Ui.plate(parent,x,y-79,width,77)
	menu.Name = "LanguageOptions"
	menu.ZIndex = 8
	menu.Visible = false
	local function update()
		local language = if I18n.code() == "ru" then "Русский" else "English"
		picker.Text = language
	end
	picker.Activated:Connect(function() menu.Visible = not menu.Visible end)
	for i, code in {"ru", "en"} do
		local option = Ui.button(menu,3,(i-1)*35+3,width-6,34,if code == "ru" then "Русский" else "English",
			{id=id .. "." .. code,zIndex=9})
		option.Activated:Connect(function()
			menu.Visible = false
			I18n.set(code)
			if onChange then onChange() end
		end)
	end
	local languageChanged = I18n.Changed:Connect(update)
	local sessionChanged = UiSession.Changed:Connect(function() menu.Visible = false end)
	picker.Destroying:Once(function()
		languageChanged:Disconnect()
		sessionChanged:Disconnect()
	end)
	update()
end

return Ui
