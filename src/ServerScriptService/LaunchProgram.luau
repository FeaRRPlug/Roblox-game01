local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RocketProgress = require(Shared:WaitForChild("RocketProgress"))

local LaunchProgram = {}

local function light(parent,name,color,range)
	local lamp=Instance.new("PointLight")
	lamp.Name=name
	lamp.Color=color
	lamp.Range=range
	lamp.Brightness=0
	lamp.Parent=parent
	return lamp
end

function LaunchProgram.new(station,rocket,gantry)
	local bridge=gantry:WaitForChild("Grated access bridge")
	local hinge=bridge.CFrame*CFrame.new(0,0,bridge.Size.Z/2)
	local parts={}
	for _,part in gantry:GetChildren() do
		if part==bridge or table.find({"Bridge rail","Bridge rail stanchion","Access bridge stringer"},part.Name) then
			table.insert(parts,{part=part,frame=hinge:ToObjectSpace(part.CFrame),collide=part.CanCollide})
		end
	end

	local function bridgeAngle(angle, deployed)
		local pivot=hinge*CFrame.Angles(angle,0,0)
		for _,entry in parts do
			entry.part.CFrame=pivot*entry.frame
			entry.part.CanCollide=deployed and entry.collide
		end
	end

	local stowed=math.rad(79)
	bridgeAngle(stowed,false)

	local airlock=rocket:WaitForChild("Upper"):WaitForChild("Crew Airlock")
	local power=light(airlock:WaitForChild("Diamond plate threshold"),"Cabin power",Color3.fromRGB(105,225,199),15)
	local lights={}
	for _,panel in airlock:GetChildren() do
		if panel.Name=="Door indicator channel" then
			table.insert(lights, panel)
		end
	end
	local exhaust=rocket:WaitForChild("Exhaust")
	local glow=light(exhaust,"Purge light",Color3.fromRGB(126,185,217),15)

	local function animate(seconds,frame)
		local start=workspace:GetServerTimeNow()
		while true do
			local progress=math.clamp((workspace:GetServerTimeNow()-start)/seconds,0,1)
			frame(progress)
			if progress>=1 then return end
			RunService.Heartbeat:Wait()
		end
	end

	local function powerPanels()
		for _,panel in lights do
			panel.Material=Enum.Material.Neon
			panel.Color=Color3.fromRGB(86,231,173)
		end
	end

	local function play(index, quickTest)
		local duration=RocketProgress.Milestones[index].duration*(if quickTest then .38 else 1)
		if index==1 then
			local source=Instance.new("Part")
			source.Name="Engine purge vapor"
			source.Size=Vector3.one
			source.Transparency=1
			source.CanCollide=false
			source.CanTouch=false
			source.CanQuery=false
			source.Anchored=true
			source.CFrame=exhaust.CFrame+Vector3.new(0,-.8,0)
			source.Parent=station
			local vapor=Instance.new("Smoke")
			vapor.Name="Purge vapor"
			vapor.Color=Color3.fromRGB(205,219,224)
			vapor.Opacity=.43
			vapor.Size=9
			vapor.RiseVelocity=9
			vapor.Parent=source
			animate(duration,function(t)
				glow.Brightness=2.2*math.sin(math.pi*t)
				if t>=.57 then vapor.Enabled=false end
			end)
			glow.Brightness=0
			task.delay(3,function() source:Destroy() end)
		elseif index==2 then
			animate(duration,function(t)
				local eased=t*t*(3-2*t)
				bridgeAngle(stowed*(1-eased),false)
			end)
			bridgeAngle(0,true)
		else
			powerPanels()
			animate(duration,function(t)
				power.Brightness=2.8*math.min(t*1.6,1)
			end)
		end
	end

	local function restore(index)
		if index>=2 then bridgeAngle(0,true) end
		if index>=3 then
			powerPanels()
			power.Brightness=2.8
		end
	end
	return {play=play,restore=restore,resetBridge=function() bridgeAngle(0,true) end}
end

return LaunchProgram
