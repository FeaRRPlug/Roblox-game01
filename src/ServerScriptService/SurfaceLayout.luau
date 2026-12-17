--!strict

local SurfaceLayout = {}

local function part(parent: Instance?, name: string): BasePart?
	local child = parent and parent:FindFirstChild(name)
	return if child and child:IsA("BasePart") then child else nil
end

-- Add foundation thickness below the walking surface, keeping its top in place.
local function bed(slab: BasePart, depth: number)
	slab.Size += Vector3.new(0, depth, 0)
	slab.CFrame *= CFrame.new(0, -depth / 2, 0)
end

local function extend(slab: BasePart, extent: Vector3)
	slab.Size += Vector3.new(math.abs(extent.X), 0, math.abs(extent.Z))
	slab.CFrame *= CFrame.new(extent / 2)
end

local function triangle(source: BasePart, a: Vector3, b: Vector3, c: Vector3, depth: number)
	-- Split along the altitude to the longest side so both wedges have positive lengths.
	local ab, ac, bc = b - a, c - a, c - b
	if ab.Magnitude > ac.Magnitude and ab.Magnitude > bc.Magnitude then
		a, c = c, a
	elseif ac.Magnitude > bc.Magnitude then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local normal = ac:Cross(ab)
	if normal.Magnitude < .001 then return end
	local right, back = normal.Unit, bc.Unit
	local up = back:Cross(right)
	local height = math.abs(ab:Dot(up))
	for _, corner in {b, c} do
		local side = if corner == b then 1 else -1
		local length = math.abs((corner - a):Dot(back))
		if length < .001 then continue end
		local wedge = Instance.new("WedgePart")
		wedge.Name = source.Name
		wedge.Size = Vector3.new(depth, height, length)
		wedge.CFrame = CFrame.fromMatrix((a + corner) / 2 - Vector3.yAxis * (depth / 2), right * side, up, back * side)
		wedge.Color = source.Color
		wedge.Material = source.Material
		wedge.MaterialVariant = source.MaterialVariant
		wedge.CastShadow = source.CastShadow
		wedge.Anchored = true
		wedge.CanCollide = source.CanCollide
		wedge.Parent = source.Parent
	end
end

local function fitCurve(route: Instance, name: string, depth: number)
	local slabs: {BasePart} = {}
	local top = 0
	for _, child in route:GetChildren() do
		if child:IsA("Part") and child.Name == name and child.CFrame.UpVector.Y > .999 then
			table.insert(slabs, child)
			top += child.Position.Y + child.Size.Y / 2
		end
	end
	if #slabs < 2 then return end
	top /= #slabs

	local function edge(slab: BasePart, sign: number): (Vector3, Vector3)
		local axis = -slab.CFrame.LookVector * sign
		local center = slab.Position * Vector3.new(1, 0, 1)
		local endpoint = center + axis * (slab.Size.Z / 2)
		local across = Vector3.yAxis:Cross(axis) * sign
		local bestScore = math.huge
		local overlap = if name == "Footpath bed" then 1.1 else .55
		local join, seam = endpoint, across * (slab.Size.X / 2)
		for _, other in slabs do
			if other == slab or math.abs(other.Size.X - slab.Size.X) > .05 then continue end
			local otherCenter = other.Position * Vector3.new(1, 0, 1)
			if (otherCenter - center):Dot(axis) <= 0 then continue end
			local otherAxis = -other.CFrame.LookVector
			if otherAxis:Dot(axis) < 0 then otherAxis = -otherAxis end
			if otherAxis:Dot(axis) < .7 then continue end
			local otherEnd = otherCenter - otherAxis * (other.Size.Z / 2)
			local delta = otherEnd - endpoint
			local score = math.abs(delta:Dot(axis) + overlap) + math.abs(delta:Dot(across))
			if delta.Magnitude > 1.4 or score >= bestScore then continue end
			local bisector = Vector3.yAxis:Cross((axis + otherAxis).Unit) * sign
			bestScore = score
			join = (endpoint + otherEnd) / 2
			seam = bisector * (slab.Size.X / (2 * bisector:Dot(across)))
		end
		join += Vector3.yAxis * top
		return join - seam, join + seam
	end

	local corners = {}
	for _, slab in slabs do
		local a, b = edge(slab, -1)
		local c, d = edge(slab, 1)
		-- A tight bend can put an inside corner behind the preceding seam.
		-- Keep the existing footprint of that run in that case.
		if (b - a):Cross(d - b).Y >= 0 or (d - b):Cross(c - d).Y >= 0
			or (c - d):Cross(a - c).Y >= 0 or (a - c):Cross(b - a).Y >= 0 then
			for _, original in slabs do bed(original, math.max(0, depth - original.Size.Y)) end
			return
		end
		table.insert(corners, {a, b, c, d})
	end
	for index, slab in slabs do
		local points = corners[index]
		triangle(slab, points[1], points[2], points[4], depth)
		triangle(slab, points[1], points[4], points[3], depth)
		slab:Destroy()
	end
