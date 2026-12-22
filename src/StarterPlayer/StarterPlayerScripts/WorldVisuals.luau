local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("VisualConfig"))
local Session = require(script.Parent:WaitForChild("UiSession"))
local settings = UserSettings():GetService("UserGameSettings")
local changed = Instance.new("BindableEvent")
local Visuals = {world = "earth", quality = 1, particles = false, Changed = changed.Event}

local function rgb(c)
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Reuse the authored Junkyard air, Yard grade and Worklight spill.
local function effect(class, name)
	local existing = Lighting:FindFirstChildOfClass(class)
	if existing then return existing end
	local item = Instance.new(class)
	item.Name = name
	item.Parent = Lighting
	return item
end

local air = effect("Atmosphere", "Junkyard air")
local grade = effect("ColorCorrectionEffect", "Yard grade")
local bloom = effect("BloomEffect", "Worklight spill")
local rays = effect("SunRaysEffect", "Low sun")
local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
if Config.Clouds and not clouds then
	clouds = Instance.new("Clouds")
	clouds.Enabled = false
	clouds.Parent = workspace.Terrain
end
local lamps = {}
local phase = -1

local function setSky(sky)
	if not sky:IsA("Sky") then return end
	sky.SunAngularSize = Config.SunSize[Visuals.world]
	sky.MoonAngularSize = if Visuals.world == "earth" then 9 else 0
	sky.StarCount = if Visuals.world == "ceres" then 5000 else 2200
end
Lighting.ChildAdded:Connect(setSky)

local function setLamp(light, original)
	light.Brightness = original.brightness * (.68 + .52 * phase)
	light.Shadows = Visuals.quality == 3 and original.shadows
end

local function apply(t)
	phase = t
	local s = Config.Worlds[Visuals.world]
	local fill = rgb(s.ambient):Lerp(rgb(s.blue), t)
	local scale = Config.ShadowBrightness
	Lighting.OutdoorAmbient = Color3.new(fill.R*scale, fill.G*scale, fill.B*scale)
	Lighting.Ambient = Lighting.OutdoorAmbient:Lerp(Color3.new(), .36)
	Lighting.ClockTime = s.clock + (s.late - s.clock)*t
	Lighting.GeographicLatitude = s.latitude
	Lighting.Brightness = s.brightness + (s.evening - s.brightness)*t
	Lighting.ColorShift_Top = rgb(s.sun):Lerp(Color3.fromRGB(20, 13, 30), t)
	Lighting.ColorShift_Bottom = rgb(s.bounce):Lerp(Color3.fromRGB(7, 9, 20), t)
	Lighting.ExposureCompensation = s.exposure + Config.Exposure + .19*t
	Lighting.EnvironmentDiffuseScale = .44 - .18*t
	Lighting.EnvironmentSpecularScale = .82 - .2*t
	Lighting.ShadowSoftness = if Visuals.world == "ceres" then .15 else .31 + .12*t

	air.Color = rgb(s.air):Lerp(rgb(s.dusk), t)
	air.Decay = rgb(s.decay):Lerp(rgb(s.horizon), t)
	air.Density = s.density
	air.Offset = .21
	air.Haze = s.haze + .13*t
	air.Glare = s.glare*(1-.85*t)
	grade.Enabled = true
	grade.TintColor = rgb(s.tint):Lerp(rgb(s.nightTint), t)
	grade.Brightness = .01 + .012*t
	grade.Contrast = s.contrast - .025*t
	grade.Saturation = math.clamp((1+s.saturation)*Config.Saturation-1, -1, 1)
	bloom.Enabled = Visuals.quality >= 2 and Config.Bloom
	bloom.Size = Config.BloomSize
	bloom.Threshold = Config.BloomThreshold - .24*t
	bloom.Intensity = Config.BloomIntensity * (1 + .85*t)
	rays.Enabled = Visuals.quality == 3 and Config.SunRays and s.rays > 0
	rays.Spread = .73
	rays.Intensity = s.rays*(1-.93*t)
	if clouds then
		local cover = Config.CloudCover[Visuals.world]
		clouds.Enabled = Config.Clouds and Visuals.quality == 3 and cover ~= nil
		if clouds.Enabled then
			clouds.Cover = cover
			clouds.Density = .36
			clouds.Color = grade.TintColor:Lerp(air.Decay,.16+.15*t)
		end
	end
	for light, saved in lamps do setLamp(light, saved) end
