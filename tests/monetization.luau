-- Run with the Luau CLI from the repository root.
local Catalog = require("../src/ReplicatedStorage/Shared/PassCatalog")
local Pace = require("../src/ReplicatedStorage/Shared/BuildPace")
local Tree = require("../src/ReplicatedStorage/Shared/TreeData")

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

assert(#Tree.Branches==13)
local accents={}
for _,branch in Tree.Branches do
	assert(not accents[branch.accent])
	accents[branch.accent]=true
	for level=1,branch.levels or 6 do
		local node=assert(Tree.ById[branch.id..level])
		assert(node.parent==(if level==1 then "root" else branch.id..(level-1)))
		assert(Tree.available(node,math.min(level,6)))
		if level==1 then
			assert(node.cost>=25 and node.cost<=50)
		else
			assert(not Tree.available(node,math.min(level,6)-1))
		end
	end
end
print("Monetization and research checks passed")