end

function SurfaceLayout.fitRoads(world: Instance, id: string)
	if id == "earth" then
		local paths = world:FindFirstChild("Gate Roads and Footpaths")
		if paths then
			for _, route in paths:GetChildren() do
				fitCurve(route, "Footpath bed", .62)
			end
		end
		local route = world:FindFirstChild("PlayerRoute")
		local pad = part(route, "Pad approach")
		local press = part(route, "Press approach")
		if pad and press then
			extend(pad, Vector3.new(.14, 0, 0))
			extend(press, Vector3.new(-.14, 0, 0))
			bed(pad, .16)
			bed(press, .16)
		end
		return
	end

	if id == "mars" then
		local roads = world:FindFirstChild("Transport network")
		if not roads then return end
		for _, route in roads:GetChildren() do
			if route.Name:match("connection$") or route.Name:match("walkway$") then
				for _, piece in route:GetChildren() do
					-- The triangular asphalt segments are extruded along local X.
					if piece:IsA("WedgePart") and piece.Name == "Jointed asphalt deck" then
						local direction = math.sign(piece.CFrame.RightVector.Y)
						piece.Size += Vector3.new(.42, 0, 0)
						piece.CFrame *= CFrame.new(-direction * .21, 0, 0)
					end
				end
			end
		end
		return
	end

	local roads = world:FindFirstChild("Roads and walkways")
	if not roads then return end
	if id == "venus" then
		for _, route in roads:GetChildren() do
			if route.Name == "Loop bend" then
				fitCurve(route, "Curved deck", .56)
			elseif route.Name == "Rover bay entry" or route.Name == "Cooling walk" then
				local slab = part(route, "Transit slab")
				if slab then
					extend(slab, Vector3.new(0, 0, .18))
					bed(slab, .22)
				end
			end
		end
	elseif id == "ceres" then
		local curve = roads:FindFirstChild("Curved link")
		if curve then fitCurve(curve, "Curve", .56) end
		for _, name in {"Communications walk", "South curve approach", "North curve approach"} do
			local slab = part(roads:FindFirstChild(name), "Transit slab")
			if slab then
				slab.Size += Vector3.new(0, 0, .22)
				bed(slab, .22)
			end
		end
	elseif id == "europa" then
		local landmarks = world:FindFirstChild("Stations and landmarks")
		for _, name in {"North gallery", "South transit span"} do
			local span = part(landmarks and landmarks:FindFirstChild(name), "Span")
			if span then
				span.Size += Vector3.new(0, 0, .24)
			end
		end
	elseif id == "titan" then
		local steps = roads:FindFirstChild("Boarding steps")
		local bottom: BasePart?, top: BasePart?
		for _, step in if steps then steps:GetChildren() else {} do
			if step:IsA("BasePart") and step.Name == "Stair" then
				if not bottom or step.Position.Y < bottom.Position.Y then bottom = step end
				if not top or step.Position.Y > top.Position.Y then top = step end
			end
		end
		local path = part(roads:FindFirstChild("Flight access"), "Transit slab")
		local landmarks = world:FindFirstChild("Stations and landmarks")
		local island = landmarks and landmarks:FindFirstChild("Titan launch island")
		local gangway = part(island, "Adjustable island gangway")
		local deck = part(island, "Raised offshore launch deck")
		if bottom and top and path and gangway and deck then
			local forward = (top.Position - bottom.Position) * Vector3.new(1, 0, 1)
			if forward.Magnitude < 1 then return end
			forward = forward.Unit
			local lowerEdge = bottom.Position - forward * (bottom.Size.Z / 2 - .12)
			local startLeft = path.CFrame:PointToWorldSpace(Vector3.new(-path.Size.X / 2, path.Size.Y / 2, -path.Size.Z / 2))
			local startRight = path.CFrame:PointToWorldSpace(Vector3.new(path.Size.X / 2, path.Size.Y / 2, -path.Size.Z / 2))
			local pathEnd = Vector3.new(lowerEdge.X, startLeft.Y, lowerEdge.Z)
			local across = Vector3.yAxis:Cross(forward) * (bottom.Size.X / 2)
			triangle(path, startLeft, startRight, pathEnd + across, .46)
			triangle(path, startLeft, pathEnd + across, pathEnd - across, .46)
			path:Destroy()

			-- Run the gangway straight from the last tread onto the circular deck.
			local topEdge = top.Position + forward * (top.Size.Z / 2 - .12)
			local toDeck = (deck.Position - topEdge) * Vector3.new(1, 0, 1)
			local endInset = math.sqrt(math.max(0, (deck.Size.Y / 2 - 1.4)^2
				- (toDeck - forward * toDeck:Dot(forward)).Magnitude^2))
			local finish = topEdge + forward * (toDeck:Dot(forward) - endInset)
			local start = Vector3.new(topEdge.X, top.Position.Y + top.Size.Y / 2, topEdge.Z)
			finish = Vector3.new(finish.X, deck.Position.Y + deck.Size.X / 2 + .02, finish.Z)
			gangway.Size = Vector3.new(top.Size.X, gangway.Size.Y, (finish - start).Magnitude)
			gangway.CFrame = CFrame.lookAt((start + finish) / 2, finish) * CFrame.new(0, -gangway.Size.Y / 2, 0)
		end
	end
