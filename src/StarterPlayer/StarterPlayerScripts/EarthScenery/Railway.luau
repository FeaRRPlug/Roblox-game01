local Parts = require(script.Parent.Parts)
local rgb = Color3.fromRGB
local steel, dark, rust = rgb(86,99,110),rgb(42,49,56),rgb(151,70,44)
local yellow = rgb(229,161,53)
local concrete = rgb(154,151,145)
local lining = rgb(32,34,41)
local amber = rgb(255,172,54)
local deckTop = 43.6

-- Trim the intersecting face of a tilted rock, keeping its opposite face fixed.
local function trimRock(rock, bounds, half)
	local relative = rock.CFrame:ToObjectSpace(bounds)
	local size = rock.Size
	local axes = {Vector3.xAxis, Vector3.yAxis, Vector3.zAxis}
	local corridor = {relative.XVector, relative.YVector, relative.ZVector}
	local function radius(axis)
		return (math.abs(axis.X)*size.X + math.abs(axis.Y)*size.Y + math.abs(axis.Z)*size.Z)/2
	end
	-- Project only the length of track alongside this rock onto its tilted faces.
	local along = corridor[1]
	local center = -relative.Position:Dot(along)
	local extent = radius(along)
	local first = math.max(-half.X,center-extent)
	local last = math.min(half.X,center+extent)
	if first >= last then return end
	local offset = relative.Position + along*((first+last)/2)
	half = Vector3.new((last-first)/2,half.Y,half.Z)
	local function reach(axis)
		return math.abs(axis:Dot(corridor[1]))*half.X
			+ math.abs(axis:Dot(corridor[2]))*half.Y
			+ math.abs(axis:Dot(corridor[3]))*half.Z
	end
	local function overlap(axis)
		return radius(axis) + reach(axis) - math.abs(axis:Dot(offset))
	end

	-- A ridge wedge rises toward +Z. Trim its extrusion only, preserving the peak.
	local wedge = rock.Name == "Slope"
	if wedge then
		local slope = Vector3.new(0,size.Z,-size.Y)
		if slope:Dot(offset) >= reach(slope) then return end
	end
	-- A separating face or edge means the two boxes already clear each other.
	local fraction, cut = 1, nil
	for _, axis in axes do
		local depth = overlap(axis)
		if depth <= 0 then return end
		local loss = depth/axis:Dot(size)
		local preserveHeight = rock.Name == "Basalt" and axis == Vector3.yAxis
		if loss < fraction and not preserveHeight and (not wedge or axis == Vector3.xAxis) then
			fraction = loss
			cut = axis*depth
		end
	end
	for _, normal in corridor do
		if overlap(normal) <= 0 then return end
		for _, axis in axes do
			local cross = axis:Cross(normal)
			if cross.Magnitude > .0001 and overlap(cross) <= 0 then return end
		end
	end
	if cut then
		local shift = if cut:Dot(offset) > 0 then -cut/2 else cut/2
		rock.Size = size-cut
		rock.CFrame *= CFrame.new(shift)
	end
end

local function clearTrack(parent, base)
	local span = base*CFrame.new(52,47.9,0)
	local west = base*CFrame.new(-110,49.75,0)
	local east = base*CFrame.new(214,49.75,0)
	for _, rock in parent:GetChildren() do
		if rock.Name == "Basalt" or rock.Name == "Strata" or rock.Name == "Slope" then
			trimRock(rock,west,Vector3.new(6,9.65,10.1))
			trimRock(rock,east,Vector3.new(6,9.65,10.1))
			trimRock(rock,span,Vector3.new(156,6.2,5.6))
		end
	end
end

local function track(s)
	-- Keep the underside on the truss and the rail heads at the existing chassis height.
	local sleeper = rgb(111,75,56)
	local rail = rgb(178,187,198)
	s.box("Rail deck",52,42.7,0,336,1.8,11,dark)
	for x=-114,218,4 do
		s.box("Sleeper",x,deckTop+.125,0,1.08,.25,8.6,sleeper,Enum.Material.Wood)
	end
	for _, z in {-2.65,2.65} do
		s.box("Rail",52,deckTop+.4125,z,336,.325,.46,rail)
	end
end

