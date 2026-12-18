local ContextActionService = game:GetService("ContextActionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Hud = require(script.Parent:WaitForChild("Hud"))
require(script.Parent:WaitForChild("MachineMotion"))
require(script.Parent:WaitForChild("RefineryUI"))
require(script.Parent:WaitForChild("MarsArrivalUI"))
require(script.Parent:WaitForChild("ProgramTrialUI"))
local TreeUI = require(script.Parent:WaitForChild("TreeUI"))
local UiSession = require(script.Parent:WaitForChild("UiSession"))
local WorldUi = require(script.Parent:WaitForChild("WorldUi"))
local Config = require(ReplicatedStorage.Shared:WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer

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
	local show = UiSession.started and root~=nil
	if visible~=show then
		visible=show
		for _, arc in arcs do arc.Enabled=show end
	end
	if show and root then
		ring.CFrame = CFrame.new(root.Position - Vector3.new(0,2.86,0))
	end
end)

local soundGroups = {}
for _, name in {"sound","music"} do
	local group = SoundService:FindFirstChild(if name=="music" then "MagnetMusic" else "MagnetSound")
	if not group then
		group = Instance.new("SoundGroup")
		group.Name = if name=="music" then "MagnetMusic" else "MagnetSound"
		group.Parent = SoundService
	end
	soundGroups[name] = group
end

local playerGui = player:WaitForChild("PlayerGui")
local launchStation = workspace:WaitForChild("ScrapWorld"):WaitForChild("Stations"):WaitForChild("LaunchStation")
local effects = {}
local function trackEffect(object)
	if object:IsA("ParticleEmitter") or object:IsA("Smoke") or object:IsA("Fire") or object:IsA("Sparkles") then
		effects[object] = object.Enabled
		if not UiSession.effects then object.Enabled = false end
	end
end
launchStation.DescendantAdded:Connect(trackEffect)
launchStation.DescendantRemoving:Connect(function(object) effects[object]=nil end)
for _, object in launchStation:GetDescendants() do trackEffect(object) end

local function routeSound(sound)
	if sound:IsA("Sound") and not sound.SoundGroup then
		sound.SoundGroup = if sound:GetAttribute("Music") then soundGroups.music else soundGroups.sound
	end
end
local yard = workspace:WaitForChild("ScrapWorld")
local lights = yard:WaitForChild("Yard Prototype Assets"):WaitForChild("07 - Yard Floodlights")
for _, root in {SoundService, playerGui, yard:WaitForChild("Stations"), yard:WaitForChild("ScrapYard"), lights} do
	for _, sound in root:GetDescendants() do routeSound(sound) end
end
for _, root in {SoundService, playerGui, workspace} do root.DescendantAdded:Connect(routeSound) end

local controls
task.spawn(function()
	local playerModule = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule",10)
	if playerModule then
		local success, module = pcall(require,playerModule)
		if success then
			controls = module:GetControls()
			if not UiSession.started or UiSession.modal then controls:Disable() end
		end
	end
end)
local previous = {}
local function applySettings()
	if previous.sensitivity ~= UiSession.sensitivity then
		UserInputService.MouseDeltaSensitivity = UiSession.sensitivity
	end
	for key, group in soundGroups do
		group.Volume = if UiSession[key] then 1 else 0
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
	if controls then
		if UiSession.started and not UiSession.modal then controls:Enable() else controls:Disable() end
	end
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
local ringStyle
remotes.StateUpdate.OnClientEvent:Connect(function(state)
	radius(state.radius or Config.Magnet.BaseRadius)
	local style = if player:GetAttribute("VIP") then "vip" elseif state.archiveMedal then "collector" else "default"
	if ringStyle ~= style then
		ringStyle = style
		local tint = if style=="vip" then ColorSequence.new(Color3.fromRGB(255,235,120),Color3.fromRGB(255,132,88))
			elseif style=="collector" then ColorSequence.new(Color3.fromRGB(247,195,94),Color3.fromRGB(185,118,241))
			else ColorSequence.new(Color3.fromRGB(105,212,206))
		for _, beam in arcs do beam.Color = tint end
	end
	Hud.setState(state)
end)
UiSession.Changed:Connect(applySettings)
applySettings()
WorldUi.start()
remotes.StateRequest:FireServer()
