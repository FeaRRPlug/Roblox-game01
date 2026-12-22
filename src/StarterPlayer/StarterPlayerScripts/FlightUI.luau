local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local Shared=ReplicatedStorage:WaitForChild("Shared")
local FlightData=require(Shared:WaitForChild("FlightData"))
local Route=require(Shared:WaitForChild("CampaignData"))
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local Rig=require(script.Parent:WaitForChild("FlightRig"))
local OrbitScene=require(script.Parent:WaitForChild("OrbitScene"))
local Flight={}

local gui=Ui.screen("LaunchCinematic",88)
gui.Enabled=false
local backdrop=Ui.backdrop(gui)
local back=Ui.frame(backdrop,0,0,1,1,Color3.fromRGB(9,12,19))
back.Size=UDim2.fromScale(1,1)
back.Visible=false
local sky=Ui.frame(back,0,0,1,1,Color3.fromRGB(11,15,27))
sky.Size=UDim2.fromScale(1,1)
local stars=Random.new(2595)
for i=1,81 do
	local star=Ui.frame(sky,0,0,if i%9==0 then 2 else 1,if i%9==0 then 2 else 1,
		if i%10==0 then Color3.fromRGB(225,201,158) else Color3.fromRGB(186,203,228))
	star.Position=UDim2.fromScale(stars:NextNumber(),stars:NextNumber())
	star.BackgroundTransparency=stars:NextNumber(.16,.76)
end

local function viewport(name,tint)
	local view=Instance.new("ViewportFrame")
	view.Name=name
	view.BackgroundTransparency=1
	view.Size=UDim2.fromScale(1,1)
	view.Ambient=tint
	view.LightColor=Color3.fromRGB(255,230,196)
	view.LightDirection=Vector3.new(-1,-.54,-1)
	view.Parent=back
	view.Visible=false
	return view
end
local orbitView=viewport("Earth",Color3.fromRGB(100,135,176))
local shade=Ui.frame(backdrop,0,0,1,1,Color3.fromRGB(8,10,15))
shade.Size=UDim2.fromScale(1,1)
shade.BackgroundTransparency=1
shade.ZIndex=10

local caption=UITheme.CreatePlate(gui,"FlightCaption",UDim2.fromOffset(306,65),
	UITheme.Template("16. Посадка (HUD)", "Телеметрия: Высота"))
caption.AnchorPoint=Vector2.new(.5,0)
caption.Position=UDim2.new(.5,0,0,10)
Ui.scaleWithViewport(caption,365,400)
local phaseLabel=Ui.label(caption,12,5,282,30,"",{center=true,heading=true,size=22})
local line=Ui.label(caption,12,34,282,20,"",{center=true,size=14,color=Ui.amber})
local skip=Ui.button(gui,0,0,150,44,"",{size=16,id="flight.skip"})
skip.AnchorPoint=Vector2.new(.5,1)
skip.Position=UDim2.new(.5,0,1,-14)

local state
local mode
local launchStation
local boards
local cabin
local crewSnapshot
local orbit
local shipTemplate,orientation,templateTier
local effect
local cameraSave
local phaseStarted=0
local skipped=false
local orbitShown=false
local revealCharacter
local finishLoading
local loadingTitle
local updateLoading

function Flight.showLoading(destination,landed)
	if not finishLoading then
		local _,title,status,progress,finish=Ui.loading("PlanetLoading",98,164)
		loadingTitle,updateLoading,finishLoading=title,progress,finish
		status.Text=I18n.t("save.loading")
		UiSession.set("planetLoading",true)
	end
	loadingTitle.Text=I18n.t(if destination then "flight."..destination else "flight.orbit")
	updateLoading(if landed then .85 else .35)
end

function Flight.finishLoading()
	if finishLoading then
		finishLoading()
		finishLoading,loadingTitle,updateLoading=nil,nil,nil
		UiSession.set("planetLoading",false)
	end
end

local function station()
	if not launchStation then
		local world=workspace:FindFirstChild("ScrapWorld")
		local stations=world and world:FindFirstChild("Stations")
		launchStation=stations and stations:FindFirstChild("LaunchStation")
	end
	return launchStation
