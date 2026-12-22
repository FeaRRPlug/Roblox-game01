local Parts = require(script.Parent.Parts)
local rgb = Color3.fromRGB
local steel, dark, rust = rgb(86,99,110),rgb(42,49,56),rgb(151,70,44)
local yellow = rgb(229,161,53)

return function(parent, origin, ultra)
	local base = origin*CFrame.new(0,0,-307)
	local s = Parts.new(parent,base)
	s.box("Rail deck",52,43,0,336,2.4,11,dark)
	s.box("Bottom chord",52,33,4.6,336,1.3,1.5,rust)
	for i=0,27 do
		local x = -116+i*12
		s.beam(x,if i%2==0 then 42 else 33,4.6,x+12,if i%2==0 then 33 else 42,4.6,1.28,rust)
	end
	for _, x in {-116,-41,35,106,177,220} do
		s.box("Pier",x,16,0,5,39,11,steel,Enum.Material.Concrete)
		s.box("Bearing",x,37,0,8,10,9,steel)
		s.box("Plinth",x,3,0,10,10,15,dark,Enum.Material.Concrete)
		s.box("Signal pole",x,46,5,.45,5,.45,steel)
		s.box("Amber",x,49,5,1.1,1.4,1.1,yellow,Enum.Material.Neon)
	end
	-- Both ends of the run are inside the rock, out of sight of the yard.
	for _, side in {-1,1} do
		local x = 52+side*220
		s.box("Abutment",x,31,0,105,82,63,steel,Enum.Material.Slate)
		s.box("Outcrop",x+side*9,33,20,69,105,38,rgb(75,84,94),Enum.Material.Rock,CFrame.Angles(0,0,-side*.22))
		s.box("Ledge",x-side*12,12,39,76,45,24,rgb(104,96,90),Enum.Material.Rock)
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
