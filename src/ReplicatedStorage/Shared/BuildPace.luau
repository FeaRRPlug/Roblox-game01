local Pace={}
Pace.Rates={100,62,45,34}
Pace.Window=150

function Pace.credit(blocks,contributors,discount,carry,remaining,friends)
	local rate=Pace.Rates[math.clamp(contributors,1,#Pace.Rates)]
	if discount then rate=math.round(rate*1.05) end
	-- Work in tenths of a point and keep the existing saved carry unit.
	rate *= 10+(friends or 0)
	local carried=math.round(carry*10)
	local accepted=if remaining then math.min(blocks,math.max(0,math.ceil((remaining*1000-carried)/rate))) else blocks
	local points=accepted*rate+carried
	local credit=math.floor(points/1000)
	if remaining and credit>=remaining then return remaining,0,blocks-accepted end
	return credit,(points%1000)/10,blocks-accepted
end

return Pace
