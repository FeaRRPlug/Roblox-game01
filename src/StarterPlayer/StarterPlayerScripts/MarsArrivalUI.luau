local Rig=require(script.Parent:WaitForChild("FlightRig"))
local Lighting=game:GetService("Lighting")
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local Proximity=game:GetService("ProximityPromptService")

local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local Flight=require(script.Parent:WaitForChild("FlightUI"))
local Collection=require(script.Parent:WaitForChild("CollectionUI"))
local remote=ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("MarsTravel")
local stateRemote=ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("StateUpdate")
local cues=ReplicatedStorage:WaitForChild("Mars Camera Cues")
local current="mars"
local pad,look
local skies={
	earth={air={214,225,237},decay={155,173,192},tint={255,253,249},ambient={133,139,145},
		density=.13,haze=.35,glare=.08,clock=13.7,brightness=2.4,contrast=.06,saturation=-.04},
	mars={planet={189,95,60},air={237,151,108},decay={149,70,43},tint={255,221,193},ambient={158,118,100},
		density=.32,haze=1.7,glare=.15,clock=16.9,brightness=2.1,contrast=.07,saturation=.06},
	venus={planet={219,158,76},air={240,206,117},decay={161,119,50},tint={255,234,177},ambient={163,147,102},
		density=.46,haze=2.8,glare=.22,clock=14.9,brightness=1.75,contrast=.02,saturation=-.08},
	ceres={planet={155,156,177},air={188,196,219},decay={77,83,115},tint={231,234,255},ambient={121,122,146},
		density=.09,haze=.42,glare=.03,clock=15.8,brightness=2,contrast=.13,saturation=-.22},
	europa={planet={189,219,239},air={179,222,247},decay={76,133,179},tint={208,239,255},ambient={132,164,188},
		density=.22,haze=.95,glare=.16,clock=12.8,brightness=2.55,contrast=.08,saturation=-.10},
	titan={planet={222,159,82},air={207,164,128},decay={111,80,61},tint={255,225,190},ambient={131,112,102},
		density=.42,haze=3.0,glare=.05,clock=17.1,brightness=1.6,contrast=.03,saturation=-.18},
}
local function rgb(colors)
	return Color3.fromRGB(colors[1],colors[2],colors[3])
end
local source=ReplicatedStorage:WaitForChild("Mars Lander")
local player=Players.LocalPlayer

local gui=Ui.screen("MarsArrival",87)
gui.Enabled=false
local backdrop=Ui.backdrop(gui)
local approachView=Instance.new("ViewportFrame")
approachView.Name="Mars from Space"
approachView.BackgroundColor3=Color3.fromRGB(12,9,14)
approachView.Size=UDim2.fromScale(1,1)
approachView.Ambient=Color3.fromRGB(117,73,53)
approachView.LightColor=Color3.fromRGB(255,195,146)
approachView.LightDirection=Vector3.new(-.6,-.4,-1)
approachView.Parent=backdrop
local spaceCamera=Instance.new("Camera")
spaceCamera.FieldOfView=41
spaceCamera.Parent=approachView
approachView.CurrentCamera=spaceCamera
local planet=Instance.new("Part")
planet.Name="Mars"
planet.Shape=Enum.PartType.Ball
planet.Material=Enum.Material.Slate
planet.Color=Color3.fromRGB(189,95,60)
planet.Size=Vector3.one*74
planet.Anchored=true
planet.Parent=approachView
local tint=Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
if not tint then
	tint=Instance.new("ColorCorrectionEffect")
	tint.Name="Surface Color"
	tint.Parent=Lighting
end

