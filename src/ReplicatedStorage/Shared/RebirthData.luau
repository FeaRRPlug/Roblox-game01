local RebirthData = {}
RebirthData.Upgrades = {
	{id="production",cost=500},
	{id="luck",cost=500},
	{id="cargo",cost=500},
	{id="drone",cost=500},
	{id="launch",cost=500},
	{id="discount",cost=500},
}
RebirthData.ById = {}
for _, upgrade in RebirthData.Upgrades do
	RebirthData.ById[upgrade.id] = upgrade
end
return RebirthData
