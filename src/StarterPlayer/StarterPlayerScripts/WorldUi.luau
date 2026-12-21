local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local Ui = require(script.Parent:WaitForChild("Ui"))
local UITheme = require(script.Parent:WaitForChild("UITheme"))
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

local stationText = {
	DepositPrompt = {"prompt.press", "prompt.deposit"},
	LaunchPrompt = {"prompt.pad", "prompt.launch"},
	TrialPrompt = {"trial.station", "trial.open"},
	["Contract Desk Prompt"] = {"yard.contracts", "yard.open"},
	["Drone Terminal Prompt"] = {"tutorial.drones", "yard.open"},
	["Collection Terminal Prompt"] = {"yard.collection", "yard.open"},
	["Sorting Terminal Prompt"] = {"refinery.title", "refinery.open"},
	["Mars Press Prompt"] = {"press.title", "prompt.deposit"},
	["Ignition Prompt"] = {"prompt.pad", "yard.open"},
}
stationText["Mars Collection Prompt"] = stationText["Collection Terminal Prompt"]
stationText["Mars Drones Prompt"] = stationText["Drone Terminal Prompt"]
stationText["Outpost Drones Prompt"] = stationText["Drone Terminal Prompt"]
stationText["Mars Sorting Prompt"] = stationText["Sorting Terminal Prompt"]
stationText["Outer Sorting Prompt"] = stationText["Sorting Terminal Prompt"]
stationText["Outer Press Prompt"] = stationText["Mars Press Prompt"]

function WorldUi.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local shown = {}
	local function cancelInput(info)
		if not info.input then return end
		info.input = nil
		info.prompt:InputHoldEnd()
	end

	local function updatePrompt(info)
		local prompt = info.prompt
		local keys = stationText[prompt.Name]
		info.name.Text = if keys then I18n.t(keys[1]) else prompt.ObjectText
		info.action.Text = if keys then I18n.t(keys[2]) elseif prompt.ActionText ~= "" then prompt.ActionText else I18n.t("yard.open")
		local hasName = info.name.Text ~= ""
		info.name.Visible = hasName
		info.action.Position = UDim2.fromOffset(48, if hasName then 23 else 0)
		info.action.Size = UDim2.new(1,-55,1,if hasName then -25 else 0)
		local show = UiSession.started and UiSession.modal == nil
		if not show then cancelInput(info) end
		info.gui.Enabled = show
	end
	local function hide(prompt)
		local current = shown[prompt]
		if not current then return end
		cancelInput(current)
		current.ended:Disconnect()
		current.gui:Destroy()
		shown[prompt] = nil
	end
	ProximityPromptService.PromptShown:Connect(function(prompt,inputType)
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom then return end
		hide(prompt)
		local billboard = Instance.new("BillboardGui")
		billboard.Name = prompt.Name
		billboard.Size = UDim2.fromOffset(218,58)
		billboard.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		billboard.Adornee = prompt.Parent
		billboard.StudsOffsetWorldSpace = Vector3.new(0,2.2,0)
		billboard.AlwaysOnTop = true
		billboard.Active = true
		billboard.Parent = playerGui

		local button = UITheme.CreateMetalButton(billboard,"StationAction",UDim2.fromScale(1,1),"")
		UITheme.RegisterElement("station." .. prompt:GetFullName(), button)
		button.Selectable = false
		local touch = inputType == Enum.ProximityPromptInputType.Touch
		local key = if touch then ">" elseif inputType==Enum.ProximityPromptInputType.Gamepad
			then prompt.GamepadKeyCode.Name:gsub("Button","") else prompt.KeyboardKeyCode.Name
		local foreground = button.Surface.Foreground
		local badge = Ui.frame(foreground,7,0,36,36,UITheme.Colors.Yellow)
		badge.AnchorPoint = Vector2.new(0,.5)
		badge.Position = UDim2.new(0,7,.5,0)
		Ui.corner(badge,6)
		local letter = Ui.label(badge,2,0,32,36,key,{center=true,heading=true,color=Ui.amberInk,size=21})
		letter.ZIndex = badge.ZIndex + 1
		local name = Ui.label(foreground,48,3,163,20,"",{size=14,color=Ui.muted,center=true})
		local action = Ui.label(foreground,48,23,163,30,"",{size=17,heading=true,center=true})
		local info = {
			gui=billboard, prompt=prompt, name=name, action=action,
		}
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
