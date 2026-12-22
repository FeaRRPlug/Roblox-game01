local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("VisualConfig"))
local Visuals = require(script.Parent:WaitForChild("WorldVisuals"))
local ScrapData = require(Shared:WaitForChild("ScrapData"))
local ScrapModel = require(Shared:WaitForChild("ScrapModel"))
local RocketProgress = require(Shared:WaitForChild("RocketProgress"))
local Session = require(script.Parent:WaitForChild("UiSession"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local UITheme = require(script.Parent:WaitForChild("UITheme"))
local player = Players.LocalPlayer
local Feedback = {}

local function enabled()
	return Session.started and Session.effects and not GuiService.ReducedMotionEnabled
end

local function burst(position, color, count)
	if not Config.Particles then return end
	local origin = Instance.new("Attachment")
	origin.Parent = workspace.Terrain
	origin.WorldPosition = position
	local sparks = Instance.new("ParticleEmitter")
	sparks.Enabled = false
	sparks.Texture = Config.Spark
	sparks.Color = ColorSequence.new(color)
	sparks.Lifetime = NumberRange.new(.2,.45)
	sparks.Speed = NumberRange.new(4,8)
	sparks.Acceleration = Vector3.new(0,-16,0)
	sparks.SpreadAngle = Vector2.new(65,65)
	sparks.Size = NumberSequence.new(.24,0)
	sparks.LightEmission = .75
	sparks.Parent = origin
	sparks:Emit(if Visuals.quality == 1 then math.min(count,4) else count)
	if count >= 16 and Visuals.quality >= 2 then
		local flash = Instance.new("PointLight")
		flash.Color = color
		flash.Range = 9
		flash.Brightness = 1.65
		flash.Parent = origin
		TweenService:Create(flash,TweenInfo.new(.32),{Brightness=0}):Play()
	end
	Debris:AddItem(origin,.6)
end

local ping = Instance.new("Sound")
ping.SoundId = "rbxasset://sounds/volume_slider.ogg"
ping.Volume = .14

local lastPull = -math.huge
local lastTrail = -math.huge
function Feedback.pickup(state)
	local data = ScrapData.Types[state.scrapPickup]
	if not data or not enabled() or Session.modal then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local start = state.pickupOrigin
	if not root or not start or (start-root.Position).Magnitude > 48 then return end
	if os.clock()-lastPull < .12 and not data.glow then return end
	lastPull = os.clock()
	-- The server already credited the lot. This short arc is client-only.
	local model = ScrapModel.create(state.scrapPickup,state.biome)
	model:ScaleTo(model:GetScale()*.55)
	model:PivotTo(CFrame.new(start))
	if Visuals.quality >= 2 and os.clock()-lastTrail >= .08 then
		lastTrail = os.clock()
		local core = model.PrimaryPart
		local a,b = Instance.new("Attachment"),Instance.new("Attachment")
		a.Position,b.Position = Vector3.yAxis*.14,-Vector3.yAxis*.14
		a.Parent,b.Parent = core,core
		local trail = Instance.new("Trail")
		trail.Attachment0,trail.Attachment1 = a,b
		trail.Color = ColorSequence.new(if data.glow then data.color else UITheme.Colors.Mint)
		trail.Lifetime = .14
		trail.FaceCamera = true
		trail.LightEmission = .8
		trail.Transparency = NumberSequence.new(.2,1)
		trail.WidthScale = NumberSequence.new(1,0)
		trail.Parent = core
	end
	model.Parent = workspace
	local elapsed = 0
	local connection
	connection = RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		local t = math.min(1, elapsed/.28)
		if t >= 1 or not root.Parent or not enabled() or Session.modal then
			connection:Disconnect()
			model:Destroy()
			if t >= 1 and root.Parent and enabled() and not Session.modal then
				burst(root.Position, data.color, if data.glow then 16 else 5)
				ping.PlaybackSpeed = if data.glow then 1.65 else 1.25
				SoundService:PlayLocalSound(ping)
			end
			return
		end
		local pos = start:Lerp(root.Position, t*t) + Vector3.yAxis * (6*t*(1-t))
		model:PivotTo(CFrame.new(pos)*CFrame.Angles(t*4,t*6,0))
	end)
end

function Feedback.impulse(ring, radius)
	if not enabled() or Session.modal or Visuals.quality < 2 then return end
	local wave = ring:Clone()
	wave.Name = "Impulse wave"
	local sweep = TweenInfo.new(.42,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
	for _, item in wave:GetChildren() do
		if item:IsA("Attachment") then
			local direction = item.Position.Unit
			item.Position = direction
			TweenService:Create(item,sweep,{Position=direction*radius}):Play()
		elseif item:IsA("Beam") then
			item.CurveSize0,item.CurveSize1 = .552285,.552285
			item.Width0,item.Width1 = .42,.42
			item.LightEmission = 1
			local bend = radius*.552285
			TweenService:Create(item,sweep,{CurveSize0=bend,CurveSize1=bend,Width0=0,Width1=0}):Play()
		end
	end
	wave.Parent = workspace
	Debris:AddItem(wave,.46)
end

function Feedback.station(action, kind, position, amount)
	if action ~= "stationFeedback" or not enabled() then return end
	local press = kind == "press"
	local tint = if press then Ui.amber else UITheme.Colors.Mint
	burst(position+Vector3.yAxis, tint, 18)
	if not amount or amount <= 0 then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local popup = Instance.new("BillboardGui")
	popup.Name = "DepositReward"
	popup.Adornee = root
	popup.AlwaysOnTop = true
	popup.Size = UDim2.fromOffset(126,38)
	popup.StudsOffsetWorldSpace = Vector3.new(0,3,0)
	popup.Parent = player.PlayerGui
	local plate = Ui.plate(popup,2,2,122,34)
	UITheme.CreateIcon(plate,if press then "coin" else "workshop",24,UDim2.fromOffset(19,17),tint)
	Ui.label(plate,34,0,82,34,"+"..amount,{heading=true,center=true,color=tint,size=21})
	TweenService:Create(popup,TweenInfo.new(1.05),{StudsOffsetWorldSpace=Vector3.new(0,5,0)}):Play()
	Debris:AddItem(popup,1.1)
end

function Feedback.build(previous, state, station)
	if not previous or not previous.rebirthReady or not enabled() or previous.biome~=state.biome then return end
	local rocket, before, after
	if state.biome=="earth" then
		if previous.rocketTier~=state.rocketTier or state.rocketStagesCompleted<=previous.rocketStagesCompleted then return end
		rocket = station and station:FindFirstChild("Rocket")
		before,after = previous.rocketStagesCompleted,state.rocketStagesCompleted
	else
		local old,job = previous.campaign,state.campaign
		if not old or not old.price or not job or not job.price or old.round~=job.round or job.built<=old.built then return end
		rocket = job.rocketModel
		before,after = old.built/old.price,job.built/job.price
	end
	if not rocket then return end
	local flashes = 0
	for index,definition in RocketProgress.Sections do
		local threshold = if state.biome=="earth" then index else RocketProgress.ExpeditionThresholds[definition.name]
		if not threshold or threshold<=before or threshold>after then continue end
		local section = rocket:FindFirstChild(definition.name)
		if not section then continue end
		local part = section:FindFirstChildWhichIsA("BasePart",true)
		if not part then continue end
		local glow = Instance.new("Highlight")
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.Adornee = if section:IsA("Model") then section else part
		glow.FillColor = Ui.amber
		glow.OutlineColor = UITheme.Colors.Mint
		glow.FillTransparency = .35
		glow.Parent = section
		TweenService:Create(glow,TweenInfo.new(1.2),{FillTransparency=1,OutlineTransparency=1}):Play()
		Debris:AddItem(glow,1.3)
		burst(part.Position,Ui.amber,26)
		flashes += 1
		if flashes>=3 then break end
	end
end

return Feedback
