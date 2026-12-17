local Gait = {}

local function smooth(t)
	return t * t * (3 - 2 * t)
end

-- Travel in studs keeps planted feet in one place while the body advances.
function Gait.step(distance, travel, stride, side)
	local offset = if side == -1 then 0 else .5
	local phases = distance / stride + offset
	local cycle = math.floor(phases)
	local phase = phases - cycle
	local swing = math.clamp((phase - .52) / .48, 0, 1)
	local plantedAt = (cycle - offset + .27 + smooth(swing)) * stride
	local envelope = smooth(math.clamp(math.min(distance, travel - distance) / .68, 0, 1))
	local foot = math.clamp(distance + (plantedAt - distance) * envelope, 0, travel)
	local lift = math.sin(swing * math.pi) * math.min(.83, stride * .27) * envelope
	local sway = math.cos((phase - .16) * math.pi * 2) * envelope
	return foot, lift, sway
end

-- The two femur links meet at a knee in the plane toward the direction of travel.
function Gait.bend(from, to, upper, lower, forward)
	local delta = to - from
	local depth = delta.Magnitude
	local direction = if depth > .0001 then delta / depth else Vector3.new(0, -1, 0)
	local distance = math.clamp(depth, math.abs(upper - lower) + .002, upper + lower - .002)
	local projection = (upper * upper + distance * distance - lower * lower) / (2 * distance)
	local opposite = math.sqrt(math.max(0, upper * upper - projection * projection))
	local perpendicular = forward - direction * direction:Dot(forward)
	if perpendicular.Magnitude < .0001 then perpendicular = direction:Cross(Vector3.xAxis) end
	return from + direction * projection + perpendicular.Unit * opposite, from + direction * distance
end

return Gait
