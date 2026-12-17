local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local FontPixels = require(script.Parent:WaitForChild("FontPixels"))
local I18n = require(script.Parent:WaitForChild("I18n"))
local UiSession = require(script.Parent:WaitForChild("UiSession"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local Theme=require(script.Parent:WaitForChild("Theme"))
local Ui=table.clone(Theme)
local align = Enum.TextXAlignment

function Ui.screen(name, order)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	return gui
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

function Ui.plate(parent,x,y,w,h,style)
	local plate=Ui.frame(parent,x,y,w,h,Ui.paper)
	Theme.mount(plate,style or "steel",if h<40 then 8 else 12)
	return plate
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
	FontPixels.attach(label, if heading then "heading" else "body")
	return label
end

function Ui.press(button, surface)
	local target=surface or button
	local scale=target:FindFirstChildOfClass("UIScale")
	if not scale then
		scale=Instance.new("UIScale")
		scale.Parent=target
	end
	local tween
	local function move(value,seconds)
		if tween then tween:Cancel() end
		tween=TweenService:Create(scale,TweenInfo.new(seconds,Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out),{Scale=value*(scale:GetAttribute("BaseScale") or 1)})
		tween:Play()
	end
	button.InputBegan:Connect(function(input)
		if button.Active and (input.UserInputType==Enum.UserInputType.MouseButton1
			or input.UserInputType==Enum.UserInputType.Touch or input.KeyCode==Enum.KeyCode.ButtonA) then
			move(.95,.075)
		end
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.MouseButton1
			or input.UserInputType==Enum.UserInputType.Touch or input.KeyCode==Enum.KeyCode.ButtonA then
			move(1,.15)
		end
	end)
	button.MouseLeave:Connect(function() move(1,.12) end)
	button.Activated:Connect(function() move(1,.15) end)
end

function Ui.flash(frame)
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
	local button = Instance.new("TextButton")
	button.Position = UDim2.fromOffset(x,y)
	button.Size = UDim2.fromOffset(w,h)
	button.Text = content or ""
	button.BackgroundColor3 = opts.background or Ui.inset
	button.TextColor3 = opts.color or Ui.ink
	button.TextSize = opts.size or 14
	button.TextXAlignment = if opts.left then align.Left else align.Center
	button.BorderSizePixel = 0
	button.AutoButtonColor = true
	button.ZIndex=opts.zIndex or button.ZIndex
	button.Parent = parent
	if opts.skin=="bare" then
		button.BackgroundTransparency=1
		button.TextScaled=true
		button.TextWrapped=h>=button.TextSize*2.15
		local cap=Instance.new("UITextSizeConstraint")
		cap.MinTextSize=9
		cap.MaxTextSize=math.max(10,button.TextSize)
		cap.Parent=button
		FontPixels.attach(button,if opts.heading then "heading" else "body")
	else
		local preferred=opts.skin or "auto"
		local steel=Theme.mount(button,"steel",7)
		local orange
		if preferred~="steel" then orange=Theme.mount(button,"orange",7) end
		local lettering=Ui.label(button,8,2,math.max(1,w-16),math.max(1,h-4),"",
			{center=not opts.left,heading=opts.heading,size=opts.size})
		lettering.Size=UDim2.new(1,-16,1,-4)
		lettering.TextWrapped=h>=41
		lettering.TextScaled=true
		local limits=lettering:FindFirstChildOfClass("UITextSizeConstraint")
		limits.MinTextSize=10
		limits.MaxTextSize=opts.size or 14
		limits.Parent=lettering
		button.TextTransparency=1
		button.AutoButtonColor=false
		local function sync()
			local visual=button.BackgroundColor3
			local bright=orange~=nil and button.Active and (preferred=="orange"
				or visual.R>.6 and visual.R>visual.B*1.35)
			steel.Visible=not bright
			if orange then orange.Visible=bright end
			lettering.Text=button.Text
			lettering.TextColor3=if bright then Ui.amberInk elseif not button.Active then Ui.muted else Ui.ink
			lettering.ZIndex=button.ZIndex+1
		end
		for _,property in {"Text","BackgroundColor3","Active","ZIndex"} do
			button:GetPropertyChangedSignal(property):Connect(sync)
		end
		sync()
	end
	Ui.press(button)
	return button
end

function Ui.bar(parent,x,y,w,h)
	local track = Ui.frame(parent,x,y,w,h,Color3.fromRGB(43,27,19))
	local fill = Ui.frame(track,0,0,w,h,Ui.amber)
	Ui.corner(track,4)
	Ui.corner(fill,4)
	Theme.gradient(fill,Color3.fromRGB(255,200,71),Color3.fromRGB(204,88,24),90)
	fill.Size = UDim2.fromScale(0,1)
	return fill
end

function Ui.followViewport(callback)
	local connection
	local function follow()
		if connection then
			connection:Disconnect()
		end
		local camera = Workspace.CurrentCamera
		if camera then
			local function update()
				callback(camera.ViewportSize)
			end
			connection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
			update()
		end
	end
	local cameraChanged = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(follow)
	follow()
	return function()
		cameraChanged:Disconnect()
		if connection then
			connection:Disconnect()
		end
	end
end

function Ui.scaleWithViewport(element, width, height)
	local scale=element:FindFirstChildOfClass("UIScale")
	if not scale then
		scale=Instance.new("UIScale")
		scale.Parent=element
	end
	local disconnect=Ui.followViewport(function(view)
		local value=math.max(.1,math.min(1,(view.X-18)/width,(view.Y-(if view.Y<460 then 42 else 65))/height))
		scale:SetAttribute("BaseScale",value)
		scale.Scale=value
	end)
	element.Destroying:Once(disconnect)
end

function Ui.modal(parent, name, w,h,adaptive,customSkin)
	local cover = Instance.new("Frame")
	cover.Name = name
	cover.Size = UDim2.fromScale(1,1)
	cover.BackgroundColor3 = Ui.dark
	cover.BackgroundTransparency = 1
	cover.Active = true
	cover.Parent = parent

	local box = Ui.frame(cover,0,0,w,h,Ui.paper)
	box.AnchorPoint = Vector2.new(.5,.5)
	box.Position = UDim2.fromScale(.5,.5)
	if not customSkin then Theme.mount(box,"steel",17) end
	if type(adaptive)=="function" then
		local stop=Ui.followViewport(function(view) adaptive(box,view) end)
		box.Destroying:Once(stop)
	elseif adaptive then
		local stop=Ui.followViewport(function(view)
			box.Size=UDim2.fromOffset(math.min(w,math.max(280,view.X-18)),math.min(h,math.max(320,view.Y-75)))
		end)
		box.Destroying:Once(stop)
	else
		Ui.scaleWithViewport(box,w,h)
	end
	local close = Ui.button(box,0,14,32,28,"×",{size=17,zIndex=10,skin=if customSkin then "bare" else nil})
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
