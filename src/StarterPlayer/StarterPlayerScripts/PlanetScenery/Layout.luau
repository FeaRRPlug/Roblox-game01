-- Footprints are circles in the local XZ plane. Turning a formation cannot reduce its clearance.
local function layout(halfX, halfZ, scale, quality)
	local sites = {}
	local function place(x, z, radius, kind, yaw)
		local dx = math.max(0, math.abs(x) - halfX)
		local dz = math.max(0, math.abs(z) - halfZ)
		if dx*dx + dz*dz < (radius + 18)^2 then return end
		for _, other in sites do
			local gap = radius + other.radius + 10
			if (x-other.x)^2 + (z-other.z)^2 < gap*gap then return end
		end
		table.insert(sites, {x=x, z=z, radius=radius, kind=kind, yaw=yaw})
	end

	-- Stagger the skyline, leaving views through the foreground toward the taller silhouettes.
	for side=0,3 do
		local alongX = side%2 == 0
		local width = if alongX then halfX else halfZ
		local depth = if alongX then halfZ else halfX
		local sign = if side < 2 then 1 else -1
		local function row(u, distance, radius, kind)
			local v = sign*(depth + distance*scale)
			local x, z = if alongX then u else v, if alongX then v else u
			local yaw = math.atan2(-x,-z) + .4*math.sin(1.7*side + u)
			if u < 0 then yaw += math.pi end
			place(x,z,radius*scale,kind,yaw)
		end
		local spacing = width + 60*scale
		for i=-1,1 do
			local variant = (side + i + 3)%3
			local kind = if i == 0 or (side%2 == 0 and i == -1) then 3 else 2
			if quality > 1 or i == 0 then
				row(i*spacing, 250 + variant*14, 88 + 10*variant, kind)
			end
		end
		for _, i in {-1,1} do
			if quality == 1 and i == 1 then continue end
			local kind = if (i == 1) == (side%2 == 0) then 1 else 2
			row(i*width*.6, 90, if kind == 1 then 52 else 66, kind)
		end
		if quality == 3 then
			row(width+39*scale, 106, 45, 1)
			row(-width-39*scale, 155, 41, 1)
		end
	end
	return sites
end

return layout