local shade=Ui.frame(backdrop,0,0,1,1,Color3.fromRGB(12,9,12))
shade.Size=UDim2.fromScale(1,1)
shade.ZIndex=4
local card=UITheme.CreateWindow(gui,"ArrivalCaption",UDim2.fromOffset(353,74))
card.AnchorPoint=Vector2.new(.5,0)
card.Position=UDim2.new(.5,0,0,10)
card.ZIndex=5
Ui.scaleWithViewport(card,380,290)
local title=Ui.label(card,11,5,331,34,"",{center=true,heading=true,size=24})
local subtitle=Ui.label(card,11,38,331,28,"",{center=true,size=16,color=Ui.amber})
local landing=UITheme.Template("16. Посадка (HUD)")
local telemetry=Ui.plate(gui,0,0,206,96,landing["Телеметрия: Высота"])
telemetry.AnchorPoint=Vector2.new(1,.5)
telemetry.Position=UDim2.new(1,-12,.53,0)
Ui.scaleWithViewport(telemetry,520,380)
local height=Ui.label(telemetry,9,6,188,38,"",{heading=true,size=16})
local velocity=Ui.label(telemetry,9,49,188,38,"",{heading=true,size=16,color=Ui.amber})
local reticle=Ui.label(gui,0,0,66,54,"⊙",{heading=true,size=32,center=true,color=UITheme.Colors.Mint})
reticle.AnchorPoint=Vector2.new(.5,.5)
reticle.Position=UDim2.fromScale(.5,.53)
local cabinReadout=Ui.plate(gui,0,0,390,51,landing["Панель кабины"])
cabinReadout.AnchorPoint=Vector2.new(.5,1)
cabinReadout.Position=UDim2.new(.5,0,1,-66)
Ui.scaleWithViewport(cabinReadout,470,365)
local cabinLabels={}
for i,key in {"systems","site","stage"} do
	local cell=Ui.plate(cabinReadout,8+(i-1)*126,8,122,35)
	cell.InnerRim.UIStroke.Color=if i==2 then Ui.amber else UITheme.Colors.Mint
	cabinLabels[key]=Ui.label(cell,4,0,114,35,"",{heading=true,size=13,center=true})
end
local skip=Ui.button(gui,0,0,150,44,"",{size=16,id="arrival.skip"})
skip.AnchorPoint=Vector2.new(.5,1)
skip.Position=UDim2.new(.5,0,1,-14)
local atmosphere=Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Parent=Lighting
local activeLighting
local ventEffects={}
local function addVent(vent,id)
	if not vent:IsA("BasePart") or vent.Name~="Atmosphere Vent" or vent:FindFirstChild("Local steam") then return end
	local fx=Instance.new("ParticleEmitter")
	fx.Name="Local steam"
	fx.Texture="rbxasset://textures/particles/smoke_main.dds"
	fx.Color=ColorSequence.new(rgb(skies[id].air))
	fx.Lifetime=NumberRange.new(2.4,4.1)
	fx.Speed=NumberRange.new(1.7,3.8)
	fx.Rate=5
	fx.Acceleration=Vector3.new(.45,1.3,0)
	fx.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(1,4.3)})
	fx.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.44),NumberSequenceKeypoint.new(1,1)})
	fx.SpreadAngle=Vector2.new(13,24)
	fx.Parent=vent
	table.insert(ventEffects,fx)
end

local function setVents(id)
	for _,fx in ventEffects do fx:Destroy() end
	table.clear(ventEffects)
	local maps=workspace:FindFirstChild("Other Destinations")
	local area=maps and maps:FindFirstChild(id)
	if not area then return end
	for _,vent in area:GetChildren() do addVent(vent,id) end
end

workspace.DescendantAdded:Connect(function(vent)
	if vent.Name~="Atmosphere Vent" or not activeLighting then return end
	local maps=workspace:FindFirstChild("Other Destinations")
	if maps and vent.Parent==maps:FindFirstChild(activeLighting) then addVent(vent,activeLighting) end
end)

local function surfaceLighting(id)
	if activeLighting==id then return end
	activeLighting=id
	setVents(id)
	local sky=skies[id]
	tint.TintColor=rgb(sky.tint)
	tint.Contrast=sky.contrast
	tint.Saturation=sky.saturation
	tint.Brightness=0
	tint.Enabled=true
	Lighting.ClockTime=sky.clock
	Lighting.Brightness=sky.brightness
	Lighting.OutdoorAmbient=rgb(sky.ambient)
	Lighting.Ambient=Lighting.OutdoorAmbient:Lerp(Color3.new(),.4)
	Lighting.ColorShift_Top=Color3.new()
	Lighting.ColorShift_Bottom=Color3.new()
	atmosphere.Color=rgb(sky.air)
	atmosphere.Decay=rgb(sky.decay)
	atmosphere.Density=sky.density
	atmosphere.Haze=sky.haze
	atmosphere.Glare=sky.glare
end
surfaceLighting("earth")

local function selectMap(id)
	current=id
	local spot=cues:WaitForChild(id)
	pad=spot:WaitForChild("Landing Datum").Value
	look=spot:WaitForChild("Dome Look").Value
	planet.Color=rgb(skies[id].planet)
	approachView.LightColor=rgb(skies[id].air)
end

local function locationTitle()
	return I18n.t(if current=="mars" then "mars.title" else "world.name."..current)
end

local lander, ramp, rampHome, plumes
local start
local savedCamera
local transitioning
local revealCharacter
local surface=false

