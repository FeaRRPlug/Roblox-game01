local Rig=require(script.Parent:WaitForChild("FlightRig"))
local Visuals=require(script.Parent:WaitForChild("WorldVisuals"))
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
local pad
local Config=require(ReplicatedStorage.Shared:WaitForChild("VisualConfig"))
local FlightData=require(ReplicatedStorage.Shared:WaitForChild("FlightData"))
local GuiService=game:GetService("GuiService")
local skies=Config.Worlds
local function rgb(colors)
	return Color3.fromRGB(colors[1],colors[2],colors[3])
end
local source=ReplicatedStorage:WaitForChild("Mars Lander")
local player=Players.LocalPlayer

local gui=Ui.screen("MarsArrival",87)
gui.Enabled=false
local backdrop=Ui.backdrop(gui)
local approachView=Instance.new("ViewportFrame")
approachView.Name="Orbital approach"
approachView.BackgroundColor3=Color3.fromRGB(12,9,14)
approachView.Size=UDim2.fromScale(1,1)
approachView.Ambient=Color3.fromRGB(117,73,53)
approachView.LightColor=Color3.fromRGB(255,195,146)
approachView.LightDirection=Vector3.new(-.6,-.4,-1)
approachView.Parent=backdrop
local spaceCamera=Instance.new("Camera")
spaceCamera.Parent=approachView
approachView.CurrentCamera=spaceCamera
local planet=Instance.new("Part")
planet.Name="Mars"
planet.Shape=Enum.PartType.Ball
planet.Material=Enum.Material.Slate
planet.Color=Color3.fromRGB(189,95,60)
planet.Size=Vector3.one*224
planet.Anchored=true
planet.Parent=approachView
local limb=planet:Clone()
limb.Name="Atmospheric rim"
limb.Size=Vector3.one*227
limb.Material=Enum.Material.Neon
limb.Transparency=.76
limb.Parent=approachView
local stars=Instance.new("Model")
local random=Random.new(1407)
for i=1,46 do
	local star=Instance.new("Part")
	star.Size=Vector3.one*random:NextNumber(.11,.29)
	star.Anchored=true
	star.Material=Enum.Material.Neon
	star.Color=Color3.fromRGB(213,226,255)
	star.Position=Vector3.new(random:NextNumber(-100,100),random:NextNumber(2,52),-90)
	star.Parent=stars
end
stars.WorldPivot=CFrame.identity
stars.Parent=approachView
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
Ui.followSafeArea(telemetry,function(size)
	local portrait=size.X<size.Y
	telemetry.AnchorPoint=if portrait then Vector2.new(0,1) else Vector2.new(1,.5)
	telemetry.Position=if portrait then UDim2.new(0,12,1,-70) else UDim2.new(1,-12,.53,0)
end)
Ui.scaleWithViewport(telemetry,520,380)
local height=Ui.label(telemetry,9,6,188,38,"",{heading=true,size=16})
local velocity=Ui.label(telemetry,9,49,188,38,"",{heading=true,size=16,color=Ui.amber})
local reticle=UITheme.CreateIcon(gui,"target",26,UDim2.fromScale(.5,.5),UITheme.Colors.Mint)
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
skip.AnchorPoint=Vector2.new(1,1)
skip.Position=UDim2.new(1,-12,1,-14)
local surfaceLighting=Visuals.setWorld

local function selectMap(id)
	current=id
	local spot=cues:WaitForChild(id)
	pad=spot:WaitForChild("Landing Datum").Value
	local sky=skies[id]
	planet.Name=id
	planet.Color=rgb(sky.planet)
	limb.Color=rgb(sky.air)
	approachView.BackgroundColor3=rgb(sky.dusk):Lerp(Color3.new(),.89)
	approachView.Ambient=rgb(sky.air):Lerp(Color3.fromRGB(105,115,148),.65)
	approachView.LightColor=rgb(sky.air):Lerp(Color3.new(1,1,1),.42)
end

local function locationTitle()
	return I18n.t(if current=="mars" then "mars.title" else "world.name."..current)
end

local lander, ramp, rampHome, plumes
local start
local savedCamera
local transitioning
local touchdown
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
	gas.Texture=Config.Smoke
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
		local rate=if Visuals.quality==3 then 1 else .55
		j.gas.Rate=if Visuals.particles then math.floor(rate*burst*(if j.main then 84 else 76)+.5) else 0
		j.glow.Brightness=if Visuals.quality<2 then 0 elseif j.main then burst*1.25
			elseif Visuals.quality==3 then burst*.56 else 0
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
	lander.Parent=workspace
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
local ease=FlightData.ease

-- Keep the landing gear inside the frame in portrait without an extreme wide angle.
local function fitShot(camera,eye,target,width)
	local size=backdrop.AbsoluteSize
	local aspect=math.max(.4,size.X/math.max(1,size.Y))
	local fov=math.clamp(58/aspect,58,80)
	camera.FieldOfView=fov
	local scale=math.max(1,width/aspect*math.tan(math.rad(29))/math.tan(math.rad(fov*.5)))
	return target+(eye-target)*scale
end

