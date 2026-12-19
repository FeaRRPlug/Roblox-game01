local FlightData = {
	SeatCount = 4,
	CoopCountdown = 10,
	BoardingTime = 13.10,
	CabinHoldTime = 2.85,
	AscentTime = 4.5,
	Destinations = {"mars", "venus", "ceres", "europa", "titan"},
}

function FlightData.progress(t, first, last)
	return math.clamp((t - first) / (last - first), 0, 1)
end

function FlightData.ease(t, first, last)
	local p = FlightData.progress(t, first, last)
	return p * p * (3 - 2 * p)
end

function FlightData.boarding(t)
	local lift = FlightData.ease(t, 2.75, 6.6)
	-- Lift settles at 6.60. The fourth passenger clears the sill at 11.71.
	local swing = FlightData.ease(t, 6.73, 7.81) - FlightData.ease(t, 11.91, 13.04)
	return lift, swing
end

-- Hinge point is measured from the closed pressure skin in the doorway's
-- own coordinates. Local +Z faces the access bridge on every planet.
function FlightData.hatchPose(shut, swing)
	if swing <= 0 then return shut end
	return shut * CFrame.new(-2.37, 0, .24)
		* CFrame.Angles(0, -math.pi * .5 * math.min(swing, 1), 0)
		* CFrame.new(2.37, 0, -.24)
end

function FlightData.approach(t, index)
	local stagger = (index - 1) * .10
	return FlightData.progress(t, .07 + stagger, 2.37 + stagger)
end

function FlightData.enter(t, index)
	local start = 7.98 + (index - 1) * .52
	local duration = 1.73 + math.floor((index - 1) / 2) * .44
	return FlightData.progress(t, start, start + duration)
end

function FlightData.isDestination(value)
	return type(value) == "string" and table.find(FlightData.Destinations, value) ~= nil
end

return FlightData
