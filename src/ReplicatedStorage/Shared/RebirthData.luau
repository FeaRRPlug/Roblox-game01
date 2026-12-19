local RebirthData = {}
RebirthData.Upgrades = {
	{id="production",cost=240},
	{id="luck",cost=180},
	{id="cargo",cost=220},
	{id="drone",cost=160},
	{id="launch",cost=120},
	{id="discount",cost=300},
}
RebirthData.ById = {}
for _, upgrade in RebirthData.Upgrades do
	RebirthData.ById[upgrade.id] = upgrade
end
return RebirthData
