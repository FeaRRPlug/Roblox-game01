local Parts = require(script.Parent.Parts)
local rgb = Color3.fromRGB
local neon, concrete = Enum.Material.Neon, Enum.Material.Concrete
local iron, dark, silver = rgb(85,99,111),rgb(41,49,60),rgb(163,173,173)
local rust, teal, ochre = rgb(162,76,51),rgb(43,142,146),rgb(217,150,50)
local glow, frost, red = rgb(255,131,44),rgb(109,224,220),rgb(255,61,34)

local function hall(s, x,z, w,h,d, color, trim, light)
	local front = z+d/2
	s.box("Mill",x,h/2,z,w,h,d,color,Enum.Material.CorrodedMetal)
	s.box("Roof",x,h,z,w+1.6,1.3,d+1.6,dark)
	s.box("Cornice",x,h-1.6,z,w+.6,1.5,d+.6,trim)
	s.box("Clerestory",x,h-5,front,w-2,3.8,.56,light,neon)
	s.box("Transom",x,h-5,front+.35,w,.48,.42,dark)
	for i=0,8 do s.box("Rib",x+(i/8-.5)*(w-1),h/2,front,.85,h,1.2,dark) end
	for _, side in {-1,1} do
		for i=-2,2 do
			s.box("Side window",x+side*w/2,h-5,z+i*d/5,.61,3,d/5-1,light,neon)
		end
	end
end

local function tower(s, x,z, width,h, paint)
	local a,b = x-width/2,x+width/2
	for _, u in {a,b} do
		for _, v in {z-width/2,z+width/2} do s.box("Column",u,h/2,v,1.25,h,1.25,paint) end
	end
	for i=1,4 do
		local y = h*i/4
		s.box("Platform",x,y,z,width+1,.8,width+1,dark)
		s.beam(a,y,z+width/2,b,y-h/4,z+width/2,1,paint)
		s.beam(b,y,z-width/2,b,y-h/4,z+width/2,1,paint)
	end
end

local function foundry(s, plume, ultra)
	for i, h in {82,103,68} do
		local x = -49+i*18
		s.cylinder("Chimney",x,h/2,-17,8,h,rust)
		for _, offset in {9,20} do s.cylinder("Stripe",x,h-offset,-17,8.35,5,rgb(218,203,174)) end
		for _, y in {h*.53,h-2} do s.cylinder("Service ring",x,y,-17,10,1.4,dark) end
		local rim = s.cylinder("Flue",x,h,-17,8.6,1.2,dark)
		s.box("Beacon",x,h+.91,-13,.95,1.5,.95,red,neon)
		plume(rim,rgb(161,147,138))
		if ultra then
			for _, dx in {-1,1} do s.box("Ladder",x+dx,(h+32)/2,-12.56,.3,h-32,.3,iron) end
			for y=33,h-1,3 do s.box("Rung",x,y,-12.41,2.4,.31,.32,silver) end
		end
	end
	hall(s,-21,3,52,30,30,rgb(120,63,51),rust,glow)
	tower(s,2,1,13,56,iron)
	s.box("Head house",2,62,1,16,12,16,rust)
	s.box("Cab windows",2,63,1,16.3,3,16.3,glow,neon)
	s.box("Cap",2,68,1,18,1,18,dark)
	for i, y in {32,35,38} do
		local z = 5+i*3
		s.cylinder("Exhaust",-43,(y+30)/2,z,1.75,y-29,silver)
		s.cylinder("Header",-22,y,z,1.76,43,if y==35 then rust else silver,nil,"X")
		s.cylinder("Return",-1,(y+30)/2,z,1.75,y-29,silver)
	end
	s.cylinder("Blast furnace",26,17,0,23,34,rust)
	s.cylinder("Throat",26,44,0,15,22,rust)
	for _, y in {12,23,34,46,55} do s.cylinder("Hoop",26,y,0,if y<=34 then 25 else 17,1.5,dark) end
	for _, side in {-1,1} do
		local x,u = 26+side*4,26+side*20
		s.cylinder("Duct",x,59,0,3.6,11,silver)
		s.beam(x,64,0,x+side*4,68,0,3.5,silver)
		s.cylinder("Return",x+side*8,68,0,3.6,9,silver,nil,"X")
		s.beam(u-side*4,68,0,u,64,0,3.5,silver)
		s.cylinder("Downcomer",u,32,0,3.6,65,silver)
	end
	s.box("Furnace bays",26,9,17,32,18,15,iron)
	-- The long axis of this mill points at the yard. Put its name on the end wall.
	for _, z in {12,22} do s.box("Sign post",41,21,z,.9,8,.9,dark) end
	s.sign(41.45,24,17,28,6,"ЛИТЕЙНАЯ",dark,glow,CFrame.Angles(0,math.pi/2,0))
	for z=12,22,5 do
		s.box("Kiln",42,7,z,.6,10,3.6,glow,neon)
	end
	for x=16,36,10 do
		s.box("Firebox",x,6,24.6,8,11,.6,dark)
		s.box("Embers",x,5.6,25,6,9,.35,glow,neon)
		for y=6,10,2 do s.box("Grate",x,y,25.3,7,.7,.5,dark) end
	end
