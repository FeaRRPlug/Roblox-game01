--!strict

local SurfaceLayout = {}

local EARTH_PATH_TOP = -15.96
local OUTPOST_ROAD_TOP = .215

function SurfaceLayout.cleanTerrain(world: Instance, id: string)
	local terrain = world:FindFirstChild(if id == "mars" then "Mars terrain models" else "Terrain")
	if not terrain then return end
	local seen: {[Instance]: {[string]: {Part | WedgePart}}} = {}
	for _, piece in terrain:GetDescendants() do
		if not (piece:IsA("Part") or piece:IsA("WedgePart")) or not piece.Anchored or not piece.Parent
			or #piece:GetChildren() > 0 or #piece:GetTags() > 0 or next(piece:GetAttributes()) then continue end
		if piece:IsA("WedgePart") and piece.Transparency == 1 and not piece.CastShadow
			and not (piece.CanCollide or piece.CanTouch or piece.CanQuery) then
			piece:Destroy()
			continue
		end
		local siblings = seen[piece.Parent]
		if not siblings then
			siblings = {}
			seen[piece.Parent] = siblings
		end
		-- Use the string only to narrow the candidates. Compare the exact transforms below.
		local key = piece.ClassName .. ":" .. piece.Name .. ":" .. tostring(piece.CFrame) .. ":" .. tostring(piece.Size)
		local matches = siblings[key]
		if not matches then
			matches = {}
			siblings[key] = matches
		end
		local duplicate = false
		for _, other in matches do
			if piece.CFrame == other.CFrame and piece.Size == other.Size
				and (not piece:IsA("Part") or (other:IsA("Part") and piece.Shape == other.Shape))
				and piece.Color == other.Color and piece.Material == other.Material and piece.MaterialVariant == other.MaterialVariant
				and piece.Transparency == other.Transparency and piece.Reflectance == other.Reflectance
				and piece.CastShadow == other.CastShadow and piece.CanCollide == other.CanCollide
				and piece.CanTouch == other.CanTouch and piece.CanQuery == other.CanQuery
				and piece.CollisionGroup == other.CollisionGroup and piece.CustomPhysicalProperties == other.CustomPhysicalProperties
				and piece.TopSurface == other.TopSurface and piece.BottomSurface == other.BottomSurface
				and piece.LeftSurface == other.LeftSurface and piece.RightSurface == other.RightSurface
				and piece.FrontSurface == other.FrontSurface and piece.BackSurface == other.BackSurface then
				duplicate = true
				break
			end
		end
		if duplicate then piece:Destroy() else table.insert(matches, piece) end
	end
end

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

local function setTop(slab: BasePart, height: number)
	local delta = height - (slab.Position.Y + slab.Size.Y / 2)
	slab.Size += Vector3.yAxis * delta
	slab.Position += Vector3.yAxis * (delta / 2)
end

local function ramp(slab: BasePart, start: Vector3, finish: Vector3, width: number)
	slab.Size = Vector3.new(width, slab.Size.Y, (finish - start).Magnitude)
	slab.CFrame = CFrame.lookAt((start + finish) / 2, finish) * CFrame.new(0, -slab.Size.Y / 2, 0)
end

local function landingEdge(deck: BasePart, start: Vector3, forward: Vector3, width: number): Vector3
	local toDeck = deck.Position - start
	local farSide = math.abs(toDeck:Dot(Vector3.yAxis:Cross(forward))) + width / 2
	local chord = math.sqrt(math.max(0, (deck.Size.Y / 2)^2 - farSide^2))
	local finish = start + forward * (toDeck:Dot(forward) - chord + .12)
	return Vector3.new(finish.X, deck.Position.Y + deck.Size.X / 2, finish.Z)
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
		local down = -right * math.sign(right.Y)
		wedge.CFrame = CFrame.fromMatrix((a + corner) / 2 + down * (depth / 2), right * side, up, back * side)
		wedge.Color = source.Color
		wedge.Material = source.Material
		wedge.MaterialVariant = source.MaterialVariant
		wedge.CastShadow = source.CastShadow
		wedge.Anchored = true
		wedge.CanCollide = source.CanCollide
		wedge.Parent = source.Parent
	end
end

