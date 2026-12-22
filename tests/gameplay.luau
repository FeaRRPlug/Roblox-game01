local Holds = require("../src/ServerScriptService/CargoHolds")
local Route = require("../src/ReplicatedStorage/Shared/CampaignData")
local Tree = require("../src/ReplicatedStorage/Shared/TreeData")

local weights = {common=1, rare=1.5, gold=2.3}
local state = {biome="mars", load=8, cargo={{amount=5, rarity="gold", overload=.2}, {amount=3, rarity="rare"}}, holds={}}
for index, id in Route.order do
	state.holds[id] = {load=index, cargo={{amount=index, rarity="common"}}}
end
local saved = Holds.snapshot(state)
state.cargo[1].amount = 0
state.holds.earth.cargo[1].amount = 0
for _, id in Route.order do
	local restored = {biome=id}
	Holds.restore(restored, saved, Route.order, weights, 100)
	assert(restored.load==(if id=="mars" then 8 else Route.rank[id]))
	local mars = if id=="mars" then restored else restored.holds.mars
	assert(mars.cargo[1].mars and mars.cargo[1].overload==0)
	assert(mars.cargo[1].rarity=="gold" and mars.cargo[2].rarity=="rare")
	saved = Holds.snapshot(restored)
end
state.cargo = {}
assert(Holds.snapshot(state).mars==nil, "An empty active hold must override its stale cache")
local empty = {biome="earth", load=0, cargo={}}
Holds.restore(empty, nil, Route.order, weights, 100)
assert(empty.load==0)
Holds.restore(empty, {earth={
	{amount=-1, rarity="common"}, {amount=4.5, rarity="rare"}, {amount=9, rarity="unknown"},
	{amount=7, rarity="rare"}, {amount=94, rarity="common"}, {amount="3", rarity="common"},
}, invalid={{amount=1,rarity="rare"}}}, Route.order, weights, 100)
assert(empty.load==7 and #empty.cargo==1 and not empty.cargo[1].mars and not empty.holds.invalid)

local first, second = Tree.ById.cap1, Tree.ById.cap2
assert(first.cost==60 and second.cost==99)
assert(Tree.available(first,1,{root=true}) and Tree.available(second,1,{root=true,cap1=true}))
assert(first.effect.capacity==.5 and second.effect.capacity==.5)
print("Cargo holds and early research passed")

local Flight = require("../src/ReplicatedStorage/Shared/FlightData")
local Rocket = require("../src/ReplicatedStorage/Shared/RocketProgress")
local function point(x,y,z)
	return setmetatable({X=x,Y=y,Z=z},{__sub=function(a,b)
		local dx,dy,dz=a.X-b.X,a.Y-b.Y,a.Z-b.Z
		return {X=dx,Y=dy,Z=dz,Magnitude=math.sqrt(dx*dx+dy*dy+dz*dz)}
	end})
end
local pad,ship=point(-37,-10,-2),point(-38,-11,-22)
assert(Flight.inBoardingZone(point(-37,-13,-2),pad,ship))
assert(Flight.inBoardingZone(point(-38,-13,-35),pad,ship))
assert(not Flight.inBoardingZone(point(35,-12,-37),pad,ship))
assert(Flight.sameCrew({12,23},{12,23}))
assert(not Flight.sameCrew({12,23},{12}))
assert(not Flight.sameCrew({12,23},{12,34}))
assert(not Flight.sameCrew({},{}))
assert(Route.collectionFor("pipe",false)=="earth")
assert(Route.collectionFor("beacon",true)=="trophies")
for id,world in Route.worlds do
	for _,item in world.scrap do assert(Route.collectionFor(item,false)==id) end
	assert(Route.archiveRewards[id]>0 and #Route.ringColors[id]==3)
	local total=world.price
	assert(Rocket.expeditionChecks(0,total)==0)
	assert(Rocket.expeditionChecks(world.yield,total)==1)
	assert(Rocket.expeditionChecks(math.ceil(total*.61)-1,total)==1)
	assert(Rocket.expeditionChecks(math.ceil(total*.61),total)==2)
	assert(Rocket.expeditionChecks(total-1,total)==2)
	assert(Rocket.expeditionChecks(total,total)==3)
end
assert(Rocket.expeditionChecks(1,1)==3)
print("Boarding zone, crew confirmation, albums and expedition milestones passed")

assert(Flight.OrbitEnd<Flight.PadView and Flight.PadView<Flight.Touchdown and Flight.Touchdown<Flight.LandingTime)
for _,fps in {15,30,60,144} do
	local lastY,lastSpeed,lastDrift=math.huge,math.huge,1
	for tick=math.ceil(Flight.OrbitEnd*fps),math.ceil(Flight.LandingTime*fps) do
		local t=tick/fps
		local y,speed,drift=Flight.descent(t)
		assert(y>=0 and y<=lastY and speed>=0 and speed<=lastSpeed)
		assert(drift>=0 and drift<=lastDrift)
		if t>=Flight.Touchdown then assert(y==0 and speed==0 and drift==0) end
		lastY,lastSpeed,lastDrift=y,speed,drift
	end
end
local skins=require("../src/ReplicatedStorage/Shared/MagnetSkins")
local seen={}
for _,id in skins.order do
	assert(not seen[id] and skins.styles[id])
	seen[id]=true
	for _,key in {"body","trim","light","accent"} do
		local value=skins.styles[id][key]
		assert(value>=0 and value<=0xFFFFFF and value%1==0)
	end
end
assert(seen.standard and seen.matte and seen.cosmic)
print("Landing trajectory and magnet palettes passed")
