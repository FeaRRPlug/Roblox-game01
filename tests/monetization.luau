-- Run with the Luau CLI from the repository root.
local Catalog = require("../src/ReplicatedStorage/Shared/PassCatalog")
local Tree = require("../src/ReplicatedStorage/Shared/TreeData")

local active,left=Catalog.goldenHour(6*3600)
assert(active and left==3600)
active,left=Catalog.goldenHour(7*3600)
assert(not active and left==5*3600)
active,left=Catalog.goldenHour(120,true)
assert(not active and left==60)

assert(Catalog.pressCoins(22,{},false,false)==22)
assert(Catalog.pressCoins(22,{GoldenPress=true},true,false)==44)
assert(Catalog.pressCoins(22,{GoldenPress=true,VIP=true,DoublePress=true},true,true)==220)
assert(Catalog.pressCoins(20,{GoldenPress=true,VIP=true,DoublePress=true},true,true,.25)==220)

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
