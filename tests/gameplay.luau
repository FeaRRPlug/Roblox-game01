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
