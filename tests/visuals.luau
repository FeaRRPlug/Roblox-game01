-- Run with the Luau CLI, no Studio session required.
local Config = require("../src/ReplicatedStorage/Shared/VisualConfig")
local Route = require("../src/ReplicatedStorage/Shared/CampaignData")

local hold, fade = Config.Hold, Config.Transition
local half = hold + fade
if Config.Mood == "Cycle" then
	for _, offset in {0, 2*half, 2000000*half} do
		assert(Config.phase(offset) == 0 and Config.phase(offset+hold) == 0, "Copper hold")
		assert(Config.phase(offset+hold+fade/2) == .5, "Copper to blue")
		assert(Config.phase(offset+half) == 1 and Config.phase(offset+half+hold) == 1, "Blue hold")
		assert(Config.phase(offset+half+hold+fade/2) == .5, "Blue to copper")
		assert(Config.phase(offset+2*half) == 0, "Continuous cycle boundary")
	end
end

if Config.Quality == "Auto" then
	assert(Config.quality(0,true)==1 and Config.quality(0,false)==2, "Automatic graphics")
	for level=1,10 do
		assert(Config.quality(level,false)==(if level<=3 then 1 elseif level<=7 then 2 else 3), "Manual graphics")
	end
end

for _, id in Route.order do
	local world = Config.Worlds[id]
	assert(world and (id=="earth" or world.planet), "Missing destination palette")
	assert(Config.SunSize[id] > 0, "Missing sun size")
	assert(world.clock < world.late and world.late < 24, "Invalid sunset")
	assert(world.density >= 0 and world.density <= 1, "Invalid air density")
	for _, key in {"air","dusk","decay","horizon","ambient","blue","tint","nightTint","sun","bounce","dust"} do
		assert(#world[key]==3, "Incomplete RGB value")
		for _, v in world[key] do assert(v>=0 and v<=255, "RGB out of range") end
	end
end
print("Lighting cycle, world palettes and quality checks passed")

local layout = require("../src/StarterPlayer/StarterPlayerScripts/PlanetScenery/Layout")
-- Terrain half-extents, including the measured overhang of the existing shore rocks.
for id, size in {
	mars={420,420,420,420}, venus={185,170,185,170}, ceres={185,170,185,170},
	europa={160,161,164,161}, titan={163,157,168,158},
} do
	local scale = if id=="mars" then 1.16 else 1
	assert(Config.Mist[id] and Config.Mist[id].height>0, id)
	for quality=1,3 do
		local sites = layout(size[1],size[2],scale,quality)
		local seen = {}
		for i, site in sites do
			seen[site.kind] = true
			local dx = math.max(0,math.abs(site.x)-size[3])
			local dz = math.max(0,math.abs(site.z)-size[4])
			assert(dx*dx+dz*dz >= (site.radius+15)^2, id.." perimeter clearance")
			for j=1,i-1 do
				local other = sites[j]
				local gap = site.radius + other.radius + 10
				assert((site.x-other.x)^2+(site.z-other.z)^2 >= gap*gap, id.." overlapping scenery")
			end
		end
		assert(seen[1] and seen[2] and seen[3], id.." missing landform")
	end
end
print("Outpost terrain and scenery separation passed")