end

function SurfaceLayout.protect(world: Instance, id: string, spawn: BasePart): number
	local border = Instance.new("Folder")
	border.Name = "Surface Boundary"

	local function wall(a: Vector3, b: Vector3, bottom: number)
		local middle = (a + b) / 2
		local barrier = Instance.new("Part")
		barrier.Name = "Boundary Wall"
		barrier.Anchored = true
		barrier.CanCollide = true
		barrier.CanTouch = false
		barrier.Transparency = 1
		barrier.CastShadow = false
		barrier.Size = Vector3.new(2, 160, (b - a).Magnitude + 2)
		barrier.CFrame = CFrame.lookAt(middle, b) + Vector3.new(0, bottom + 80, 0)
		barrier.Parent = border
	end

	-- The Mars crater floor is about 18 studs below the outpost.
	local fallY = math.max(spawn.Position.Y - (if id == "mars" then 34 else 24), workspace.FallenPartsDestroyHeight + 10)
	if id == "earth" then
		local shelf = part(world:FindFirstChild("Ground"), "RockShelf")
		local center = if shelf then shelf.Position else spawn.Position
		local rx = if shelf then shelf.Size.Y / 2 - 2 else 440
		local rz = if shelf then shelf.Size.Z / 2 - 2 else 396
		local function point(index: number): Vector3
			local angle = index * math.pi / 16
			return Vector3.new(center.X + rx * math.cos(angle), 0, center.Z + rz * math.sin(angle))
		end
		for index = 0, 31 do
			wall(point(index), point(index + 1), fallY)
		end
	else
		local origin = part(world, "World Origin")
		local terrain = world:FindFirstChild(if id == "mars" then "Mars terrain models" else "Terrain")
		local surface = part(terrain, if id == "mars" then "North regolith" else "Terrain foundation")
		local center = if origin then origin.Position else spawn.Position
		local rx, zMin, zMax = 183, -165, 171
		if id == "mars" then
			local south = part(terrain, "South regolith")
			center = Vector3.new(if surface then surface.Position.X else spawn.Position.X, 0, 0)
			rx = if surface then surface.Size.X / 2 - 2 else 418
			zMin = if surface then surface.Position.Z - surface.Size.Z / 2 + 2 else -418
			zMax = if south then south.Position.Z + south.Size.Z / 2 - 2 else 418
		elseif surface then
			center = surface.Position
			rx = surface.Size.X / 2 - 2
			zMin, zMax = -surface.Size.Z / 2 + 2, surface.Size.Z / 2 - 2
		elseif id == "europa" then
			rx, zMin, zMax = 158, -153, 163
		elseif id == "titan" then
			rx, zMin, zMax = 161, -152, 158
		end
		local nw = Vector3.new(center.X - rx, 0, center.Z + zMin)
		local ne = Vector3.new(center.X + rx, 0, center.Z + zMin)
		local se = Vector3.new(center.X + rx, 0, center.Z + zMax)
		local sw = Vector3.new(center.X - rx, 0, center.Z + zMax)
		wall(nw, ne, fallY)
		wall(ne, se, fallY)
		wall(se, sw, fallY)
		wall(sw, nw, fallY)
	end
	border.Parent = world
	return fallY
end

return SurfaceLayout
