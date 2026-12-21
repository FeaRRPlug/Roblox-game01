-- Run with the Luau CLI from the repository root.
local Catalog = require("../src/ReplicatedStorage/Shared/PassCatalog")
local Pace = require("../src/ReplicatedStorage/Shared/BuildPace")
local Tree = require("../src/ReplicatedStorage/Shared/TreeData")
local Route = require("../src/ReplicatedStorage/Shared/CampaignData")
local Rocket = require("../src/ReplicatedStorage/Shared/RocketProgress")
local Rewards = require("../src/ServerScriptService/LoginRewards")

for hour=0,24,6 do
	local start=hour*3600
	local active,left=Catalog.goldenHour(start)
	assert(active and left==3600)
	active,left=Catalog.goldenHour(start+3599)
	assert(active and left==1)
	active,left=Catalog.goldenHour(start+3600)
	assert(not active and left==5*3600)
end
local active,left=Catalog.goldenHour(119,true)
assert(active and left==1)
active,left=Catalog.goldenHour(120,true)
assert(not active and left==60)
active,left=Catalog.goldenHour(180,true)
assert(active and left==120)

assert(Catalog.pressCoins(22,{},false,false)==22)
assert(Catalog.pressCoins(22,{GoldenPress=true},true,false)==44)
assert(Catalog.pressCoins(22,{GoldenPress=true,VIP=true,DoublePress=true},true,true)==220)
assert(Catalog.pressCoins(20,{GoldenPress=true,VIP=true,DoublePress=true},true,true,.25)==220)

local credit,carry,surplus=Pace.credit(10,2,false,0,3)
assert(credit==3 and carry==0 and surplus==5)
credit,carry,surplus=Pace.credit(10,1,true,0,0)
assert(credit==0 and carry==0 and surplus==10)
credit,carry,surplus=Pace.credit(23,1,true,0,21)
assert(credit==21 and carry==0 and surplus==3)
credit,carry,surplus=Pace.credit(1,2,false,0,3)
assert(credit==0 and carry==62 and surplus==0)
credit,carry,surplus=Pace.credit(10,2,false,0,20,1)
assert(credit==6 and carry==82 and surplus==0)
credit,carry,surplus=Pace.credit(1,2,false,carry,7,1)
assert(credit==1 and carry==50.2 and surplus==0)
credit,carry,surplus=Pace.credit(10,1,false,0,10,1)
assert(credit==10 and carry==0 and surplus==0)

assert(#Tree.Branches==13)
local accents={}
local budgets={}
local requirements={
	press={"income2","cap2"},
	luck={"radius3","force2"},
	overload={"force3","impulse3"},
	automation={"radius3","income3"},
	dismantle={"force3","income3"},
	pressEngineering={"cap3","impulse3"},
}
for _,branch in Tree.Branches do
	assert(not accents[branch.accent])
	accents[branch.accent]=true
	for level=1,branch.levels or 6 do
		local node=assert(Tree.ById[branch.id..level])
		assert(node.parent==(if level==1 then "root" else branch.id..(level-1)))
		local needed=requirements[branch.id]
		local purchased={}
		if needed then
			assert(not Tree.visible(node,purchased))
			assert(not Tree.available(node,level,purchased))
			assert(not Tree.visible(node,{[needed[2]]=true}))
			purchased[needed[1]]=true
			assert(not Tree.visible(node,purchased))
			purchased[needed[2]]=true
		end
		assert(Tree.visible(node,purchased))
		assert(Tree.available(node,level,purchased)==(node.id~="drone1"))
		assert(not Tree.available(node,level-1,purchased))
		assert(node.cost > (if level==1 then 0 else Tree.ById[node.parent].cost))
		budgets[level]=(budgets[level] or 0)+node.cost
	end
end
assert(Tree.owns("drone1",{},true))
assert(Tree.owns("drone1",{drone1=true},false))
assert(not Tree.owns("drone1",{},false))
assert(not Tree.owns("drone2",{},true))
for level, budget in {1800,2100,2400,2700,3000,3300,3300} do
	assert(budgets[level]==budget)
end
assert(Rocket.ProjectPrices[1]==70 and Rocket.ProjectPrices[2]==140)
for _,world in Route.worlds do assert(world.price/world.yield==70) end

local progress={codes={}}
for day,amount in {15,20,25,30,35,45,60,15} do
	assert(Rewards.login(progress,day)==amount)
	assert(Rewards.login(progress,day)==nil)
end
assert(Rewards.login(progress,9)==20)
assert(Rewards.login(progress,11)==15 and progress.streak==1)
assert(Rewards.redeem(progress,"  magnet ")==30)
local amount, reason=Rewards.redeem(progress,"MAGNET")
assert(amount==nil and reason=="rewards.used")
assert(Rewards.redeem(progress,"ORBIT")==40 and Rewards.redeem(progress,"CBT")==50)
assert(Rewards.redeem(progress,"unknown")==nil)
print("Monetization, research and login reward checks passed")
