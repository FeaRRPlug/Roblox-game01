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