local jets={}
local function nozzle(base,where,direction,main)
	local a=Instance.new("Attachment")
	a.Name=if main then "Descent engine" else "Attitude jet"
	a.CFrame=CFrame.lookAt(where,where+direction,if main then Vector3.zAxis else Vector3.yAxis)
	a.Parent=base
	local gas=Instance.new("ParticleEmitter")
	gas.Name=if main then "Hot exhaust" else "Cold gas"
	gas.Texture="rbxasset://textures/particles/smoke_main.dds"
	gas.EmissionDirection=Enum.NormalId.Front
	gas.SpreadAngle=Vector2.new(if main then 7 else 11,if main then 7 else 11)
	gas.Lifetime=if main then NumberRange.new(.12,.22) else NumberRange.new(.09,.17)
	gas.Speed=if main then NumberRange.new(28,38) else NumberRange.new(20,31)
	gas.LightEmission=if main then .93 else .55
	gas.LightInfluence=0
	gas.Rotation=NumberRange.new(0,359)
	gas.RotSpeed=NumberRange.new(-95,95)
	gas.VelocityInheritance=.76
	gas.Size=NumberSequence.new(if main then .97 else .38,if main then 2.5 else 1.56)
	gas.Color=if main then ColorSequence.new(Color3.fromRGB(255,253,212),Color3.fromRGB(255,122,35))
		else ColorSequence.new(Color3.fromRGB(220,252,255),Color3.fromRGB(164,212,255))
	gas.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.1),NumberSequenceKeypoint.new(.52,.36),NumberSequenceKeypoint.new(1,1)})
	gas.Rate=0
	gas.Parent=a
	local glow=Instance.new("PointLight")
	glow.Color=if main then Color3.fromRGB(255,145,41) else Color3.fromRGB(155,226,255)
	glow.Range=if main then 10 else 4
	glow.Brightness=0
	glow.Parent=a
	table.insert(jets,{gas=gas,glow=glow,main=main,dir=direction})
end
local function installJets()
	jets={}
	local base=lander.PrimaryPart
	for _,p in plumes do
		local at=base.CFrame:PointToObjectSpace(p.Position)
		nozzle(base,at,Vector3.new(0,-1,0),true)
	end
	for i=0,3 do
		for _,s in {-1,1} do
			local a=i*math.pi/2+.25*s
			local dir=Vector3.new(math.sin(a),0,math.cos(a))
			nozzle(base,dir*4.18+Vector3.new(0,5.57,0),dir,false)
		end
	end
end
local function thrust(power,wind,altitude)
	for _,j in jets do
		local burst=if j.main then power else math.clamp(j.dir:Dot(wind),0,1)
		j.gas.Rate=math.floor(burst*(if j.main then 84 else 76)+.5)
		j.glow.Brightness=burst*(if j.main then 1.25 else .56)
		if j.main then
			local speed=math.clamp(altitude*4.5+3,4,36)
			j.gas.Speed=NumberRange.new(speed*.7,speed)
			j.gas.SpreadAngle=Vector2.new(8,8)*(1+4*math.max(0,1-altitude/3))
		end
	end
end

local function mount()
	if lander then return end
	lander=source:Clone()
	lander.Name="Local Expedition Lander"
	lander.Parent=workspace
	ramp={}
	plumes=lander:WaitForChild("jet"):GetChildren()
	installJets()
	for _,group in {"door1","door-1","ramp"} do
		for _,p in lander:WaitForChild(group):GetChildren() do
			table.insert(ramp,{p,lander:GetPivot():ToObjectSpace(p.CFrame),group})
		end
	end
end
local function tweenRamp(fraction)
	local pivot=CFrame.new(0,2.54,3.55)
	local angle=-1.93*(1-math.clamp((fraction-.33)/.67,0,1))
	local door=math.clamp(fraction/.42,0,1)*1.35
	for _,v in ramp do
		local dx=if v[3]=="door1" then door else -door
		local xform=if v[3]=="ramp" then pivot*CFrame.Angles(angle,0,0)*pivot:Inverse() else CFrame.new(dx,0,0)
		v[1].CFrame=lander:GetPivot()*xform*v[2]
	end
end
local function removeLander()
	if lander then lander:Destroy(); lander=nil; ramp=nil; plumes=nil; jets={} end
end
local function enterCamera()
	local camera=workspace.CurrentCamera
	if not camera then return nil end
	if not savedCamera then
		savedCamera={camera=camera,kind=camera.CameraType,frame=camera.CFrame,focus=camera.Focus,
			mode=camera.FieldOfViewMode,fov=camera.FieldOfView}
	end
	camera.CameraType=Enum.CameraType.Scriptable
	camera.FieldOfView=51
	return camera
