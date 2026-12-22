-- Dress the three locked gates. The original leaves, latches, booth and lights stay in place.
local Parts = require(script.Parent.Parts)
local rgb, turn = Color3.fromRGB, CFrame.Angles
local neon = Enum.Material.Neon
local ink, steel, edge = rgb(34,42,52),rgb(72,88,103),rgb(148,162,165)
local cream, stop, mint = rgb(255,222,159),rgb(255,59,35),rgb(96,236,215)
local yellow, teal, orange = rgb(235,163,44),rgb(29,148,150),rgb(224,92,42)

local function truss(s, paint, detailed)
	for _, y in {18.4,22} do
		s.box("Chord",0,y,0,56,.74,3.8,paint)
	end
	for i=0,13 do
		local x = i*4-28
		s.beam(x,if i%2==0 then 22 else 18.4,1.35,x+4,if i%2==0 then 18.4 else 22,1.35,.53,paint)
	end
	if detailed then
		for _, x in {-25,25} do
			s.beam(x,12.5,1.4,x*.74,18.6,1.4,1,paint)
		end
		for x=-8,16,12 do s.box("Downlight",x,17.97,1.6,3,.26,.45,cream,neon) end
	end
end

local function cargo(s, detailed)
	truss(s,yellow,detailed)
	s.sign(0,20.2,2,23,4.4,"01   ГРУЗОВОЙ",yellow,ink)
	s.box("Trolley",-15,18,0,6,2.1,4.8,steel)
	for _, x in {-16.5,-13.5} do
		s.box("Cable",x,15.5,1,.21,4,.21,ink)
	end
	s.box("Hoist",-15,13.8,1,4.8,1.8,1.6,yellow)
	s.beam(-15,13,1,-15,11.4,1,.54,ink)
	s.beam(-15,11.4,1,-14,10.9,1,.54,ink)
	s.beam(-14,10.9,1,-13.35,12,1,.54,ink)
	if detailed then
		for x=-16,-14 do s.box("Warning",x,13.8,1.84,.5,1.7,.12,ink,nil,turn(0,0,-.45)) end
		for _, x in {-15,15} do
			s.box("Handrail",x,24.3,1.48,15,.2,.2,edge)
			for i=-2,2 do s.box("Stanchion",x+i*3.65,23.3,1.48,.2,2,.2,edge) end
		end
	end
end

local function weigh(s, detailed)
	s.box("Weighbridge",0,.14,12,18,.16,18.7,steel,Enum.Material.DiamondPlate)
	for _, side in {-1,1} do
		local x = side*17.65
		s.box("Deck edge",side*8.75,.26,12,.46,.18,18.7,teal)
		s.box("Sensor column",x,8,-1.7,3,16,3,steel)
		s.beam(x,15.5,-1.7,side*13.4,18.3,-1.7,1.8,teal)
		s.box("Scanner",side*12,18.3,-1.7,4,1.5,2.6,teal)
		s.box("Scan line",side*12,17.46,-.58,3,.28,.4,mint,neon)
		if detailed then
			for i=0,6 do s.box("Gauge",x,9+i,-.13,if i%3==0 then 2.4 else 1,.23,.2,cream) end
			for i=0,3 do s.box("Guide",side*8.75,.39,5+i*4.6,.5,.1,1,mint,neon) end
		end
	end
	-- Positioned ahead of the existing lamp bracket.
	s.cylinder("Scale housing",-25,22,3.8,12.6,3,ink,nil,"Z")
	s.cylinder("Scale rim",-25,22,5.4,11.7,.42,teal,nil,"Z")
	s.cylinder("Scale face",-25,22,5.66,10.6,.26,cream,Enum.Material.SmoothPlastic,"Z")
	for i=0,12 do
		local a = math.rad(-124+i*20.67)
		s.box("Tick",-25+4.46*math.sin(a),22+4.46*math.cos(a),5.87,.28,if i%3==0 then 1.32 else .72,.13,
			if i>9 then stop else ink,nil,turn(0,0,-a))
	end
	s.beam(-25,22,6,-28.3,23.7,6,.36,stop)
	s.cylinder("Pivot",-25,22,6,1,.56,ink,nil,"Z")
	s.box("Display mount",25,16.9,2.8,5,6.6,1.9,steel)
	s.sign(25,18.4,3.87,16,3.7,"02   ВЕСОВАЯ",teal,cream)
	s.sign(25,15.1,3.87,12,3,"00.00 т",ink,mint)