end

local function thermal(s, plume)
	for _, spec in {{-21,-11,18,71},{16,-17,15,56}} do
		local x,z,r,h = table.unpack(spec)
		for i=0,7 do
			local a = i*math.pi/4
			s.beam(x+r*math.cos(a),0,z+r*math.sin(a),x+r*math.cos(a+.32),h*.15,z+r*math.sin(a+.32),2,iron)
		end
		-- Stepped concrete shells, narrowest just below the steam outlets.
		for i, radius in {1,.91,.83,.76,.70,.65,.63,.64,.68,.73} do
			s.cylinder("Cooling shell",x,h*(.14+.086*(i-.5)),z,2*r*radius,h*.086+.05,rgb(179,184,177),concrete)
		end
		s.cylinder("Base ring",x,h*.14,z,r*2.08,1.55,dark)
		s.cylinder("Band",x,h*.88,z,r*1.41,3.7,teal)
		local lip = s.cylinder("Outlet",x,h,z,r*1.53,1.5,dark)
		plume(lip,rgb(218,228,231))
		s.box("Beacon",x,h+1,z+r*.72,1,1.6,1,red,neon)
	end
	hall(s,-6,13,61,21,21,rgb(51,109,111),teal,frost)
	s.box("Turbine house",34,18,7,21,36,25,iron)
	for y=7,25,3 do s.box("Intake",34,y,19.65,16,1.3,1,dark) end
	s.box("Band",34,35,7,22,6,26,teal)
	s.sign(34,35,20.23,21,5.8,"ТЭЦ  02",dark,frost)
	for i=0,2 do
		local x,y = -47+i*8,27+i*3
		s.cylinder("Tank",x,9,3,7.6,18,iron)
		s.cylinder("Riser",x,y/2,3,2,y,silver)
		s.cylinder("Steam line",(x+26)/2,y,3,2,26-x,if i==1 then teal else silver,nil,"X")
		s.box("Vent",-16+i*16,6.6,23.7,12,10,.7,dark)
		for j=0,4 do s.box("Louver",-16+i*16,3+j*1.75,24.3,11,.76,.8,iron) end
	end
end

local function ore(s)
	hall(s,14,7,55,23,29,iron,ochre,glow)
	for x=-42,-12,15 do
		for _, side in {-1,1} do s.box("Silo legs",x+side*4,7,-9,2,14,6,dark) end
		s.cylinder("Bin",x,31,-9,14,40,silver)
		s.cylinder("Seal",x,47,-9,14.4,4,ochre)
		s.cylinder("Lid",x,51,-9,14.6,1.5,dark)
		s.cylinder("Hopper",x,10,-9,9,5,iron)
	end
	tower(s,26,4,14,48,ochre)
	s.box("Sorting room",26,54,4,20,12,18,iron)
	s.box("Glazing",26,56,4,20.4,3.5,18.4,glow,neon)
	s.box("Roof",26,60,4,22,1.4,20,dark)
	s.sign(12,11,22.17,33,7,"РУДА  03",ochre,dark)
	s.beam(-48,3,15,26,49,15,4.7,dark)
	s.beam(-48,6,17,26,52,17,1.1,ochre)
	for i=0,11 do
		local x,y = -48+i*6,3+i*6*46/74
		s.beam(x,y-1,17.5,x+6,y+6.6,17.5,.87,ochre)
	end
	tower(s,43,-17,8,67,ochre)
	for _, y in {67,71} do s.box("Jib",20,y,-17,76,1,3,ochre) end
	for i=0,11 do
		local x = -18+i*6.3
		s.beam(x,if i%2==0 then 67 else 71,-16,x+6.3,if i%2==0 then 71 else 67,-16,.9,ochre)
	end
	s.box("Counterweight",53,66,-17,10,7,6,iron)
	s.box("Cable",-9,58,-17,.45,18,.45,dark)
	s.box("Hook",-9,49,-17,3.2,4,2.4,ochre)
	s.box("Beacon",43,72,-17,1.2,2,1.2,red,neon)
end

return function(parent, origin, plume, ultra)
	for _, site in {{-170,-219,33,ore},{-261,76,165,thermal},{245,118,154,foundry}} do
		local x,z,yaw,build = table.unpack(site)
		local s = Parts.new(parent,origin*CFrame.new(x,0,z)*CFrame.Angles(0,math.rad(yaw),0))
		s.box("Mill foundation",0,-1.5,0,121,5,74,iron,concrete)
		build(s,plume,ultra)
	end
end
