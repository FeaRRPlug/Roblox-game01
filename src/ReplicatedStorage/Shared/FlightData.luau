local FlightData = {
	SeatCount = 4,
	CoopCountdown = 10,
	BoardingTime = 13.10,
	CabinHoldTime = 2.85,
	AscentTime = 4.5,
	OrbitEnd = 3.15,
	PadView = 6.87,
	Touchdown = 9.65,
	LandingTime = 12.6,
	Destinations = {"mars", "venus", "ceres", "europa", "titan"},
}

function FlightData.inBoardingZone(position, console, ship)
	-- Include both sides of the actual rocket, even if the console is off to one side.
	if (position-console).Magnitude<=24 then return true end
	local delta=position-ship
	return math.abs(position.Y-console.Y)<=20 and delta.X^2+delta.Z^2<=24^2
end

function FlightData.sameCrew(expected, actual)
	if type(expected)~="table" or #expected~=#actual or #actual==0 then return false end
	for index,id in actual do
		if expected[index]~=id then return false end
	end
	return true
end

function FlightData.progress(t, first, last)
	return math.clamp((t - first) / (last - first), 0, 1)
end

function FlightData.ease(t, first, last)
	local p = FlightData.progress(t, first, last)
	return p * p * (3 - 2 * p)
end

-- Seconds since the server started arrival. The capsule always ends on the pad datum.
function FlightData.descent(t)
	local duration = FlightData.Touchdown - FlightData.OrbitEnd
	local remaining = math.clamp((FlightData.Touchdown - t) / duration, 0, 1)
	local altitude = (55 * remaining + 3.1) * remaining
	local speed = if remaining > 0 then (110 * remaining + 3.1) / duration else 0
	local drift = 1 - FlightData.ease(t, 2.2, 8.22)
	return altitude, speed, drift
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
