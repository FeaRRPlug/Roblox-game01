local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local Ui = require(script.Parent:WaitForChild("Ui"))
local UITheme = require(script.Parent:WaitForChild("UITheme"))
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local I18n = require(script.Parent:WaitForChild("I18n"))
local UiSession = require(script.Parent:WaitForChild("UiSession"))
local FontPixels = require(script.Parent:WaitForChild("FontPixels"))
local WorldUi = {}

local function bindSigns()
	local world = workspace:WaitForChild("ScrapWorld")
	local stations=world:WaitForChild("Stations")
	local launch=stations:WaitForChild("LaunchStation")
	local press=stations:WaitForChild("PressStation")
	local signs = {}
	for _, group in {stations, world:WaitForChild("Yard Activities"), world:WaitForChild("IndustrialYards")} do
		for _, label in group:GetDescendants() do
			local key = label:IsA("TextLabel") and label:FindFirstChild("TranslationKey")
			if key then
				signs[label] = key.Value
				if not key.Value:match("^yard%.") and label.Name~="Destination" then
					FontPixels.attach(label,if label.Name=="Title" then "heading" else "body")
				end
			end
		end
	end

	local function updateRocketSign()
		for label, key in signs do
			if key == "sign.launch" then
				label.Text=I18n.t(key,launch:GetAttribute("RocketTier") or 1)
			elseif key == "sign.launch.detail" then
				local phase = launch:GetAttribute("RocketPhase") or "building"
				if phase == "countdown" then
					label.Text = I18n.t("sign.launch.countdown", launch:GetAttribute("RocketCountdown") or 0)
				elseif phase == "ready" and not launch.LaunchPoint.LaunchPrompt.Enabled then
					label.Text=I18n.t("sign.launch.checking")
				elseif phase ~= "building" then
					label.Text = I18n.t("sign.launch." .. phase)
				else
					label.Text = I18n.t(key, launch:GetAttribute("RocketBlocks") or 0, launch:GetAttribute("RocketTotal") or 100)
				end
			end
		end
	end
	for _, attribute in {"RocketPhase","RocketCountdown","RocketBlocks","RocketTotal","RocketTier"} do
		launch:GetAttributeChangedSignal(attribute):Connect(updateRocketSign)
	end
	launch.LaunchPoint.LaunchPrompt:GetPropertyChangedSignal("Enabled"):Connect(updateRocketSign)
	local function updateSigns()
		for label,key in signs do
			if key ~= "sign.launch.detail" and key ~= "sign.launch" then
				label.Text = I18n.t(if key=="sign.press.detail" and press:GetAttribute("QuickRocketTest") then "sign.press.test" else key)
			end
		end
		updateRocketSign()
	end

	press:GetAttributeChangedSignal("QuickRocketTest"):Connect(updateSigns)
	I18n.Changed:Connect(updateSigns)
	updateSigns()
end

function WorldUi.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local shown = {}
	local function cancelInput(info)
		if not info.input then return end
		info.input = nil
		info.prompt:InputHoldEnd()
	end

	local function updatePrompt(info)
		info.name.Text = I18n.t(info.nameKey)
		local actionKey = if not info.launch then "prompt.deposit"
			elseif info.launch:GetAttribute("RocketPhase")=="launched" then "route.open" else "prompt.launch"
		info.action.Text = I18n.t(actionKey)
		local show = UiSession.started and UiSession.modal == nil
		if not show then cancelInput(info) end
		info.gui.Enabled = show
	end
	local function hide(prompt)
		local current = shown[prompt]
		if not current then return end
		cancelInput(current)
		current.started:Disconnect()
		current.ended:Disconnect()
		current.holdEnded:Disconnect()
		if current.phaseChanged then current.phaseChanged:Disconnect() end
		current.gui:Destroy()
		shown[prompt] = nil
	end
	ProximityPromptService.PromptShown:Connect(function(prompt,inputType)
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom then return end
		local isLaunch = prompt.Name == "LaunchPrompt"
		if not isLaunch and prompt.Name ~= "DepositPrompt" then return end
		hide(prompt)
		local billboard = Instance.new("BillboardGui")
		billboard.Name = prompt.Name
		billboard.Size = UDim2.fromOffset(260,64)
		billboard.Adornee = prompt.Parent
		billboard.StudsOffsetWorldSpace = Vector3.new(0,2.2,0)
		billboard.AlwaysOnTop = true
		billboard.Active = true
		billboard.Parent = playerGui

		local button = UITheme.CreateMetalButton(billboard,"StationAction",UDim2.fromScale(1,1),"")
		button.Selectable = false
		local touch = inputType == Enum.ProximityPromptInputType.Touch
		local key = if touch then ">" elseif inputType==Enum.ProximityPromptInputType.Gamepad
			then prompt.GamepadKeyCode.Name:gsub("Button","") else prompt.KeyboardKeyCode.Name
		local badge = Ui.frame(button,7,8,36,37,UITheme.Colors.Yellow)
		Ui.corner(badge,6)
		Ui.label(badge,3,2,30,31,key,{center=true,heading=true,color=Ui.amberInk,size=18})
		local name = Ui.label(button,54,5,195,20,"",{size=14,color=Ui.muted})
		local action = Ui.label(button,54,26,195,25,"",{size=17})
		local fill = Ui.bar(button,54,54,195,4)
		local info = {
			gui=billboard, prompt=prompt, name=name, action=action,
			launch=if isLaunch then prompt:FindFirstAncestor("LaunchStation") else nil,
			nameKey=if isLaunch then "prompt.pad" else "prompt.press",
		}
		if info.launch then
			info.phaseChanged = info.launch:GetAttributeChangedSignal("RocketPhase"):Connect(function() updatePrompt(info) end)
		end
		button.InputBegan:Connect(function(input)
			if not info.input and billboard.Enabled and (input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1) then
				info.input = input
				prompt:InputHoldBegin()
			end
		end)
		info.ended = UserInputService.InputEnded:Connect(function(input)
			if info.input==input then cancelInput(info) end
		end)
		local tween
		info.started = prompt.PromptButtonHoldBegan:Connect(function()
			if tween then tween:Cancel() end
			if GuiService.ReducedMotionEnabled or not UiSession.effects then return end
			fill.Size = UDim2.fromScale(0,1)
			tween = TweenService:Create(fill,TweenInfo.new(prompt.HoldDuration,Enum.EasingStyle.Linear),{Size=UDim2.fromScale(1,1)})
			tween:Play()
		end)
		-- The prompt owns the hold events. Destroying it or hiding it also destroys the UI.
		info.holdEnded = prompt.PromptButtonHoldEnded:Connect(function()
			if tween then tween:Cancel() end
			if fill.Parent then fill.Size = UDim2.fromScale(0,1) end
		end)
		billboard.Destroying:Once(function() if tween then tween:Cancel() end end)
		shown[prompt] = info
		updatePrompt(info)
	end)
	ProximityPromptService.PromptHidden:Connect(hide)
	I18n.Changed:Connect(function()
		for _, info in shown do updatePrompt(info) end
	end)
	UiSession.Changed:Connect(function()
		for _, info in shown do updatePrompt(info) end
	end)
	task.spawn(bindSigns)
end

return WorldUi