end

local function dispatch(s, detailed)
	truss(s,orange,detailed)
	s.box("Control room",12,22,0,20,7.6,8,ink)
	s.box("Control glazing",12,23,4.05,19,3.6,.28,cream,neon)
	s.box("Canopy",12,26,0,22,.86,9.5,orange)
	s.box("Catwalk",12,18.3,4,22,.52,5,steel,Enum.Material.DiamondPlate)
	for x=3,21,3 do s.box("Mullion",x,23,4.3,.34,4.6,.43,steel) end
	s.sign(-9,20.2,2,18,4.35,"СВЯЗЬ   03",ink,cream)
	s.box("Mast",17,31,0,.68,11,.68,edge)
	s.box("Beacon",17,36.8,0,.86,1,.86,stop,neon)
	s.beam(-11,21,0,-11,25,0,.91,steel)
	local dish = s.cylinder("Antenna",-11,26,0,7,1.26,edge,nil,"Z")
	dish.CFrame *= turn(0,.46,-.45)
	s.beam(-11,26,0,-13,28,4,.36,ink)
	s.box("Receiver",-13,28,4,1.2,.92,1,orange)
	if detailed then
		for y=29,35,3 do s.box("Aerial",17,y,0,39-y,.23,.3,edge) end
		s.box("Handrail",12,20.4,6.32,22,.21,.21,orange)
		for x=1,23,2.75 do s.box("Post",x,19.36,6.32,.19,2,.19,orange) end
	end
end

local function checkpoint(s, paint, detailed)
	for _, side in {-1,1} do
		local x = side*24.94
		s.box("Pylon",x,10.4,0,3.74,21,3.72,ink)
		s.box("Facing",x,12.45,1.93,2.82,15.6,.32,paint)
		s.box("Lamp bracket",x,20.9,1.36,4.3,.71,4.3,steel)
		s.box("Lamp arm",x,22.64,.95,.56,.58,2.4,steel)
		s.box("Stop signal",x,8.5,2.25,1.86,3.84,.67,ink)
		s.cylinder("Stop",x,9.25,2.68,1.21,.34,stop,neon,"Z")
		if detailed then
			s.cylinder("Go",x,7.75,2.68,1.21,.34,steel,nil,"Z")
			s.box("Footing",x,1.8,0,4.49,3.9,4.6,edge,Enum.Material.Concrete)
			s.box("Armor",side*12.6,1.32,.55,21.8,2,.24,steel,Enum.Material.DiamondPlate)
			s.box("Reflector",side*12.6,2.39,.7,21.8,.22,.14,paint)
			for i=-2,2 do
				s.box("Hazard",x+i*.67,2.1,2.36,.37,1.6,.13,ink,nil,turn(0,0,-.44))
			end
		end
	end
	s.box("Booth fascia",39.57,8.57,11.15,15.3,1,12.76,paint)
	s.box("Booth glazing",41.22,5.28,16.47,7.45,3.04,.17,cream,neon)
	for x=37.56,44.9,2.44 do s.box("Frame",x,5.28,16.62,.19,3.21,.22,ink) end
	if detailed then
		s.box("Air conditioner",43,9.96,10,5,1.8,3.4,edge)
		for y=9.5,10.5,.5 do s.box("Vent",43,y,11.74,4.3,.22,.11,ink) end
		s.box("Antenna",34,11.27,10,.23,5,.23,steel)
		s.box("Porch",39.57,7.66,17.14,14,.32,2.7,ink)
		for _, x in {33,46.1} do s.box("Trim",x,4.3,16.3,.46,7.8,.46,paint) end
	end
end

return function(parent, origin, detailed)
	for i, build in {cargo,weigh,dispatch} do
		local yaw = math.rad(-150-(i-1)*120)
		local base = origin * turn(0,yaw,0) * CFrame.new(0,0,-189.556)
		local s = Parts.new(parent,base)
		checkpoint(s,({yellow,teal,orange})[i],detailed)
		build(s,detailed)
	end
end