local function portal(parent, base, side)
	-- Local X follows the track. Both mouths use the same Y/Z cross-section.
	local face = 52+side*158
	local p = Parts.new(parent,base*CFrame.new(face,deckTop,0))
	local frameX = side*1.5
	local material = Enum.Material.Concrete
	p.box("Portal footing",side*3.75,-1.74,0,11.5,3.32,20,steel,material)
	for _, edge in {-1,1} do
		p.box("Jamb",frameX,6.2,edge*7.5,3,12.6,3,concrete,material)
		-- The tall end of a WedgePart faces local +Z.
		local inner = if edge>0 then CFrame.Angles(0,0,math.pi) else CFrame.Angles(math.pi,0,0)
		local outer = if edge>0 then CFrame.Angles(0,math.pi,0) else CFrame.identity
		p.box("Soffit",frameX,11.375,edge*4.875,3,2.25,2.25,concrete,material,inner,"WedgePart")
		p.box("Coping",frameX,14.75,edge*8.25,3,1.5,1.5,concrete,material,outer,"WedgePart")
		p.box("Tunnel wall",side*6.25,6.2,edge*7.6,6.5,12.6,3,lining,material)
	end
	p.box("Lintel",frameX,13.25,0,3,1.5,18,concrete,material)
	p.box("Crown",frameX,14.75,0,3,1.5,15,concrete,material)
	p.box("Tunnel roof",side*6.25,13.5,0,6.5,2,18.2,lining,material)
	p.box("Tunnel shadow",side*9.34,6.25,0,.24,12.5,12.3,rgb(5,6,10),Enum.Material.SmoothPlastic)

	if side<0 then
		p.box("Lamp housing",.35,14,0,.8,1.45,2.4,dark)
		p.box("Portal lamp",.8,14,0,.26,.88,1.74,amber,Enum.Material.Neon)
	else
		p.box("Signal stem",-.92,1.6,8,.4,3.4,.4,dark)
		p.box("Signal lamp",-.92,3.9,8,1.02,1.2,1.02,amber,Enum.Material.Neon)
		p.box("Signal cap",-.92,4.6,8,1.4,.22,1.4,dark)
	end
end

return function(parent, origin, ultra)
	local base = origin*CFrame.new(0,0,-307)
	local s = Parts.new(parent,base)
	clearTrack(parent,base)
	track(s)
	s.box("Bottom chord",52,33,4.6,336,1.3,1.5,rust)
	for i=0,27 do
		local x = -116+i*12
		s.beam(x,if i%2==0 then 42 else 33,4.6,x+12,if i%2==0 then 33 else 42,4.6,1.28,rust)
	end
	for _, x in {-116,-41,35,106,177,220} do
		s.box("Pier",x,16,0,5,39,11,steel,Enum.Material.Concrete)
		s.box("Bearing",x,37,0,8,10,9,steel)
		s.box("Plinth",x,3,0,10,10,15,dark,Enum.Material.Concrete)
		if x > -116 and x < 220 then
			s.box("Signal pole",x,46,5,.45,5,.45,steel)
			s.box("Amber",x,49,5,1.1,1.4,1.1,yellow,Enum.Material.Neon)
		end
	end
	-- Both ends of the run are inside the rock, out of sight of the yard.
	for _, side in {-1,1} do
		local x = 52+side*220
		s.box("Abutment",x,31,0,105,82,63,steel,Enum.Material.Slate)
		s.box("Outcrop",x+side*9,33,20,69,105,38,rgb(75,84,94),Enum.Material.Rock,CFrame.Angles(0,0,-side*.22))
		s.box("Ledge",x-side*12,12,39,76,45,24,rgb(104,96,90),Enum.Material.Rock)
		portal(parent,base,side)
	end

	local train = Instance.new("Model")
	train.Name = "Freight"
	local start = base*CFrame.new(52,0,0)
	local car = Parts.new(train,start)
	for i=0,3 do
		local x = (i-1.5)*19
		car.box("Chassis",x,45,0,18.75,1.65,7.9,dark)
		car.box("Car",x,48,0,18,5,7.6,if i==3 then yellow elseif i==1 then steel else rust)
		if ultra then
			for dx=-6,6,3 do car.box("Rib",x+dx,48,3.8,.4,4.9,.37,dark) end
		end
	end
	car.box("Cab",32,52,0,8,3,7.5,yellow)
	car.box("Glass",32,52,3.8,6,1.86,.24,dark)
	car.box("Headlamp",37,48,3.8,1,1,1,rgb(255,215,146),Enum.Material.Neon)
	train.WorldPivot = start
	train.Parent = parent

	local distance = 0
	return function(dt)
		distance = (distance+dt*13)%660
		local x = if distance < 221 then distance else math.max(-220,distance-660)
		local camera = workspace.CurrentCamera
		if camera and (start.Position-camera.CFrame.Position):Dot(camera.CFrame.LookVector) > -210 then
			train:PivotTo(start*CFrame.new(x,0,0))
		end
	end
end
