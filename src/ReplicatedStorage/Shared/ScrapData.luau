local ScrapData = {}
local tiers = {
	{"common",69,Color3.fromRGB(191,191,180),1,2.2},
	{"rare",22,Color3.fromRGB(103,173,250),2,2.4},
	{"gold",7,Color3.fromRGB(255,195,79),5,2.7},
	{"obsidian",1.5,Color3.fromRGB(195,144,250),8,3},
	{"diamond",.5,Color3.fromRGB(105,244,251),10,3.3},
	{"relic",0,Color3.fromRGB(255,139,110),0,3.6},
}
local variants = {
	{"common","pipe","gear","pulley","grate","piston"},
	{"rare","valve","coil","canister","reflector"},
	{"gold","bearing","connector","sensor"},
	{"obsidian","heatshield","turbine"},
	{"diamond","lens","crystal"},
	{"chronograph","beacon","frost","observatory"},
}
ScrapData.Order={}
ScrapData.Trophies=variants[6]
ScrapData.Types={}
for tier,info in tiers do
	local rarity,_,color,units,size=table.unpack(info)
	for _,id in variants[tier] do
		table.insert(ScrapData.Order,id)
		ScrapData.Types[id]={rarity=rarity,color=color,units=units,size=size,glow=tier>=3,unique=tier==6}
	end
end

table.insert(ScrapData.Order,"regolith")
ScrapData.Types.regolith=table.clone(ScrapData.Types.gold)
ScrapData.Types.regolith.units=5
table.insert(ScrapData.Order,"roverHub")
ScrapData.Types.roverHub=table.clone(ScrapData.Types.obsidian)
ScrapData.Types.roverHub.units=10
table.insert(ScrapData.Order,"aerocell")
ScrapData.Types.aerocell=table.clone(ScrapData.Types.gold)
ScrapData.Types.aerocell.units=5
table.insert(ScrapData.Order,"radiator")
ScrapData.Types.radiator=table.clone(ScrapData.Types.obsidian)
ScrapData.Types.radiator.units=10
table.insert(ScrapData.Order,"towJaw")
ScrapData.Types.towJaw=table.clone(ScrapData.Types.gold)
ScrapData.Types.towJaw.units=5
table.insert(ScrapData.Order,"orePod")
ScrapData.Types.orePod=table.clone(ScrapData.Types.obsidian)
ScrapData.Types.orePod.units=10
table.insert(ScrapData.Order,"cryoBit")
ScrapData.Types.cryoBit=table.clone(ScrapData.Types.gold)
ScrapData.Types.cryoBit.units=5
table.insert(ScrapData.Order,"iceCore")
ScrapData.Types.iceCore=table.clone(ScrapData.Types.obsidian)
ScrapData.Types.iceCore.units=10
table.insert(ScrapData.Order,"sonar")
ScrapData.Types.sonar=table.clone(ScrapData.Types.gold)
ScrapData.Types.sonar.units=5
table.insert(ScrapData.Order,"buoy")
ScrapData.Types.buoy=table.clone(ScrapData.Types.obsidian)
ScrapData.Types.buoy.units=10

ScrapData.ArchiveCount=#ScrapData.Order
table.insert(ScrapData.Order,"titanSignal")
ScrapData.Types.titanSignal=table.clone(ScrapData.Types.beacon)

function ScrapData.Roll(random,luck,rarity)
	local candidates
	if rarity then
		for i,info in tiers do
			if info[1]==rarity then candidates=variants[i]; break end
		end
	else
		local total=0
		local weights={}
		local shift=math.clamp(luck or 0,0,.30)*100
		for i=1,5 do
			local weight=tiers[i][2]+(if i==1 then -shift elseif i==2 then shift else 0)
			weights[i]=weight
			total+=weight
		end
		local score=random:NextNumber()*total
		for i,weight in weights do
			score-=weight
			if score<=0 then candidates=variants[i]; break end
		end
	end
	candidates=candidates or variants[1]
	return candidates[random:NextInteger(1,#candidates)]
end

return ScrapData
