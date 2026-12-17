local Cycle = {}
Cycle.duration = 22

-- Positions are measured from the pickup end of the trolley rail.
local release = 14
local impact = 14.54
Cycle.cues = {
	{2.1, "Hoist"},
	{5.05, "Pickup"},
	{5.52, "Hoist"},
	{8.48, "Travel"},
	{12.2, "Hoist"},
	{impact, "Drop"},
	{15.05, "Hoist"},
	{17.52, "Travel"},
}

local function progress(t, first, last)
	return math.clamp((t - first) / (last - first), 0, 1)
end

local function smooth(t, first, last)
	local p = progress(t, first, last)
	return p * p * (3 - 2 * p)
end

function Cycle.sample(seconds)
	local t = seconds % Cycle.duration
	local across = smooth(t, 8.4, 11.8)
	local returnAcross = smooth(t, 17.45, 20.95)
	local trolley = across - returnAcross
	local hoist = -10.35 * (smooth(t, 2, 5) - smooth(t, 5.5, 8.4))
		- 7.5 * (smooth(t, 11.8, release) - smooth(t, 15, 17.45))
	local sway = .25 * (math.sin(2 * math.pi * across) - math.sin(2 * math.pi * returnAcross))
	local carried = t >= 5.5 and t < release
	local drop = progress(t, release, impact)
	local rotation = 0
	local loadHeight, loadTravel = 0, 0
	local loadTransparency = 0
	if carried then
		loadHeight, loadTravel = hoist + 10.35, trolley
	elseif t >= release then
		loadHeight = 2.85 - 4.12 * drop * drop
		loadTravel = 1
		rotation = .29 * drop
		loadTransparency = smooth(t, 18.3, 20.3)
		if t >= 20.8 then
			loadHeight, loadTravel, rotation = 0, 0, 0
			loadTransparency = 1 - smooth(t, 20.8, 21.9)
		end
	end
	return trolley, hoist, sway, loadTravel, loadHeight, loadTransparency, rotation, carried
end

function Cycle.crossed(previous, now, marker)
	return math.floor((previous - marker) / Cycle.duration) < math.floor((now - marker) / Cycle.duration)
end

return Cycle
