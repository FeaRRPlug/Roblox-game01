-- Replace these zeroes with the matching IDs from Creator Hub.
-- The prices in comments are the suggested Creator Hub prices in Robux.
local GamePassId = {
	DoublePress=0, -- 199
	ExtraBlocks=0, -- Price pending
	AutoDeposit=0, -- 249
	Workshop=0, -- 199
	VIP=0, -- 399
	GoldenPress=0, -- 149
	Generator=0, -- 99
	ResearchDrone=0, -- Price pending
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
		{key="ExtraBlocks", id=GamePassId.ExtraBlocks},
		{key="AutoDeposit", id=GamePassId.AutoDeposit},
		{key="Workshop", id=GamePassId.Workshop},
		{key="VIP", id=GamePassId.VIP},
		{key="GoldenPress", id=GamePassId.GoldenPress},
		{key="Generator", id=GamePassId.Generator},
		{key="ResearchDrone", id=GamePassId.ResearchDrone},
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
	-- Unix time aligns the live cycle with 00:00, 06:00, 12:00 and 18:00 UTC.
	local interval, duration = if quick then 180 else 6*3600, if quick then 120 else 3600
	local elapsed = now%interval
	local active=elapsed<duration
	return active, if active then duration-elapsed else interval-elapsed, if active then duration else interval-duration
end

function Catalog.pressBlocks(base, owned, carry)
	local multiplier = math.max(1, if owned.ExtraBlocks then 1.5 else 1, if owned.DoublePress then 2 else 1)
	local total = base*multiplier+carry
	local whole = math.floor(total)
	return whole,total-whole
end

function Catalog.pressCoins(base, owned, goldenHour, boosted, researchBonus)
	local ordinary = 1 + (researchBonus or 0)
	local paid = ordinary + (if owned.GoldenPress then .5 else 0) + (if owned.VIP then .5 else 0)
	paid *= (if owned.DoublePress then 2 else 1)*(if boosted then 2 else 1)
	return base*math.max(paid, ordinary + (if goldenHour then .5 else 0))
end

return Catalog
