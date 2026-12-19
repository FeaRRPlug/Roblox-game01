local Pace={}
Pace.Rates={100,62,45,34}
Pace.Window=150

function Pace.credit(blocks,contributors,discount,carry,remaining)
	local rate=Pace.Rates[math.clamp(contributors,1,#Pace.Rates)]
	if discount then rate=math.round(rate*1.05) end
	local accepted=if remaining then math.min(blocks,math.max(0,math.ceil((remaining*100-carry)/rate))) else blocks
	local points=accepted*rate+carry
	local credit=math.floor(points/100)
	if remaining and credit>=remaining then return remaining,0,blocks-accepted end
	return credit,points%100,blocks-accepted
end

return Pace
