-- Cosmetic changes stay local, including streamed scenery and quality changes.
local MaterialService = game:GetService("MaterialService")
local Visuals = require(script.Parent:WaitForChild("WorldVisuals"))
local source = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("VisualConfig")
local Config = require(source)
local Session = require(script.Parent:WaitForChild("UiSession"))
local variants = {}
local rules = {
	SalvageSteel = {"Crushed panel", "Compressed metal bale", "Discarded sheet or guard", "Twisted body panel",
		"Torn hull panel", "Solar panel frame", "Bonnet", "Pressed shell", "Chassis"},
	OxideSheet = {"Exposed folded sheet", "Layer of folded car steel", "Crushed panel",
		"Corrugated steel rib", "Open pipe wall", "Fence panel", "Scorched bell", "Jagged fairing lip"},
	CastSlab = {"Concrete panel", "Concrete shoulder", "Footpath bed", "Utility base", "Light footing"},
	ServiceRoad = {"Asphalt lane", "Oil-stained asphalt", "Dusty interior asphalt", "Jointed asphalt deck", "Access lane"},
	CrawlerTread = {"Tyre", "Tread lug", "Track carcass", "Windshield seal"},
}
if Config.Materials then
	local templates = source:WaitForChild("Surfaces")
	for name, names in rules do
		local variant = templates:WaitForChild(name):Clone()
		variant.Parent = MaterialService
		for _, label in names do
			variants[label] = variants[label] or {}
			variants[label][variant.BaseMaterial] = name
		end
	end
end

local function scenery(parent, name, size, cf, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.CFrame = cf
	part.Material = material
	part.Color = color
	part.Parent = parent
	return part
end

local function steam(parent, color, distant)
	local fx = Instance.new("ParticleEmitter")
	fx.Name = "Local steam"
	fx.Texture = Config.Smoke
	fx.Color = ColorSequence.new(color)
	fx.Lifetime = if distant then NumberRange.new(6,9) else NumberRange.new(2.4,4.1)
	fx.Speed = if distant then NumberRange.new(4,6) else NumberRange.new(1.7,3.8)
	fx.Acceleration = if distant then Vector3.new(2,.7,.25) else Vector3.new(.45,1.3,0)
	fx.Size = if distant then NumberSequence.new(8,28) else NumberSequence.new(.35,4.3)
	fx.Transparency = NumberSequence.new(if distant then .73 else .5,1)
	fx.RotSpeed = NumberRange.new(-16,16)
	fx.SpreadAngle = Vector2.new(13,24)
	fx.Rate = if distant then 2 else 4
	fx.Enabled = Visuals.particles
	fx.Parent = parent
	return fx
end

local skyline
local stacks = {}
local yardCenter
local function buildSkyline(center)
	local group = Instance.new("Folder")
	group.Name = "Distant Foundries"
	local steel = Color3.fromRGB(65,72,81)
	local amber = Color3.fromRGB(255,157,72)
	for _, site in {{-175,-207,-32,1}, {196,144,38,.78}, {-234,84,108,.62}} do
		local base = CFrame.new(center + Vector3.new(site[1],0,site[2])) * CFrame.Angles(0,math.rad(site[3]),0)
		local function block(name, x,y,z, w,h,d, color, material)
			local scale = site[4]
			return scenery(group,name,Vector3.new(w,h,d)*scale,base*CFrame.new(x*scale,y*scale,z*scale),
				color or steel,material or Enum.Material.Metal)
		end
		local smelter = block("Smelter",0,10,0,66,34,32)
		block("Upper gallery",-6,32,1,39,12,23)
		block("Furnace windows",-6,32,12.6,34,1,1,amber,Enum.Material.Neon)
		for _, x in {-22,3,22} do
			local h = if x == 3 then 101 elseif x < 0 then 82 else 66
			local function pipe(y, height, width, color, material)
				local part = block("Stack",x,y,-4,height,width,width,color,material)
				part.Shape = Enum.PartType.Cylinder
				part.CFrame *= CFrame.Angles(0,0,math.pi/2)
			end
			pipe(h/2,h,7)
			pipe(h-10,5,7.2,Color3.fromRGB(161,74,45))
			pipe(h-2,2,7.5)
			block("Beacon",x,h,0,1.1,1.6,1.1,Color3.fromRGB(255,72,39),Enum.Material.Neon)
			if x == 3 then
				local outlet = Instance.new("Attachment")
				outlet.Position = Vector3.new(x,h-10,-4)*site[4]
				outlet.Parent = smelter
				table.insert(stacks,steam(outlet,Color3.fromRGB(168,155,140),true))
			end
		end
	end
	return group
end

local carrier = scenery(workspace,"Airborne dust",Vector3.new(24,12,24),CFrame.new(),Color3.new(),Enum.Material.SmoothPlastic)
carrier.Transparency = 1
local dust = Instance.new("ParticleEmitter")
dust.Enabled = false
dust.Texture = Config.Spark
dust.Lifetime = NumberRange.new(2,3.5)
dust.Size = NumberSequence.new(.085,.035)
dust.Speed = NumberRange.new(.2,.8)
dust.Acceleration = Vector3.new(.45,.05,.12)
dust.SpreadAngle = Vector2.new(180,180)
dust.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(.24,.38), NumberSequenceKeypoint.new(1,1),
})
dust.LightEmission = .57
dust.Parent = carrier

