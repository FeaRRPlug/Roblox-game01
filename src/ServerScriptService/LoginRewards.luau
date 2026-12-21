local Rewards = {}

local daily = require(game:GetService("ReplicatedStorage").Shared.Config).Economy.DailyRewards
local codes = {MAGNET=30, ORBIT=40, CBT=50}

function Rewards.login(progress, day)
	local previous=progress.day
	if previous and previous>=day then return nil end
	local streak=if previous==day-1 then (progress.streak or 0)%#daily+1 else 1
	progress.day,progress.streak=day,streak
	return daily[streak]
end

function Rewards.redeem(progress, code)
	code=string.upper(code:match("^%s*(.-)%s*$"))
	local amount=codes[code]
	if not amount then return nil,"rewards.invalid" end
	if progress.codes[code] then return nil,"rewards.used" end
	progress.codes[code]=true
	return amount,"rewards.redeemed"
end

return Rewards
