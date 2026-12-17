local Pace={}
Pace.Rates={100,62,45,34}
Pace.Window=150

function Pace.credit(blocks,contributors,discount,carry)
	local rate=Pace.Rates[math.clamp(contributors,1,#Pace.Rates)]
	local points=blocks*(if discount then math.round(rate*1.05) else rate)+carry
	return math.floor(points/100),points%100
end

return Pace