end
local function restoreCamera()
	if not savedCamera then return end
	local camera=savedCamera.camera
	camera.CFrame=savedCamera.frame
	camera.Focus=savedCamera.focus
	camera.FieldOfViewMode=savedCamera.mode
	camera.FieldOfView=savedCamera.fov
	camera.CameraType=savedCamera.kind
	local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if savedCamera.kind==Enum.CameraType.Custom and humanoid then camera.CameraSubject=humanoid end
	savedCamera=nil
end
local function sceneFinish()
	start=nil
	transitioning=false
	gui.Enabled=false
	restoreCamera()
	if revealCharacter then revealCharacter(); revealCharacter=nil end
	surface=true
	surfaceLighting(current)
	if UiSession.modal=="marsFlight" then UiSession.show(nil) end
	mount()
	lander:PivotTo(pad*CFrame.Angles(0,math.pi,0))
	thrust(0,Vector3.zero,0)
	for _,jet in plumes do jet.Transparency=1 end
	tweenRamp(1)
end
local function showTransition()
	if transitioning then return end
	transitioning=true
	Flight.showLoading(current)
	gui.Enabled=false
	restoreCamera()
	if revealCharacter then revealCharacter(); revealCharacter=nil end
	if UiSession.modal=="marsFlight" then UiSession.show(nil) end
end
skip.Activated:Connect(function()
	if not start or transitioning then return end
	showTransition()
	remote:FireServer("skip")
end)
local function ease(t,a,b)
	local x=math.clamp((t-a)/(b-a),0,1)
	return x*x*(3-2*x)
end

remote.OnClientEvent:Connect(function(action,at,id,fast)
	if action=="begin" then
		if not fast then UiSession.show("marsFlight") end
		Flight.close()
		selectMap(id or "mars")
		start=at
		skip.Visible=true
		skip.Text=I18n.t("flight.skip")
		surface=false
		if fast then
			showTransition()
		else
			revealCharacter=Rig.hideLocalCharacter()
			gui.Enabled=true
			mount()
		end
	elseif action=="skipping" and start then
		showTransition()
	elseif action=="landed" and start and id==current then
		local arrival=start
		local skipped=transitioning
		if skipped then
			Flight.showLoading(id,true)
			local ground=RaycastParams.new()
			ground.RespectCanCollide=true
			ground.FilterType=Enum.RaycastFilterType.Include
			while start==arrival do
				local maps=workspace:FindFirstChild("Other Destinations")
				local area=if id=="mars" then workspace:FindFirstChild("Mars Outpost") else maps and maps:FindFirstChild(id)
				local exit=area and area:FindFirstChild("Exterior Exit")
				local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if exit and root and not root.Anchored and (root.Position-exit.Position).Magnitude<96 then
					ground.FilterDescendantsInstances={area,workspace.Terrain}
					if workspace:Raycast(exit.Position+Vector3.yAxis*4,-Vector3.yAxis*20,ground) then break end
				end
				RunService.Heartbeat:Wait()
			end
			if start~=arrival then return end
		end
		sceneFinish()
		if skipped then Flight.finishLoading() end
	elseif action=="return" then
		if transitioning then
			start=nil
			transitioning=false
			Flight.finishLoading()
		end
		surface=false
		if not start then removeLander(); surfaceLighting("earth") end
	end
end)

stateRemote.OnClientEvent:Connect(function(state)
	if start then return end
	local sky=skies[state.biome]
	if sky and sky.planet and (not surface or current~=state.biome) then
		selectMap(state.biome)
		sceneFinish()
	elseif state.biome=="earth" and surface then
		surface=false
		surfaceLighting("earth")
		removeLander()
	end
end)

Proximity.PromptTriggered:Connect(function(prompt,who)
	local mars=workspace:FindFirstChild("Mars Outpost")
	if who~=player or not mars or not prompt:IsDescendantOf(mars) or not UiSession.started or UiSession.modal then return end
	if prompt.Name=="Mars Collection Prompt" then Collection.open()
	elseif prompt.Name=="Mars Drones Prompt" then UiSession.show("yardDrones") end
end)
I18n.Changed:Connect(function() title.Text=locationTitle() end)

