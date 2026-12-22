local ContextActionService = game:GetService("ContextActionService")
local Feedback = require(script.Parent:WaitForChild("MagnetFeedback"))
local Visuals = require(script.Parent:WaitForChild("WorldVisuals"))
local ProximityPromptService = game:GetService("ProximityPromptService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Hud = require(script.Parent:WaitForChild("Hud"))
require(script.Parent:WaitForChild("MachineMotion"))
require(script.Parent:WaitForChild("RefineryUI"))
require(script.Parent:WaitForChild("MarsArrivalUI"))
task.spawn(require,script.Parent:WaitForChild("ProgramTrialUI"))
local TreeUI = require(script.Parent:WaitForChild("TreeUI"))
local UiSession = require(script.Parent:WaitForChild("UiSession"))
local WorldUi = require(script.Parent:WaitForChild("WorldUi"))
local Config = require(ReplicatedStorage.Shared:WaitForChild("Config"))
local Route = require(ReplicatedStorage.Shared:WaitForChild("CampaignData"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer
local MagnetModel=require(script.Parent:WaitForChild("MagnetModel"))
Players.PlayerAdded:Connect(MagnetModel.watch)
for _,member in Players:GetPlayers() do MagnetModel.watch(member) end

local ring = Instance.new("Part")
ring.Name = "MagnetRadius"
ring.Size = Vector3.one
ring.Anchored = true
ring.CanCollide = false
ring.CanQuery = false
ring.CanTouch = false
ring.Transparency = 1
ring.CFrame = CFrame.new(0,-100,0)
ring.Parent = workspace

local points, arcs = {},{}
for i=1,4 do
	points[i] = Instance.new("Attachment")
	points[i].Parent = ring
end
for i=1,4 do
	local arc = Instance.new("Beam")
	arc.Attachment0 = points[i]
	arc.Attachment1 = points[i%4+1]
	arc.Width0,arc.Width1=.14,.14
	arc.Segments = 16
	arc.Color = ColorSequence.new(Color3.fromRGB(105,212,206))
	arc.Transparency = NumberSequence.new(.35)
	arc.LightEmission = .29
	arc.FaceCamera = true
	arc.Enabled = false
	arc.Parent = ring
	arcs[i] = arc
end
local renderedRadius
local function radius(value)
	if renderedRadius == value then return end
	renderedRadius = value
	for i, attachment in points do
		local theta = (i-1)*math.pi/2
		local direction = Vector3.new(math.cos(theta),0,math.sin(theta))
		local tangent = Vector3.new(-direction.Z,0,direction.X)
		attachment.CFrame = CFrame.fromMatrix(direction*value,tangent,Vector3.yAxis)
	end
	for _, beam in arcs do
		beam.CurveSize0, beam.CurveSize1 = value*.552285, value*.552285
	end
end

radius(Config.Magnet.BaseRadius)
local visible = false
RunService.RenderStepped:Connect(function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local show = UiSession.started and root~=nil and UiSession.modal~="marsFlight"
	if visible~=show then
		visible=show
		for _, arc in arcs do arc.Enabled=show end
	end
	if show and root then
		ring.CFrame = CFrame.new(root.Position - Vector3.new(0,2.86,0))
	end
end)

local launchStation
local effects = {}
local function trackEffect(object)
	if object:IsA("ParticleEmitter") or object:IsA("Smoke") or object:IsA("Fire") or object:IsA("Sparkles") then
		effects[object] = object.Enabled
		if not UiSession.effects then object.Enabled = false end
	end
end
task.spawn(function()
	launchStation = workspace:WaitForChild("ScrapWorld"):WaitForChild("Stations"):WaitForChild("LaunchStation")
	launchStation.DescendantAdded:Connect(function(object)
		trackEffect(object)
		if object:IsA("Fire") and object.Parent and object.Parent.Name == "Exhaust" and Visuals.world == "earth" then
			Visuals.exhaust(object.Parent.Position,"earth")
		end
	end)
	launchStation.DescendantRemoving:Connect(function(object) effects[object]=nil end)
	for _, object in launchStation:GetDescendants() do trackEffect(object) end
end)

remotes.CampaignAction.OnClientEvent:Connect(Feedback.station)

local controls
local function syncControls()
	if not controls or not player.Character then return end
	if UiSession.started and not UiSession.modal then controls:Enable() else controls:Disable() end
end
player.CharacterAdded:Connect(syncControls)
task.spawn(function()
	local playerModule = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule",10)
	if playerModule then
		local success, module = pcall(require,playerModule)
		if success then
			controls = module:GetControls()
			syncControls()
		end
	end
end)
local previous = {}
local function applySettings()
	if previous.sensitivity ~= UiSession.sensitivity then
		UserInputService.MouseDeltaSensitivity = UiSession.sensitivity
	end
	if previous.effects ~= UiSession.effects then
		for object, old in effects do
			if object.Parent then
				object.Enabled = old and UiSession.effects
			end
		end
	end
	previous.effects,previous.sensitivity = UiSession.effects,UiSession.sensitivity
	local locked = not UiSession.started or UiSession.modal~=nil
	if previous.locked ~= locked then
		previous.locked = locked
		ProximityPromptService.Enabled = not locked
		if locked then
			ContextActionService:BindActionAtPriority("MagnetModal",function()
				return Enum.ContextActionResult.Sink
			end,false,Enum.ContextActionPriority.High.Value+100,Enum.KeyCode.E,Enum.KeyCode.R)
		else
			ContextActionService:UnbindAction("MagnetModal")
		end
	end
	syncControls()
end

local function impulse()
	if UiSession.started and not UiSession.modal and Hud.canPulse() then
		remotes.ImpulseRequest:FireServer()
	end
end

Hud.onImpulse(impulse)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not UiSession.started or UiSession.modal=="flight" or UiSession.modal=="campaignFlight" or UiSession.modal=="signal" or UiSession.modal=="marsFlight" or UiSession.modal=="programTrial" then return end
	if input.KeyCode==Enum.KeyCode.R then
		impulse()
	elseif input.KeyCode==Enum.KeyCode.T then
		TreeUI.toggle()
	end
end)

remotes:WaitForChild("EconomyTick").OnClientEvent:Connect(Hud.setEconomy)
local ringStyle, ringLevel, ringCharge
remotes.StateUpdate.OnClientEvent:Connect(function(state)
	radius(state.radius or Config.Magnet.BaseRadius)
	local style = state.ringWorld or (if player:GetAttribute("VIP") then "vip" elseif state.archiveMedal then "all" else state.magnetSkin or "standard")
	local level = math.clamp((state.radius or Config.Magnet.BaseRadius)-Config.Magnet.BaseRadius,0,10)
	local charge = math.clamp((state.load or 0)/math.max(1,state.capacity or 1),0,1)
	if ringStyle ~= style or ringLevel ~= level or ringCharge ~= charge then
		ringStyle,ringLevel,ringCharge = style,level,charge
		local rgb=Route.ringColors[style]
		local tint = if rgb then ColorSequence.new(Color3.fromRGB(table.unpack(rgb)),Color3.fromRGB(245,245,255))
			elseif style=="vip" then ColorSequence.new(Color3.fromRGB(255,235,120),Color3.fromRGB(255,132,88))
			elseif style=="all" then ColorSequence.new(Color3.fromRGB(247,195,94),Color3.fromRGB(185,118,241))
			else MagnetModel.field(style)
		for _, beam in arcs do
			beam.Color = tint
			beam.Width0,beam.Width1 = .14+level*.018,.14+level*.018
			beam.LightEmission = .29+level*.045+charge*.22
		end
	end
	local previous = Hud.state
	Hud.setState(state)
	if visible and (state.message=="message.impulse" or state.message=="message.impulseEmpty") then
		Feedback.impulse(ring,renderedRadius*Config.Magnet.ImpulseRadiusMultiplier)
	end
	Feedback.pickup(state)
	Feedback.build(previous,state,launchStation)
end)
UiSession.Changed:Connect(applySettings)
applySettings()
WorldUi.start()
remotes.StateRequest:FireServer()