end

local function captureCamera()
	local camera=workspace.CurrentCamera
	if not camera then return nil end
	if not cameraSave or cameraSave.camera~=camera then
		cameraSave={camera=camera,kind=camera.CameraType,frame=camera.CFrame,focus=camera.Focus,
			mode=camera.FieldOfViewMode,fov=camera.FieldOfView}
	end
	camera.CameraType=Enum.CameraType.Scriptable
	camera.FieldOfViewMode=Enum.FieldOfViewMode.Vertical
	return camera
end

local function releaseCamera()
	if cameraSave then
		local camera=cameraSave.camera
		camera.FieldOfViewMode=cameraSave.mode
		camera.FieldOfView=cameraSave.fov
		camera.Focus=cameraSave.focus
		camera.CFrame=cameraSave.frame
		camera.CameraType=cameraSave.kind
		cameraSave=nil
	end
end

local function flashTransition()
	if effect then effect:Cancel() end
	shade.BackgroundTransparency=.11
	effect=TweenService:Create(shade,TweenInfo.new(.3,Enum.EasingStyle.Quad),{BackgroundTransparency=1})
	effect:Play()
end

local function clearShot()
	if boards then
		Rig.clearBoard(boards)
		boards=nil
	end
	if cabin then
		cabin:Destroy()
		cabin=nil
	end
	if orbit then
		OrbitScene.destroy(orbit)
		orbit=nil
	end
	back.Visible=false
	orbitView.Visible=false
	sky.Visible=false
end

local function captureRocket()
	local site=station()
	local rocket=site and site:FindFirstChild("Rocket")
	if not rocket or templateTier==state.rocketTier then return end
	if shipTemplate then shipTemplate:Destroy() end
	shipTemplate=rocket:Clone()
	templateTier=state.rocketTier
	orientation=rocket:GetPivot().Rotation
	local airlock=shipTemplate:FindFirstChild("Crew Airlock",true)
	if airlock then airlock:WaitForChild("Pressure Hatch"):PivotTo(airlock:WaitForChild("Shut").CFrame) end
	for _,obj in shipTemplate:GetDescendants() do
		if obj:IsA("BaseScript") or obj:IsA("Fire") or obj:IsA("Smoke") then obj:Destroy() end
	end
end

local function refresh()
	skip.Text=I18n.t("flight.skip")
	skip.Visible=not state.launchSkipLocked
	phaseLabel.Text=I18n.t(if mode=="orbit" then "flight.orbit" elseif mode=="countdown" then "flight.cabin"
		elseif mode=="flying" then "flight.ascent" else "flight.boarding")
	if mode=="countdown" then
		line.Text=if state.countdown>0 then I18n.t("rocket.count",state.countdown) else I18n.t("flight.cabin.sealed")
	elseif mode=="orbit" and (state.launchReward or 0)>0 then
		line.Text=I18n.t("flight.reward",state.launchReward)
	else
		line.Text=I18n.t("rocket",if state then state.rocketTier or 1 else 1)
	end
	
end

local function changeMode(nextMode)
	if mode==nextMode then return end
	mode=nextMode
	phaseStarted=os.clock()
	gui.Enabled=true
	UiSession.show("flight")
	clearShot()
	if mode=="boarding" or mode=="countdown" then
		if not crewSnapshot then crewSnapshot=Rig.snapshot(state.flightCrew) end
	elseif crewSnapshot then
		Rig.clearSnapshot(crewSnapshot)
		crewSnapshot=nil
	end
	if mode~="orbit" and not revealCharacter then revealCharacter=Rig.hideLocalCharacter() end

	if mode=="boarding" then
		local site=station()
		captureRocket()
		if site then
			boards=Rig.board(site,crewSnapshot)
			local camera=captureCamera()
			if camera then
				camera.FieldOfView=55
				Rig.boardFrame(boards,0,camera)
			end
		end
	elseif mode=="countdown" then
		captureRocket()
		cabin=Rig.cabin(crewSnapshot)
		local camera=captureCamera()
		if camera then Rig.cabinFrame(camera,0,false) end
	elseif mode=="flying" then
		captureCamera()
	elseif mode=="orbit" then
		if revealCharacter then revealCharacter(); revealCharacter=nil end
		releaseCamera()
		back.Visible=true
		sky.Visible=true
		orbitView.Visible=true
		orbit=OrbitScene.new(orbitView,shipTemplate,orientation)
		OrbitScene.update(orbit,0)
	end
	flashTransition()
	refresh()