-- The grapple has no collisions. Its movement is local to viewers near the quarry.
local grapple, home
local nextGrappleUpdate = 0
local function updateGrapple(now, camera)
	if now < nextGrappleUpdate then return end
	nextGrappleUpdate = now + .5
	if not grapple or not grapple:IsDescendantOf(workspace) then
		local outpost = workspace:FindFirstChild("Mars Outpost")
		local crane = outpost and outpost:FindFirstChild("Quarry crane")
		grapple = crane and crane:FindFirstChild("Swaying crane grapple")
		if not grapple then return end
		home = grapple:GetAttribute("RestFrame") or grapple.CFrame
	end
	local distance = (camera.CFrame.Position - home.Position).Magnitude
	if distance > 240 then return end
	nextGrappleUpdate = now + (if distance > 90 then .1 else 1/30)
	local sway = math.sin(now * .6)
	grapple.CFrame = (home + Vector3.new(.23 * sway, .48 * math.sin(now * .34), 0))
		* CFrame.Angles(0, 0, .14 * sway)
end

RunService.RenderStepped:Connect(function()
	if current=="mars" and (start or surface) and workspace.CurrentCamera then
		updateGrapple(workspace:GetServerTimeNow(),workspace.CurrentCamera)
	end
	if not start or transitioning then return end
	local t=math.clamp(workspace:GetServerTimeNow()-start,0,13)
	local at=pad.Position
	title.Text=if t<2.9 then locationTitle() else I18n.t("landing.title")
	telemetry.Visible=t>=2.9
	reticle.Visible=telemetry.Visible
	cabinReadout.Visible=telemetry.Visible
	subtitle.Text=I18n.t(if t<2.8 then "arrival.far" elseif t<9.5 then "arrival.drop" else "arrival.touch")
	approachView.Visible=t<2.9
	local blackout=math.max(ease(t,2.1,2.8)*(1-ease(t,2.96,3.55)),ease(t,11.65,12.6))
	shade.BackgroundTransparency=1-blackout
	if t<2.9 then
		spaceCamera.CFrame=CFrame.lookAt(Vector3.new(51-14*t,28,138-17*t),Vector3.new(0,2,0))
		return
	end
	local camera=enterCamera()
	if not camera then return end
	surfaceLighting(current)
	local function burst(a,b,c,d) return ease(t,a,b)-ease(t,c,d) end
	local drift=1-ease(t,3.0,9.3)
	local settle=1-ease(t,5.1,9.69)
	local altitude=95*settle-.095*math.sin(math.pi*ease(t,9.64,9.91))
	local sample=.05
	local descent=95*(ease(t+sample,5.1,9.69)-ease(t-sample,5.1,9.69))/(2*sample)
	height.Text=I18n.t("landing.altitude",math.max(0,math.round(altitude)))
	velocity.Text=I18n.t("landing.speed",math.max(0,math.round(descent)))
	for key,label in cabinLabels do label.Text=I18n.t("landing."..key) end
	local sway=4.2*burst(3.92,5.06,5.06,6.42)-2.4*burst(6.32,7.36,7.36,8.52)+.62*burst(8.55,9,9,9.47)
	local side=burst(4.62,4.78,5.15,5.43)-burst(5.77,5.94,6.33,6.65)-burst(7.05,7.24,7.54,7.79)+burst(8.03,8.17,8.46,8.72)+burst(8.76,8.87,9.05,9.13)-burst(9.26,9.33,9.42,9.55)
	local brake=burst(5.91,6.3,6.64,6.98)+burst(7.75,7.94,8.37,8.72)+.65*burst(8.98,9.12,9.24,9.39)
	local power=(.36+.49*ease(t,5.26,7.28)+.11*brake+.035*math.sin(48*t))*(1-ease(t,9.60,9.94))
	local position=at+Vector3.new(35*drift+sway,altitude,87*drift)
	local rotation=pad.Rotation*CFrame.Angles(-.16*drift+.067*brake,math.pi+.23*drift+.023*sway,.044*sway-.047*side)
	lander:PivotTo(CFrame.new(position)*rotation)
	thrust(power,rotation:VectorToObjectSpace(Vector3.new(side*1.25,0,-brake)),altitude)
	for _,jet in plumes do jet.Transparency=1-power*.93 end
	tweenRamp(ease(t,10.15,11.75))
	local from=position+Vector3.new(32-11*ease(t,3,9),-8+20*ease(t,5.4,8.8),40-11*ease(t,3,9))
	local target=position+Vector3.new(0,2.52+1.24*ease(t,8,10),0)
	from=from:Lerp(position+Vector3.new(13,8,21),ease(t,8,11.3))
	camera.CFrame=Rig.safeView(from,target,{lander})
	camera.Focus=CFrame.new(target)
	local screenPoint,inView=camera:WorldToScreenPoint(at)
	reticle.Visible=inView
	if inView then
		reticle.Position=UDim2.fromOffset(screenPoint.X,screenPoint.Y)
	end
end)

return {}
