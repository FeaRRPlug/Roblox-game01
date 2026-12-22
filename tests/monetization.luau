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
assert(Catalog.pressCoins(22,{},true,false)==33)
assert(Catalog.pressCoins(22,{GoldenPress=true},true,false)==33)
assert(Catalog.pressCoins(22,{VIP=true},true,false)==33)
assert(Catalog.pressCoins(22,{},true,true)==44)
assert(Catalog.pressCoins(22,{DoublePress=true},true,false)==44)
assert(Catalog.pressCoins(22,{GoldenPress=true,VIP=true,DoublePress=true},true,true)==176)
assert(Catalog.pressCoins(20,{GoldenPress=true,VIP=true,DoublePress=true},true,true,.25)==180)

local blocks,blockCarry=Catalog.pressBlocks(1,{},0)
assert(blocks==1 and blockCarry==0)
blocks,blockCarry=Catalog.pressBlocks(1,{ExtraBlocks=true},blockCarry)
assert(blocks==1 and blockCarry==.5)
blocks,blockCarry=Catalog.pressBlocks(1,{ExtraBlocks=true},blockCarry)
assert(blocks==2 and blockCarry==0)
blocks,blockCarry=Catalog.pressBlocks(3,{DoublePress=true,ExtraBlocks=true},.5)
assert(blocks==6 and blockCarry==.5)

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

assert(#Tree.Branches==18)
local accents={}
local starters={radius=true,cap=true,force=true,press=true,luck=true,impulse=true}
local unlockPairs={
	income={"press","luck"},
	pressEngineering={"press","luck"},
	movement={"radius","force"},
	overload={"impulse","radius"},
	drone={"force","cap"},
	automation={"cap","press"},
	dismantle={"luck","impulse"},
	thermal={"income","pressEngineering"},
	swarm={"drone","navigation"},
	navigation={"drone","automation"},
	quantum={"overload","dismantle"},
	smelting={"dismantle","income"},
}
local finalNodes={radius7=true,cap7=true,force7=true}
for _,branch in Tree.Branches do
	assert(not accents[branch.accent])
	accents[branch.accent]=true
	for level=1,branch.levels or 6 do
		local node=assert(Tree.ById[branch.id..level])
		assert(node.parent==(if level==1 then "root" else branch.id..(level-1)))
		local needed=Tree.Requirements[branch.id]
		assert((needed==nil)==(starters[branch.id]==true))
		local purchased={}
		if needed then
			local expected=assert(unlockPairs[branch.id])
			assert(#needed==2 and needed[1]==expected[1] and needed[2]==expected[2])
			assert(not Tree.visible(node,2,purchased))
			purchased[needed[1].."1"]=true
			purchased[needed[1].."2"]=true
			purchased[needed[2].."2"]=true
			assert(not Tree.available(node,6,purchased))
			purchased[needed[2].."1"]=true
			assert(not Tree.visible(node,1,purchased))
		end
		local unlock=if level<=2 then (if needed then 2 else 1) elseif finalNodes[node.id] then 6 else level
		if branch.id=="swarm" then unlock=3+math.ceil(level/2) end
		assert(Tree.visible(node,unlock,purchased))
		assert(Tree.available(node,unlock,purchased))
		assert(not Tree.available(node,unlock-1,purchased))
		assert(node.cost==math.round(60*1.65^(level-1)))
	end
end
local passOwner={drone2=true,automation1=true,automation2=true}
assert(Tree.available(Tree.ById.navigation1,2,passOwner,true))
assert(not Tree.available(Tree.ById.navigation1,2,passOwner,false))
local locale=require("../src/ReplicatedStorage/Shared/LocaleData")
local bonuses={}
for _,id in {"thermal","swarm","navigation","quantum","smelting"} do
	assert(locale["branch."..id])
	for rank=1,6 do
		local node=Tree.ById[id..rank]
		assert(next(node.effect))
		for stat,value in node.effect do
			for _,text in locale["research.effect."..stat] do assert(#string.format(text,value*100)>0) end
			bonuses[stat]=(bonuses[stat] or 0)+value
		end
	end
end
for stat,total in {thermal=.30,wing=1,wingSpeed=.50,navigation=.30,quantum=.21,smelting=.36} do
	assert(math.abs(bonuses[stat]-total)<.00001)
end
assert(Tree.owns("drone1",{},true))
assert(Tree.owns("drone1",{drone1=true},false))
assert(not Tree.owns("drone1",{},false))
assert(not Tree.owns("drone2",{},true))
assert(Tree.droneLevel({},false)==0)
assert(Tree.droneLevel({drone1=true},false)==1)
assert(Tree.droneLevel({},true)==1)
assert(Tree.droneLevel({drone2=true,drone3=true},true)==3)
assert(Tree.droneLevel({drone1=true,drone2=true},true)==2)
assert(Rocket.ProjectPrices[1]==70 and Rocket.ProjectPrices[2]==140)
for _,world in Route.worlds do assert(world.price/world.yield==70) end
for stage,threshold in {105,210,315} do
	assert(Route.titanSignalsAvailable(threshold-1,Route.worlds.titan.price)==stage-1)
	assert(Route.titanSignalsAvailable(threshold,Route.worlds.titan.price)==stage)
end
for branch in starters do assert(Tree.ById[branch.."1"].cost==60) end

local progress={codes={}}
local daily={15,20,25,30,35,45,60}
for day,amount in {15,20,25,30,35,45,60,15} do
	assert(Rewards.login(progress,day,daily)==amount)
	assert(Rewards.login(progress,day,daily)==nil)
end
assert(Rewards.login(progress,9,daily)==20)
assert(Rewards.login(progress,11,daily)==25 and progress.streak==3)
assert(Rewards.login(progress,10,daily)==nil)
assert(Rewards.redeem(progress,"  magnet ")==30)
local amount, reason=Rewards.redeem(progress,"MAGNET")
assert(amount==nil and reason=="rewards.used")
assert(Rewards.redeem(progress,"ORBIT")==40 and Rewards.redeem(progress,"CBT")==50)
assert(Rewards.redeem(progress,"unknown")==nil)
print("Monetization, research and login reward checks passed")