end

function Flight.openOrbit()
	if not UiSession.started or not state or state.biome~="earth" then return end
	if not (state.orbitCleared or (state.onFlightCrew and state.rocketPhase=="launched")) then return end
	changeMode("orbit")
end

local function evaluate()
	if not state or not UiSession.started or UiSession.modal=="marsFlight" or state.biome~="earth" then return end
	local phase=state.rocketPhase
	if phase=="launched" and state.onFlightCrew and not orbitShown then
		orbitShown=true
		if skipped then Flight.close() else Flight.openOrbit() end
	elseif state.onFlightCrew and (phase=="boarding" or phase=="countdown" or phase=="flying") then
		orbitShown=false
		if not skipped then changeMode(phase) end
	elseif not state.onFlightCrew and mode and mode~="orbit" then
		Flight.close()
	end
end

local travelRemote=ReplicatedStorage.Remotes:WaitForChild("MarsTravel")
ReplicatedStorage.Remotes:WaitForChild("CampaignAction").OnClientEvent:Connect(function(action)
	if action=="endOrbit" then Flight.close(); Flight.finishLoading() end
end)
function Flight.setState(nextState)
	state=nextState
	evaluate()
	if mode then refresh() end
end

local function stopShot()
	clearShot()
	if crewSnapshot then
		Rig.clearSnapshot(crewSnapshot)
		crewSnapshot=nil
	end
	if revealCharacter then revealCharacter(); revealCharacter=nil end
	releaseCamera()
	gui.Enabled=false
end

function Flight.close()
	mode=nil
	skipped=false
	stopShot()
	if UiSession.modal=="flight" then UiSession.show(nil) end
end

skip.Activated:Connect(function()
	if mode=="orbit" and (not state or not state.onFlightCrew) then Flight.close(); return end
	if not state or not state.onFlightCrew or state.launchSkipLocked or skipped then return end
	Flight.showLoading(if state.rocketTier==1 then Route.order[2] else nil)
	skipped=true
	stopShot()
	if UiSession.modal=="flight" then UiSession.show(nil) end
	travelRemote:FireServer("skip")
end)

I18n.Changed:Connect(function()
	if mode then refresh() end
end)
UiSession.Changed:Connect(function()
	if not mode then evaluate() end
end)

RunService.RenderStepped:Connect(function()
	if not mode or skipped then return end
	local elapsed=os.clock()-phaseStarted
	if mode=="boarding" or mode=="countdown" then
		local phaseTime=if state.flightPhaseAt then math.max(0,workspace:GetServerTimeNow()-state.flightPhaseAt) else elapsed
		if mode=="boarding" and boards then
			local camera=captureCamera()
			if camera then Rig.boardFrame(boards,math.min(FlightData.BoardingTime,phaseTime),camera) end
		elseif cabin then
			local camera=captureCamera()
			if camera then Rig.cabinFrame(camera,phaseTime,UiSession.effects) end
		end
	elseif mode=="flying" then
		local site=station()
		local rocket=site and site:FindFirstChild("Rocket")
		local camera=captureCamera()
		if rocket and camera then
			local center=rocket:GetPivot().Position
			local stretch=math.min(1,elapsed/3)
			local bob=if UiSession.effects then .12*math.sin(elapsed*69)*(1-stretch) else 0
			camera.FieldOfView=54+stretch*7
			local target=center+Vector3.new(0,4,0)
			camera.Focus=CFrame.new(target)
			camera.CFrame=Rig.safeView(center+Vector3.new(35+stretch*8,bob-13,41),target,{launchStation and launchStation:FindFirstChild("Rocket")})
		end
	elseif mode=="orbit" and orbit then
		OrbitScene.update(orbit,elapsed)
		if elapsed>7 then Flight.close() end
	end
end)

return Flight