end

local function refresh()
	local quality = if Session.effects then Config.quality(settings.SavedQualityLevel.Value, Input.TouchEnabled) else 1
	local particles = Config.Particles and quality >= 2 and not GuiService.ReducedMotionEnabled
	if phase >= 0 and quality == Visuals.quality and particles == Visuals.particles then return end
	Visuals.quality = quality
	Visuals.particles = particles
	apply(Config.phase(workspace:GetServerTimeNow()))
	changed:Fire()
end

function Visuals.setWorld(id)
	if Visuals.world == id or not Config.Worlds[id] then return end
	Visuals.world = id
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if sky then setSky(sky) end
	apply(Config.phase(workspace:GetServerTimeNow()))
	changed:Fire()
end

function Visuals.exhaust(position, world)
	if not Visuals.particles then return end
	local origin = Instance.new("Attachment")
	origin.Parent = workspace.Terrain
	origin.WorldPosition = position
	local dust = Instance.new("ParticleEmitter")
	dust.Enabled = false
	dust.Texture = Config.Smoke
	dust.Color = ColorSequence.new(rgb(Config.Worlds[world].dust))
	dust.Transparency = NumberSequence.new(.59,1)
	dust.Speed = NumberRange.new(10,19)
	dust.Drag = 1.6
	dust.Size = NumberSequence.new(2.5,9)
	dust.Lifetime = NumberRange.new(.85,1.55)
	dust.RotSpeed = NumberRange.new(-65,65)
	dust.Parent = origin
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255,154,70)
	light.Range = 26
	light.Brightness = 3.2
	light.Parent = origin
	TweenService:Create(light,TweenInfo.new(.85),{Brightness=0}):Play()
	-- Emit outwards along the deck instead of filling the centre of the shot.
	dust.EmissionDirection = Enum.NormalId.Front
	dust.SpreadAngle = Vector2.new(7,22)
	for i=1,8 do
		origin.CFrame = CFrame.new(origin.Position)*CFrame.Angles(0,i*math.pi/4,0)
		dust:Emit(if Visuals.quality == 3 then 3 else 1)
	end
	Debris:AddItem(origin,1.7)
end

local fixtures = {
	["Floodlight diffuser"]=true, Floodlight=true, ["Press worklight"]=true, ["Lamp lens"]=true,
	["Gantry service light"]=true, ["Shielded launch service lamp"]=true, ["Warm interior strip"]=true,
	["Exterior dock lamp"]=true, ["Workshop strip"]=true, ["Entry light"]=true,
}
function Visuals.trackLamp(light)
	if lamps[light] or not light.Parent or not fixtures[light.Parent.Name] then return end
	lamps[light] = {brightness=light.Brightness, shadows=light.Shadows}
	setLamp(light, lamps[light])
end

workspace.DescendantRemoving:Connect(function(item)
	local saved = lamps[item]
	if not saved then return end
	lamps[item] = nil
	item.Brightness = saved.brightness
	item.Shadows = saved.shadows
end)

local initialSky = Lighting:FindFirstChildOfClass("Sky")
if initialSky then setSky(initialSky) end
refresh()
Session.Changed:Connect(refresh)
settings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(refresh)
GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(refresh)
task.spawn(function()
	while task.wait(if phase == 0 or phase == 1 then 1 else .25) do
		local t = Config.phase(workspace:GetServerTimeNow())
		if t ~= phase then apply(t) end
	end
end)

return Visuals
