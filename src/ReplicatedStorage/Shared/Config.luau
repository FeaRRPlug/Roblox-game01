-- Общие числа «МАГНИТА».

local Config = {}

Config.World = {
	Radius = 134, -- граница, дальше нельзя
	GroundRadius = 220, -- круг земли под горами
	ScrapRadius = 58, -- где спавнится лом (не меняется)
	Spawn = Vector3.new(0, 3.6, 50),
	ScrapCount = 36,
	ScrapPerTeammate = 8,
	RespawnDelay = 14,
	RespawnInterval = 1.1,
}

Config.Magnet = {
	BaseRadius = 6,
	RadiusPerLevel = 2,
	MaxRadiusLevel = 7, -- 6 + 2*7 = 20
	BaseCapacity = 10,
	CapacityPerLevel = 5,
	MaxCapacityLevel = 18, -- 10 + 5*18 = 100
	BaseForce = 20,
	ForcePerLevel = 10,
	MaxForceLevel = 6, -- 20 + 10*6 = 80
	PickupDistance = 2.5,
	ImpulseCooldown = 8,
	ImpulseRadiusMultiplier = 2,
}

Config.Economy = {
	UnitsPerBlock = 10,
	BlockIncome = 0.06,
	IncomeBlockCap = 25,
	DepositBonus = 30,
	FirstDepositBonus = 30,
	DailyRewards = table.freeze({15,20,25,30,35,45,60}),
	StartCoins = 0,
}

Config.Upgrades = {
	radius = { baseCost = 50, growth = 1.6, maxLevel = 7 },
	capacity = { baseCost = 40, growth = 1.5, maxLevel = 18 },
	force = { baseCost = 60, growth = 1.5, maxLevel = 6 },
}

return Config