remote.OnClientEvent:Connect(function(action,at,id,fast)
	if action=="begin" then
		touchdown=false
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
			lander.Parent=approachView
			thrust(0,Vector3.zero,0)
			for _,jet in plumes do jet.Transparency=.2 end
			tweenRamp(0)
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
	local t=math.clamp(workspace:GetServerTimeNow()-start,0,FlightData.LandingTime)
	local orbit=t<FlightData.OrbitEnd
	local reduced=GuiService.ReducedMotionEnabled or not UiSession.effects
	title.Text=locationTitle()
	subtitle.Text=I18n.t(if orbit then "arrival.far" elseif t<FlightData.PadView then "arrival.drop"
		elseif t<FlightData.Touchdown then "arrival.brake" elseif t<10.39 then "arrival.touch"
		elseif t<11.98 then "arrival.ramp" else "arrival.ready")
	telemetry.Visible=not orbit and t<FlightData.Touchdown
	cabinReadout.Visible=telemetry.Visible and t<FlightData.PadView and gui.AbsoluteSize.Y>430 and gui.AbsoluteSize.X>=gui.AbsoluteSize.Y
	approachView.Visible=orbit
	reticle.Visible=false
	local cut=ease(t,2.95,FlightData.OrbitEnd)*(1-ease(t,FlightData.OrbitEnd,3.43))
	shade.BackgroundTransparency=1-math.max(cut,ease(t,12.12,FlightData.LandingTime))
	if orbit then
		-- Use the same capsule and closed ramp in both shots. The horizon stays behind it.
		local p=if reduced then 1.65 else t
		local aim=Vector3.new(3.2-1.52*p,1.1-.6*p,0)
		local eye=fitShot(spaceCamera,Vector3.new(-13+4*p,2.1-1.42*p,19.5-.86*p),aim,1.27)
		spaceCamera.CFrame=CFrame.lookAt(eye,aim)
		planet.CFrame=spaceCamera.CFrame*CFrame.new(28-6*p,-127+5*p,-156)*CFrame.Angles(0,p*.12,0)
		limb.CFrame=planet.CFrame
		stars:PivotTo(spaceCamera.CFrame*CFrame.new(-2*p,0,0))
		lander:PivotTo(CFrame.Angles(-.49,-.7+.19*p,.93-.55*ease(p,.24,3.35))*CFrame.new(0,-5,0))
		return
	end
	local camera=enterCamera()
	if not camera then return end
	if lander.Parent~=workspace then lander.Parent=workspace end
	surfaceLighting(current)
	local altitude,descent,drift=FlightData.descent(t)
	local elapsed=math.max(0,t-FlightData.Touchdown)
	local settle=if reduced then 0 else math.sin(elapsed*18)*math.exp(-elapsed*7)
	local bank=if reduced then 0 else .31*drift-.047*math.sin(t*2.8)*(1-ease(t,6,9.1))
	-- In pad space +Z leads down the ramp, including the reversed Mars approach.
	local frame=pad*CFrame.Angles(0,math.pi,0)
	local offset=Vector3.new(-36*drift,altitude-.09*settle,-48*drift)
	local rotation=CFrame.Angles(-.3*drift,-.48*drift,bank)
	lander:PivotTo(frame*CFrame.new(offset)*rotation)
	local brake=ease(t,4.5,7.9)
	local power=(.57+.39*brake+(if reduced then 0 else .05*math.sin(25*t)))*(1-ease(t,9.24,9.73))
	local correction=(ease(t,4.35,4.85)-ease(t,5.25,5.92))-(ease(t,6.1,6.65)-ease(t,7.15,7.76))
	thrust(power,Vector3.new(correction,0,brake*(1-ease(t,7.6,8.35))),altitude)
	for _,jet in plumes do jet.Transparency=1-power*.93 end
	if not touchdown and t>=9.15 then
		touchdown=true
		if t<9.95 then Visuals.exhaust(pad.Position+Vector3.yAxis*.35,current) end
	end
	tweenRamp(ease(t,9.95,11.98))

	local from,target
	if t<FlightData.PadView then
		local u=FlightData.progress(t,FlightData.OrbitEnd,FlightData.PadView)
		-- Follow from above, facing the base so the player sees the route in.
		from=offset+Vector3.new(17+10*u,10+5*u,-12-12*u)
		target=offset+Vector3.new(4-4*u,4-5.2*u,2*u)
	else
		local u=ease(t,FlightData.PadView,FlightData.LandingTime)
		local angle=if reduced then .23 else .62-.52*u
		local distance=if reduced then 23 else 24-6*u
		from=Vector3.new(math.sin(angle)*distance,2.2+4.4*u+.09*settle,math.cos(angle)*distance)
		target=Vector3.new(.13*offset.X,4.2+1.85*(1-u)+.48*altitude+.1*settle,2.42*ease(t,9.7,FlightData.LandingTime))
	end
	from=fitShot(camera,from,target,if t<FlightData.PadView then 1.14 else .67)
	from=Vector3.new(from.X,math.max(2.2,from.Y),from.Z)
	target=frame:PointToWorldSpace(target)
	camera.CFrame=Rig.safeView(frame:PointToWorldSpace(from),target,{lander})
	camera.Focus=CFrame.new(target)
	if telemetry.Visible then
		height.Text=I18n.t("landing.altitude",math.round(altitude))
		velocity.Text=I18n.t("landing.speed",math.round(descent))
		for key,label in cabinLabels do label.Text=I18n.t("landing."..key) end
		local screenPoint,inView=camera:WorldToScreenPoint(pad.Position)
		reticle.Visible=inView and altitude>5
		if reticle.Visible then reticle.Position=UDim2.fromOffset(screenPoint.X,screenPoint.Y) end
	end
end)

return {}
