local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local land=require(Shared:WaitForChild("EarthLand"))

local OrbitScene={}
local ocean=Color3.fromRGB(29,91,157)
local palette={Color3.fromRGB(77,131,84),Color3.fromRGB(208,231,236),Color3.fromRGB(164,147,97)}
local radius=31

local function solid(parent,name,size,tint,frame,shape,material)
	local part=Instance.new("Part")
	part.Name=name
	part.Anchored=true
	part.CanCollide=false
	part.CanTouch=false
	part.CanQuery=false
	part.CastShadow=false
	part.Color=tint
	part.Size=size
	part.CFrame=frame
	part.Material=material or Enum.Material.SmoothPlastic
	if shape then part.Shape=shape end
	part.Parent=parent
	return part
end

local function makeEarth(world)
	local earth=Instance.new("Model")
	earth.Name="Earth"
	earth.Parent=world
	local ball=solid(earth,"Oceans",Vector3.one*(radius*2),ocean,CFrame.identity,Enum.PartType.Ball)
	earth.PrimaryPart=ball
	for _,row in land do
		local lat,steps,cells=row[1],row[2],row[3]
		local elevation=math.rad(lat)
		for index=1,#cells,2 do
			local cell=cells[index]
			local longitude=math.rad((cell+.5)*360/steps-180)
			local direction=Vector3.new(math.cos(longitude)*math.cos(elevation),math.sin(elevation),
				math.sin(longitude)*math.cos(elevation))
			local right=Vector3.new(-math.sin(longitude),0,math.cos(longitude))
			local longitudeWidth=2*radius*math.sin(math.pi/steps)*math.cos(elevation)
			local latitudeHeight=2*radius*math.sin(math.rad(2.5))
			local baseline=palette[cells[index+1]]
			local tone=.90+.10*((cell*13+steps*7)%7)/6
			local tint=Color3.new(baseline.R*tone,baseline.G*tone,baseline.B*tone)
			local frame=CFrame.fromMatrix(direction*(radius+.012),right, direction:Cross(right))
			solid(earth,"Land",Vector3.new(longitudeWidth*1.03,latitudeHeight*1.03,.22),tint,frame)
		end
	end
	local haze=solid(earth,"Atmosphere",Vector3.one*(radius*2+.85),Color3.fromRGB(101,173,235),
		CFrame.identity,Enum.PartType.Ball)
	haze.Transparency=.89
	return earth
end

local function fallbackShip()
	local ship=Instance.new("Model")
	ship.Name="Rocket"
	local steel=Color3.fromRGB(197,195,181)
	solid(ship,"Hull",Vector3.new(2.55,1.8,1.8),steel,CFrame.Angles(0,0,math.pi/2),Enum.PartType.Cylinder)
	solid(ship,"Nose",Vector3.new(1.48,1.10,1.10),steel,CFrame.new(0,1.54,0)*CFrame.Angles(0,0,math.pi/2),Enum.PartType.Cylinder)
	for _,side in {-1,1} do
		solid(ship,"Booster",Vector3.new(2.5,.57,.57),Color3.fromRGB(162,99,51),
			CFrame.new(side*1.03,-.33,0)*CFrame.Angles(0,0,math.pi/2),Enum.PartType.Cylinder)
	end
	return ship,CFrame.identity
end

function OrbitScene.new(view,rocketTemplate,orientation)
	local world=Instance.new("WorldModel")
	world.Parent=view
	local earth=makeEarth(world)
	local ship
	if rocketTemplate then
		ship=rocketTemplate:Clone()
		ship:ScaleTo(ship:GetScale()*.145)
	else
		ship,orientation=fallbackShip()
	end
	ship.Parent=world
	local camera=Instance.new("Camera")
	camera.FieldOfView=41
	camera.CFrame=CFrame.lookAt(Vector3.new(0,20,-136),Vector3.new(0,3,0))
	camera.Parent=view
	view.CurrentCamera=camera
	return {view=view,world=world,camera=camera,earth=earth,ship=ship,orientation=orientation or CFrame.identity}
end

function OrbitScene.update(scene,time)
	local size=scene.view.AbsoluteSize
	local aspect=if size.Y>0 then math.clamp(size.X/size.Y,.40,1) else 1
	if scene.aspect~=aspect then
		scene.aspect=aspect
		scene.camera.CFrame=CFrame.lookAt(Vector3.new(0,20/aspect,-136/aspect),Vector3.new(0,3,0))
	end
	local a=-.92+time*.34
	local c,s=math.cos(a),math.sin(a)
	local place=Vector3.new(51*c,16*s,51*s)
	local along=Vector3.new(-51*s,16*c,51*c).Unit
	local radial=place.Unit
	local right=along:Cross(radial).Unit
	local step=math.floor(time*8)
	if scene.earthStep~=step then
		scene.earthStep=step
		scene.earth:PivotTo(CFrame.Angles(0,step*.008,-.09))
	end
	scene.ship:PivotTo(CFrame.fromMatrix(place,right,along)*scene.orientation)
end

function OrbitScene.destroy(scene)
	scene.world:Destroy()
	scene.camera:Destroy()
end

return OrbitScene