local function fitCurve(route: Instance, name: string, depth: number, straight: {BasePart}?, height: number?)
	local slabs: {BasePart} = straight or {}
	for _, child in route:GetChildren() do
		if child:IsA("Part") and child.Name == name and child.CFrame.UpVector.Y > .999 then
			table.insert(slabs, child)
		end
	end
	if #slabs < 2 then return end
	local top = 0
	for _, slab in slabs do top += slab.Position.Y + slab.Size.Y / 2 end
	top = height or top / #slabs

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
		if route.Name == "South footpath" then
			-- The short S-bend has less than one full-width lane of inside radius.
			local taper = math.clamp(math.min((104 - join.Z) / 3, (join.Z - 90) / 3), 0, 1)
			seam *= 1 - .5 * taper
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
	if world:GetAttribute("SurfaceRoadsFitted") then return end
	if id == "earth" then
		local paths = world:FindFirstChild("Gate Roads and Footpaths")
		if paths then
			for _, route in paths:GetChildren() do
				fitCurve(route, "Footpath bed", .62, nil, EARTH_PATH_TOP)
			end
			local entrances = paths:FindFirstChild("Industrial Yard Entrances")
			local yards = world:FindFirstChild("IndustrialYards")
			for _, entry in {
				{path = "West storage approach", yard = "StorageYard", floor = "Archive floor", towardRoad = Vector3.xAxis, joinAt = -103},
				{path = "South workshop approach", yard = "ServiceBay", floor = "Maintenance apron", towardRoad = -Vector3.zAxis, joinAt = 49.77},
			} do
				local towardRoad = entry.towardRoad
				local approach = part(entrances and entrances:FindFirstChild(entry.path), "Footpath bed")
				local floor = part(yards and yards:FindFirstChild(entry.yard), entry.floor)
				if not approach or not floor then continue end
				local distance = math.abs(towardRoad:Dot(floor.Size)) / 2
				local start = if towardRoad.X ~= 0 then Vector3.new(entry.joinAt, EARTH_PATH_TOP, approach.Position.Z)
					else Vector3.new(approach.Position.X, EARTH_PATH_TOP, entry.joinAt)
				local edge = floor.Position + towardRoad * distance
				local finish = if towardRoad.X ~= 0 then Vector3.new(edge.X, edge.Y, start.Z)
					else Vector3.new(start.X, edge.Y, edge.Z)
				bed(approach, .28)
				ramp(approach, start, finish + Vector3.yAxis * (floor.Size.Y / 2), approach.Size.X)
			end
		end
		local route = world:FindFirstChild("PlayerRoute")
		local pad = part(route, "Pad approach")
		local press = part(route, "Press approach")
		if pad and press then
			bed(pad, .16)
			bed(press, .16)
		end
		world:SetAttribute("SurfaceRoadsFitted", true)
		return
	end

	if id == "mars" then
		local roads = world:FindFirstChild("Transport network")
		if not roads then return end
		for _, piece in roads:GetDescendants() do
			-- The triangles already share vertices. Deepen their foundations along
			-- the extrusion axis so their authored slopes and top seams stay put.
			if piece:IsA("WedgePart") and piece.Name == "Jointed asphalt deck" then
				local direction = math.sign(piece.CFrame.RightVector.Y)
				piece.Size += Vector3.new(.42, 0, 0)
				piece.CFrame *= CFrame.new(-direction * .21, 0, 0)
			end
		end
		local buildings = world:FindFirstChild("Interior buildings")
		local gallery = buildings and buildings:FindFirstChild("Sample gallery")
		local floor = part(gallery, "Museum slab")
		if floor then
			for _, child in gallery:GetChildren() do
				if child.Name == "Gallery approach" and child:IsA("Part") then child:Destroy() end
			end
			-- The authored 6.4-stud road ends .05 studs inside the gallery sill.
			local sill = floor.CFrame * Vector3.new(0, .265, floor.Size.Z / 2 - .05)
			local inside = floor.CFrame * Vector3.new(0, floor.Size.Y / 2, floor.Size.Z / 2 - 2)
			local threshold = Instance.new("Part")
			threshold.Name = "Gallery approach"
			threshold.Anchored = true
			threshold.Color = floor.Color
			threshold.Material = floor.Material
			threshold.Size = Vector3.new(6.4, .18, 1)
			ramp(threshold, sill, inside, 6.4)
			threshold.Parent = gallery
		end
		world:SetAttribute("SurfaceRoadsFitted", true)
		return
	end

	local roads = world:FindFirstChild("Roads and walkways")
	if not roads then return end
	for _, slab in roads:GetDescendants() do
		if slab:IsA("Part") and slab.Name == "Transit slab" and slab.CFrame.UpVector.Y > .999 then
			setTop(slab, OUTPOST_ROAD_TOP)
		end
	end
	local function joinBends(curveName: string, segmentName: string, straightNames: {string})
		local curve = roads:FindFirstChild(curveName)
		if not curve then return end
		local straight = {}
		for _, name in straightNames do
			local slab = part(roads:FindFirstChild(name), "Transit slab")
			if slab then table.insert(straight, slab) end
		end
		fitCurve(curve, segmentName, .56, straight, OUTPOST_ROAD_TOP)
	end
	if id == "venus" then
		joinBends("Loop bend", "Curved deck", {"North loop", "Survey loop", "West service lane", "East service lane"})
		for _, route in roads:GetChildren() do
			if route.Name == "Rover bay entry" or route.Name == "Cooling walk" then
				local slab = part(route, "Transit slab")
				if slab then
					extend(slab, Vector3.new(0, 0, .18))
					bed(slab, .22)
				end
			end
		end
	elseif id == "ceres" then
		joinBends("Curved link", "Curve", {"Hangar route", "Ore return", "South curve approach", "North curve approach"})
		local slab = part(roads:FindFirstChild("Communications walk"), "Transit slab")
		if slab then
			slab.Size += Vector3.new(0, 0, .22)
			bed(slab, .22)
		end
		local landmarks = world:FindFirstChild("Stations and landmarks")
		local platform = landmarks and landmarks:FindFirstChild("Ceres assembly platform")
		local landing = part(platform, "Bolted vacuum landing pad")
		local access = part(roads:FindFirstChild("Control access"), "Transit slab")
		if landing and access then
			local start = access.CFrame * Vector3.new(0, access.Size.Y / 2, access.Size.Z / 2)
			local finish = landingEdge(landing, start, access.CFrame.LookVector, access.Size.X)
			ramp(access, start, finish, access.Size.X)
			local step = part(platform, "Landing step")
			if step then step:Destroy() end
		end
	elseif id == "europa" then
		local landmarks = world:FindFirstChild("Stations and landmarks")
		for _, name in {"North gallery", "South transit span"} do
			local span = part(landmarks and landmarks:FindFirstChild(name), "Span")
			if span then
				setTop(span, OUTPOST_ROAD_TOP)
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
		local quay = part(roads:FindFirstChild("East quay"), "Transit slab")
		local landmarks = world:FindFirstChild("Stations and landmarks")
		local island = landmarks and landmarks:FindFirstChild("Titan launch island")
		local gangway = part(island, "Adjustable island gangway")
		local deck = part(island, "Raised offshore launch deck")
		if bottom and top and path and quay and island and gangway and deck then
			local forward = (top.Position - bottom.Position) * Vector3.new(1, 0, 1)
			if forward.Magnitude < 1 then return end
			forward = forward.Unit
			local lowerEdge = bottom.Position - forward * (bottom.Size.Z / 2)
			local startLeft = quay.CFrame * Vector3.new(-quay.Size.X / 2, quay.Size.Y / 2, quay.Size.Z / 2)
			local startRight = quay.CFrame * Vector3.new(quay.Size.X / 2, quay.Size.Y / 2, quay.Size.Z / 2)
			local pathEnd = Vector3.new(lowerEdge.X, startLeft.Y, lowerEdge.Z)
			local across = Vector3.yAxis:Cross(forward) * (bottom.Size.X / 2)
			triangle(path, startLeft, startRight, pathEnd + across, .46)
			triangle(path, startLeft, pathEnd + across, pathEnd - across, .46)
			path:Destroy()

			-- Land the full-width ramp inside the circular deck, including its corners.
			local finish = landingEdge(deck, pathEnd, forward, bottom.Size.X)
			ramp(gangway, pathEnd, finish, bottom.Size.X)
			if steps then steps:Destroy() end
			local side = -1
			for _, child in island:GetChildren() do
				if child:IsA("BasePart") and child.Name == "Dock approach rail" then
					child.Size = Vector3.new(child.Size.X, child.Size.Y, gangway.Size.Z)
					child.CFrame = gangway.CFrame * CFrame.new(side * (gangway.Size.X - child.Size.X) / 2, 1, 0)
					side = -side
				end
			end
		end
	end
	world:SetAttribute("SurfaceRoadsFitted", true)
end

function SurfaceLayout.protect(world: Instance, id: string, spawn: BasePart): number
	for _, child in world:GetChildren() do
		if child.Name == "Surface Boundary" and child:IsA("Folder") then child:Destroy() end
	end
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