local vents = {}
local selected = {}
local usePBR = Visuals.quality >= 2
local function update()
	local id = Visuals.world
	local sky = Config.Worlds[id]
	local pbr = Visuals.quality >= 2
	if usePBR ~= pbr then
		usePBR = pbr
		for part, name in selected do
			if part.MaterialVariant == (if pbr then "" else name) then
				part.MaterialVariant = if pbr then name else ""
			end
		end
	end
	if Config.Skyline and yardCenter and id == "earth" and pbr then
		skyline = skyline or buildSkyline(yardCenter)
		skyline.Parent = workspace
	elseif skyline then
		skyline.Parent = nil
	end
	for _, fx in stacks do fx.Enabled = Visuals.particles end
	for fx, world in vents do fx.Enabled = Visuals.particles and world == id end
	dust:Clear()
	dust.Color = ColorSequence.new(Color3.fromRGB(table.unpack(sky.dust)))
	dust.Rate = if Visuals.quality == 3 then 11 else 5
	dust.Acceleration = if id == "europa" then Vector3.new(.8,-.95,.1) else Vector3.new(.45,.05,.12)
end

local function register(item)
	if item:IsA("Light") then
		Visuals.trackLamp(item)
		return
	end
	local options = variants[item.Name]
	if not options and item.Name ~= "Atmosphere Vent" and item.Name ~= "CompactedYard" then return end
	if not item:IsA("BasePart") or not item.Anchored or not item.Parent then return end
	if item.Name == "CompactedYard" and item:FindFirstAncestor("ScrapWorld") then
		yardCenter = item.Position
		update()
	elseif item.Name == "Atmosphere Vent" then
		local id = item.Parent.Name
		local sky = Config.Worlds[id]
		if not sky then return end
		local fx = item:FindFirstChild("Local steam") or steam(item,Color3.fromRGB(table.unpack(sky.air)),false)
		vents[fx] = id
		fx.Enabled = Visuals.particles and Visuals.world == id
	elseif options and item.MaterialVariant == "" and item.Transparency == 0 then
		local name = options[item.Material]
		if not name or not (item:FindFirstAncestor("ScrapWorld") or item:FindFirstAncestor("Mars Outpost")
			or item:FindFirstAncestor("Other Destinations")) then return end
		selected[item] = name
		if usePBR then item.MaterialVariant = name end
	end
end

workspace.DescendantAdded:Connect(register)
workspace.DescendantRemoving:Connect(function(item)
	if selected[item] and item.MaterialVariant == selected[item] then item.MaterialVariant = "" end
	selected[item] = nil
	vents[item] = nil
end)
Visuals.Changed:Connect(update)
for _, item in workspace:GetDescendants() do register(item) end
update()

while task.wait(.25) do
	local camera = workspace.CurrentCamera
	local active = Visuals.particles and Session.started and not Session.modal and camera ~= nil
	if active then carrier.CFrame = camera.CFrame * CFrame.new(0,0,-13) end
	if active ~= dust.Enabled then
		dust.Enabled = active
		if not active then dust:Clear() end
	end
end
