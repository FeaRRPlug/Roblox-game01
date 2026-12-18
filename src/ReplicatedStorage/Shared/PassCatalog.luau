-- Replace these zeroes with the matching IDs from Creator Hub.
-- The prices in comments are the suggested Creator Hub prices in Robux.
local GamePassId = {
	DoublePress=0, -- 199
	AutoDeposit=0, -- 249
	Workshop=0, -- 199
	VIP=0, -- 399
	GoldenPress=0, -- 149
	Generator=0, -- 99
}
local ProductId = {
	FinishModule=0, -- 149, sell only in the experience so a module can be reserved
	ServerBoost=0, -- 199
	Wallet150=0, -- 79
	Wallet450=0, -- 199
	Wallet1100=0, -- 449
}

local Catalog = {
	Passes = {
		{key="DoublePress", id=GamePassId.DoublePress},
		{key="AutoDeposit", id=GamePassId.AutoDeposit},
		{key="Workshop", id=GamePassId.Workshop},
		{key="VIP", id=GamePassId.VIP},
		{key="GoldenPress", id=GamePassId.GoldenPress},
		{key="Generator", id=GamePassId.Generator},
	},
	Products = {
		{key="FinishModule", id=ProductId.FinishModule},
		{key="ServerBoost", id=ProductId.ServerBoost},
		{key="Wallet150", id=ProductId.Wallet150, coins=150},
		{key="Wallet450", id=ProductId.Wallet450, coins=450},
		{key="Wallet1100", id=ProductId.Wallet1100, coins=1100},
	},
}

function Catalog.goldenHour(now,quick)
	local interval, duration = if quick then 180 else 6*3600, if quick then 120 else 3600
	local elapsed = now%interval
	return elapsed<duration, if elapsed<duration then duration-elapsed else interval-elapsed
end

function Catalog.pressCoins(base, owned, goldenHour, boosted, researchBonus)
	local additive = 1 + (researchBonus or 0) + (if goldenHour then .5 else 0)
		+ (if owned.GoldenPress then .5 else 0) + (if owned.VIP then .5 else 0)
	return base*additive*(if owned.DoublePress then 2 else 1)*(if boosted then 2 else 1)
end

return Catalog
