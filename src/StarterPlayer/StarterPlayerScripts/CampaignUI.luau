local Rig=require(script.Parent:WaitForChild("FlightRig"))
local FlightData=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("FlightData"))
local Players=game:GetService("Players")
local Storage=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local Route=require(Storage:WaitForChild("Shared"):WaitForChild("CampaignData"))
local remote=Storage:WaitForChild("Remotes"):WaitForChild("CampaignAction")
local travel=Storage.Remotes:WaitForChild("MarsTravel")
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local RocketUI=require(script.Parent:WaitForChild("RocketUI"))
local FlightPanel=require(script.Parent:WaitForChild("FlightPanel"))
local Flight=require(script.Parent:WaitForChild("FlightUI"))
local Session=require(script.Parent:WaitForChild("UiSession"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local CampaignUI={}
local state,job,id,planet
local function tr(ru,en) return if I18n.code()=="ru" then ru else en end
local function title() return tr(planet.ship,planet.english) end
local function tint() return Color3.fromRGB(table.unpack(planet.tint)) end
local function root() return player.Character and player.Character:FindFirstChild("HumanoidRootPart") end
local function label(host,x,y,w,h,size,color)
	local text=Ui.label(host,x,y,w,h,"",{heading=true,size=size,color=color or Ui.ink,center=true})
	text.TextWrapped=true
	return text
end

local gui=Ui.screen("Expedition",53)
local box=Ui.modal(gui,"expedition",450,419)
local badge=Ui.label(box,23,14,370,23,"",{size=15})
local heading=Ui.label(box,22,44,406,35,"",{size=26,heading=true})
local status=Ui.label(box,22,87,406,24,"",{size=16,color=Ui.muted})
local bar=Ui.bar(box,22,119,406,8)
local panel=Ui.plate(box,22,146,406,122)
Ui.outline(panel)
local instruction=label(panel,10,8,386,47,17)
local clue=label(panel,8,56,390,56,26)
local location=label(box,18,274,414,33,15,Ui.amber)
local answers={}
for i=1,3 do
	local button=Ui.button(box,22+(i-1)*138,312,130,84,"",{size=22,heading=true,id="expedition.answer." .. i})
	answers[i]=button
	button.Activated:Connect(function()
		if job and button.Visible and button.Active then remote:FireServer(id,job.revision,i) end
	end)
end
local confirm=Ui.button(box,22,314,406,46,"",{size=18,heading=true,skin="orange",id="expedition.confirm"})
local hint=label(box,22,366,406,36,14,Ui.muted)
local descriptions={
	mars={"Выбери заполненный бак","Select the full tank"},
	venus={"Нажми на снежинку","Tap the snowflake"},
	ceres={"Выбери самый лёгкий груз","Pick the lightest load"},
	europa={"Нажми на льдинку","Tap the ice cube"},
	titan={"Нажми на подсвеченный символ","Tap the highlighted symbol"},
}
local signalIcons={}
for _,kind in {"square","triangle","circle"} do
	local icon=UITheme.CreateIcon(clue,kind,30,UDim2.fromScale(.5,.5),Ui.amber)
	icon.Visible=false
	signalIcons[kind]=icon
end
local iceSkin=UITheme.Template("34. Оттаивание")
local icePanel=Ui.modal(gui,"iceMenu",392,255)
local iceTitle=Ui.label(icePanel,16,8,325,32,"",{heading=true,size=24})
local iceRows={}
for i,name in {"Замёрзший образец","Вариант: Оттаять","Вариант: Отколоть"} do
	local row=Ui.plate(icePanel,16,55+(i-1)*46,360,38,iceSkin[name])
	iceRows[i]=Ui.label(row,10,0,340,38,"",{heading=i==1})
end
local take=Ui.button(icePanel,202,199,174,42,"",{size=16,skin="orange",striped=false,id="iceMenu.take",
	source=iceSkin["Кнопка: Оттаять"]["Поверхность"]})
local chip=Ui.button(icePanel,16,199,174,42,"",{size=16,id="iceMenu.chip"})
local iceIndex
local function chooseIce(key)
	if id=="europa" and Session.modal=="iceMenu" then remote:FireServer("ice",iceIndex,key) end
	Session.show(nil)
end
take.Activated:Connect(function() chooseIce("take") end)
chip.Activated:Connect(function() chooseIce("chip") end)
local pin=Instance.new("Part")
pin.Name="Local expedition waypoint"
pin.Transparency=1
pin.Size=Vector3.one
pin.CanTouch=false
pin.CanQuery=false
pin.CanCollide=false
pin.Anchored=true
pin.Parent=workspace
local marker=Instance.new("BillboardGui")
marker.Adornee=pin
marker.Size=UDim2.fromOffset(30,23)
marker.AlwaysOnTop=true
marker.ResetOnSpawn=false
marker.Enabled=false
marker.Parent=player:WaitForChild("PlayerGui")
local markerText
local arrow=UITheme.CreateIcon(marker,"play",16,UDim2.fromScale(.5,.5),Ui.amber)
arrow.Rotation=90
local retryUntil=0
local near=false
local tracked=true
local navigation=Ui.modal(gui,"stationNavigation",406,304)
local navTitle=Ui.label(navigation,17,7,341,34,"",{heading=true,size=22})
local navSource=UITheme.Template("33. Навигация к станции")
local navRows={}
for i,name in {"Цель","Дистанция","Статус метки"} do
	local row=Ui.plate(navigation,16,57+(i-1)*45,374,37,navSource[name])
	navRows[i]=Ui.label(row,10,0,354,37,"",{heading=i==1,color=if i==2 then Ui.amber else Ui.ink})
end
local noPath=Ui.button(navigation,16,205,177,44,"",{id="stationNavigation.hide"})
local showPath=Ui.button(navigation,205,205,185,44,"",{skin="orange",striped=false,id="stationNavigation.show",
	source=navSource["Кнопка: Показать путь"]["Поверхность"]})
local towLink=Ui.button(navigation,16,255,374,35,"",{id="stationNavigation.towing"})
local towing=Ui.modal(gui,"towing",406,269)
local towTitle=Ui.label(towing,17,7,341,34,"",{heading=true,size=23})
local towSource=UITheme.Template("35. Буксировка")
local towRows={}
for i,name in {"Статус контейнера","Шаг 1","Шаг 2"} do
	local row=Ui.plate(towing,16,57+(i-1)*45,374,37,towSource[name])
	towRows[i]=Ui.label(row,10,0,354,37,"",{heading=i==1,color=if i==1 then Ui.amber else Ui.ink})
end
local towClose=Ui.button(towing,16,205,177,44,"",{id="towing.back"})
local towTrack=Ui.button(towing,205,205,185,44,"",{skin="orange",striped=false,id="towing.track",
	source=towSource["Кнопка: Отследить"]["Поверхность"]})
local followTow=false
noPath.Activated:Connect(function() tracked=false; Session.show(nil) end)
showPath.Activated:Connect(function() tracked=true; followTow=false; Session.show(nil) end)
towLink.Activated:Connect(function() Session.show("towing") end)
towClose.Activated:Connect(function() Session.show("stationNavigation") end)
towTrack.Activated:Connect(function() tracked=true; followTow=true; Session.show(nil) end)
function CampaignUI.bindWaypointLabel(text)
	markerText=text
	local click=Instance.new("TextButton")
	click.Name="OpenStationNavigation"
	click.Text=""
	click.BackgroundTransparency=1
	click.Size=UDim2.fromScale(1,1)
	click.Parent=text.Parent
	UITheme.RegisterElement(click.Name,click)
	click.Activated:Connect(function() Session.show("stationNavigation") end)
end

local function refresh()
	local part=root()
	if not planet or not job or not job.price or not part then
		marker.Enabled=false
		if markerText then markerText.Parent.Visible=false end
		return
	end
	local done=job.built>=job.price
	local useConsole=done or job.signalActive
	local target=if useConsole then job.pad else job.press
	local tag=if useConsole then tr("Пульт","Console") else tr("Пресс","Press")
	if not useConsole and id~="mars" then
		local maps=workspace:FindFirstChild("Other Destinations")
		local area=maps and maps:FindFirstChild(id)
		local special=area and (if state.holdingIce then area:FindFirstChild("Thaw Terminal") elseif state.towing then area:FindFirstChild("Tow Terminal") else nil)
		if special and state.load<(state.unitsPerBlock or 10) then
			target=special.Position
			tag=if state.holdingIce then tr("Оттаивание","Thaw") else tr("Грузовой терминал","Cargo terminal")
		elseif state.load<(state.unitsPerBlock or 10) then
			local stock=area and area:FindFirstChild("Loose Expedition Salvage")
			local best,dist=nil,math.huge
			if stock then
				for _,item in stock:GetChildren() do
					if not item:IsA("Model") or not item.PrimaryPart then continue end
					local pos=item.PrimaryPart.Position
					local d=(part.Position-pos).Magnitude
					if d<dist then best,dist=pos,d end
				end
			end
			local spot=best or state.waypoint
			if spot then target=spot;tag=tr("Лом","Scrap") end
		end
	end
	if followTow and id=="ceres" then
		local destinations=workspace:FindFirstChild("Other Destinations")
		local area=destinations and destinations:FindFirstChild("ceres")
		local terminal=area and area:FindFirstChild("Tow Terminal")
		local container=area and area:FindFirstChild("Live Tow Container")
		if state.towing and terminal then
			target=terminal.Position
			tag=tr("Грузовой терминал","Cargo terminal")
		elseif container then
			target=container:GetPivot().Position
			tag=tr("Контейнер","Container")
		end
	end
	local distance=(target-part.Position).Magnitude
	if Session.modal=="stationNavigation" then
		navTitle.Text=tr("Навигация к станции","Station navigation")
		navRows[1].Text=tag
		navRows[2].Text=tr("До цели · %d студов","Distance · %d studs"):format(math.ceil(distance))
		navRows[3].Text=if tracked then tr("Метка активна","Waypoint active") else tr("Метка скрыта","Waypoint hidden")
		noPath.Text=tr("Снять метку","Hide waypoint")
		towLink.Text=tr("Буксировка","Towing")
		towLink.Visible=id=="ceres"
		showPath.Text=tr("Показать путь","Show route")
	elseif Session.modal=="towing" then
		towTitle.Text=tr("Буксировка","Towing")
		towRows[1].Text=if state.towing then tr("Контейнер закреплён","Container attached") else tr("Контейнер не закреплён","Container detached")
		towRows[2].Text=tr("1  Подойди к контейнеру","1  Approach the container")
		towRows[3].Text=tr("2  Доставь к терминалу","2  Deliver it to the terminal")
		towClose.Text=I18n.t("ui.close")
		towTrack.Text=tr("Отследить","Track")
	elseif Session.modal=="iceMenu" then
		iceTitle.Text=tr("Оттаивание","Thawing")
		iceRows[1].Text=tr("Замёрзший образец · Европа","Frozen specimen · Europa")
		iceRows[2].Text=tr("Доставить образец в камеру оттаивания","Carry the specimen to the thaw chamber")
		iceRows[3].Text=tr("Отколоть лом на месте","Chip off scrap on site")
		take.Text=tr("Взять образец","Take specimen")
		chip.Text=tr("Отколоть","Chip off")
	end
	near=useConsole and (job.pad-part.Position).Magnitude<=11
	local showMarker=tracked and Session.started and (not Session.modal or Session.modal=="rocket")
		and distance>(if tag==tr("Лом","Scrap") then 4 else 6) and not job.busy
	marker.Enabled=showMarker
	local color=Ui.amber
	if markerText then
		markerText.Parent.Visible=showMarker
		if showMarker then
			markerText.Text=tag.."   ·   "..math.ceil(distance)
			markerText.TextColor3=tint()
		end
	end
	if showMarker then
		pin.Position=target+Vector3.new(0,5,0)
	end
	if Session.modal~="expedition" then return end
	local nextId=Route.order[Route.rank[id]+1]
	badge.TextColor3=color
	badge.Text=("%02d / 06    ·    %s    ->    %s"):format(Route.rank[id],I18n.t("flight."..id),
		if nextId then I18n.t("flight."..nextId) else tr("Дальний космос","Deep space"))
	heading.Text=tr("Ракета «"..title().."»","Rocket  /  "..title())
	status.Text=("%s   %d / %d    ·    %s"):format(tr("Сборка","Build"),job.built,job.price,
		if state.quickRocketTest then I18n.t("route.quick") else tr("Выход пресса x","Press output x")..planet.yield)
	bar.Size=UDim2.fromScale(job.built/job.price,1)
	clue.TextColor3=color
	local solving=job.puzzle~=nil and near and not job.busy
	for kind,icon in signalIcons do
		icon.Visible=solving and job.signalActive and job.puzzle.clue==kind
	end
	for i,button in answers do
		button.Visible=solving
		if solving then FlightPanel.symbol(button,job.puzzle.buttons[i],job.puzzle.lit==i,tr("кг","kg")) end
	end
	confirm.Visible=not solving
	hint.Visible=not solving
	local go=done and near and job.round>3 and not job.signalActive and not job.busy
	confirm.Active=not job.busy
	confirm.Interactable=confirm.Active
	if job.busy then
		instruction.Text=tr("Экипаж на старте","Launch underway")
		clue.Text=tr("Ожидай возврата","Stand by")
		confirm.Text=tr("Старт","Launch")
		location.Text=""
		hint.Text=""
	elseif solving then
		instruction.Text=if job.signalActive then tr("Выбери символ из принятого сигнала","Match the received symbol")
			else tr(table.unpack(descriptions[id]))
		clue.Text=if job.signalActive then "" else ("%d / 3"):format(job.round-1)
		location.Text=if os.clock()<retryUntil then tr("Ошибка. Попробуй ещё раз","Mismatch. Try again")
			elseif job.signalActive then tr("Фрагмент  ","Fragment  ")..(job.signals+1).." / 3"
			else tr("Проверка  ","Check  ")..job.round.." / 3"
	elseif go then
		instruction.Text=tr("Системы готовы. Соберите друзей у пульта.","Systems ready. Gather your crew at the console.")
		clue.Text=tr("Допуск к старту","Launch cleared")
		location.Text=tr("Проверки   3 / 3","Checks   3 / 3")
		confirm.Text=I18n.t("route.launch",if nextId then I18n.t("flight."..nextId) else tr("Эфир","Aether"))
		hint.Text=tr("Летят игроки в радиусе 24 студов от пульта.","Players within 24 studs of the console will fly.")
	else
		instruction.Text=if job.signalActive then tr("Подойди к пульту, чтобы принять фрагмент сигнала.","Go to the console to receive a signal fragment.")
			elseif done then tr("Ракета собрана. Подойди к пульту на площадке.","Rocket complete. Go to the launch console.")
			else tr("Собирай лом и сдавай его в местный пресс.","Collect salvage and use the local press.")
		clue.Text=if job.signalActive then tr("Фрагментов принято  ","Fragments received  ")..job.signals.." / 3"
			elseif done then tr("Предполётная проверка","Preflight check") else
			I18n.t("scrap.name."..planet.scrap[1]).."   ·   "..I18n.t("scrap.name."..planet.scrap[2])
		clue.TextSize=if done then 23 else 17
		location.Text=tag.."   ·   "..math.ceil(distance)
		confirm.Text=tr("Навигация к станции","Station navigation")
		hint.Text=if job.signals~=nil then tr("Фрагменты сигнала  ","Signal fragments  ")..job.signals.." / 3"
			else tr("Общая сборка для всех на этой базе.","The build is shared by this base's crew.")
	end
	if solving or go then clue.TextSize=24 end
end
confirm.Activated:Connect(function()
	if not job or job.busy then return end
	if near and job.round>3 and not job.signalActive then
		local world,revision=id,job.revision
		RocketUI.confirmLaunch(job.pad,function()
			local nextId=Route.order[Route.rank[world]+1]
			return I18n.t("flight."..world).."  ->  "..(if nextId then I18n.t("flight."..nextId) else tr("Дальний космос","Deep space"))
		end,"expedition",function()
			if id==world and job and job.revision==revision and not job.busy then remote:FireServer(world,revision,"launch") end
		end)
	else Session.show("stationNavigation") end
end)
function CampaignUI.receive(snapshot)
	local previous=id
	state=snapshot
	id=state.biome
	planet=Route.worlds[id]
	job=state.campaign
	if id~=previous then
		tracked=true
		followTow=false
		if Session.modal=="expedition" or Session.modal=="iceMenu" or Session.modal=="stationNavigation" or Session.modal=="towing" then Session.show(nil) end
	end
	refresh()
end
function CampaignUI.toggle()
	if planet then Session.toggle("expedition") end
end
Session.Changed:Connect(refresh)
I18n.Changed:Connect(refresh)

-- Render the launch only on the crew's devices. The server keeps an anchored,
-- reusable vehicle so a late arrival can still complete the same route.
local cinema=Ui.screen("DeepSpace",93)
cinema.Enabled=false
local black=Ui.frame(Ui.backdrop(cinema),0,0,1,1,Color3.fromRGB(4,9,20))
black.Size=UDim2.fromScale(1,1)
local stars=Random.new(1749)
for i=1,110 do
	local d=if i%8==0 then 2 else 1
	local star=Ui.frame(black,0,0,d,d,Color3.fromRGB(192,225,249))
	star.Position=UDim2.fromScale(stars:NextNumber(),stars:NextNumber())
	star.BackgroundTransparency=stars:NextNumber(.1,.75)
end
local radio=UITheme.CreateWindow(cinema,"Signal",UDim2.fromOffset(554,370),28)
black:GetPropertyChangedSignal("Visible"):Connect(function() radio.Visible=black.Visible end)
radio.AnchorPoint=Vector2.new(.5,.5)
radio.Position=UDim2.fromScale(.5,.5)
radio.Visible=black.Visible
Ui.scaleWithViewport(radio,575,408)
local channel=label(radio,10,5,534,25,15,Ui.amber)
local reveal=label(radio,12,35,530,47,24)
local signalFill=Ui.bar(radio,22,86,510,8)
local scope=Ui.plate(radio,18,106,518,104)
local trace={}
for j=1,71 do
	local bar=Ui.frame(scope,7+j*7,52,4,1,Color3.fromRGB(177,113,255))
	Ui.corner(bar,2)
	bar.AnchorPoint=Vector2.new(.5,.5)
	trace[j]=bar
end
local message=label(radio,14,216,526,76,19)
local finish=Ui.button(radio,122,310,310,47,"",{skin="orange",heading=true,size=18,striped=true,id="expedition.signal.finish",source=UITheme.Template("4. Сигнал из неизвестной системы","Кнопка: Завершить","Поверхность")})
local caption=label(cinema,0,0,498,52,24)
caption.AnchorPoint=Vector2.new(.5,1)
caption.Position=UDim2.new(.5,0,1,-64)
caption.TextStrokeTransparency=.22
Ui.scaleWithViewport(caption,516,325)
local skip=Ui.button(cinema,0,0,150,44,"",{size=16,id="expedition.skip"})
skip.AnchorPoint=Vector2.new(.5,1)
skip.Position=UDim2.new(.5,0,1,-14)
skip.Visible=false
local shot,signal
local function releaseBoarding(prior)
	if prior.board then Rig.clearBoard(prior.board);prior.board=nil end
	if prior.hatch and prior.hatch.Parent then prior.hatch:PivotTo(prior.shut) end
	if prior.set then prior.set:Destroy();prior.set=nil end
	if prior.nativeHatch then
		for _,p in prior.nativeHatch do if p.Parent then p.LocalTransparencyModifier=0 end end
		prior.nativeHatch=nil
	end
end
local function releaseCabin(prior)
	if prior.cabin then prior.cabin:Destroy();prior.cabin=nil end
	if prior.crew then Rig.clearSnapshot(prior.crew);prior.crew=nil end
end
local function restore()
	if shot then
		local prior=shot
		shot=nil
		releaseBoarding(prior)
		releaseCabin(prior)
		if prior.revealCharacter then prior.revealCharacter() end
		if prior.clone then prior.clone:Destroy() end
		for p,a in prior.hidden do if p.Parent then p.LocalTransparencyModifier=a end end
		local cam=prior.camera
		cam.CFrame=prior.frame
		cam.Focus=prior.focus
		cam.FieldOfViewMode=prior.mode
		cam.FieldOfView=prior.fov
		cam.CameraType=prior.kind
	end
	signal=nil
	cinema.Enabled=false
	if Session.modal=="campaignFlight" or Session.modal=="signal" then Session.show(nil) end
end
local function ascend(world,at,pos,ids,coop)
	restore()
	local cam=workspace.CurrentCamera
	if not cam then return end
	local region=if world=="mars" then workspace:FindFirstChild("Mars Outpost") else workspace:FindFirstChild("Other Destinations")
	if region and world~="mars" then region=region:FindFirstChild(world) end
	local vessel=region and region:FindFirstChild(if world=="mars" then "Mars expedition rocket" else "Orbiter",true)
	shot={camera=cam,mode=cam.FieldOfViewMode,frame=cam.CFrame,kind=cam.CameraType,focus=cam.Focus,fov=cam.FieldOfView,at=at,origin=pos,hidden={},world=world}
	shot.crew=Rig.snapshot(ids)
	shot.coop=coop
	local set=Storage:WaitForChild("Boarding Set"):WaitForChild(world):Clone()
	shot.set=set
	for _,p in set:GetDescendants() do
		if p:IsA("BasePart") then
			if p.Name=="Deck marker" or (p.Color.R>.68 and p.Color.G<.58 and p.Color.B<.43) then p.Color=tint() end
			p.CanTouch=false
			if p.Transparency<.6 then p.CanQuery=true end
		end
	end
	set.Parent=workspace
	local guide=set["Crew Boarding Gantry"]
	local door=set.Rocket.Upper["Crew Airlock"]
	shot.lift=guide["Crew Lift"]
	shot.low=guide["Lift Home"].CFrame
	shot.high=guide["Lift Dock"].CFrame
	shot.hatch=door["Pressure Hatch"]
	shot.shut=door.Shut.CFrame

	shot.board=Rig.board(set,shot.crew)
	shot.revealCharacter=Rig.hideLocalCharacter()
	shot.vessel=vessel
	if vessel and vessel.PrimaryPart then
		local clone=vessel:Clone()
		for _,p in clone:GetDescendants() do
			if p:IsA("BasePart") then p.CanCollide=false; p.CanTouch=false; p.CanQuery=false end
		end
		clone.Parent=workspace
		local hatch=clone:FindFirstChild("Crew Airlock",true)
		if hatch then
			shot.nativeHatch={}
			for _,p in hatch:GetDescendants() do
				if p:IsA("BasePart") then table.insert(shot.nativeHatch,p); p.LocalTransparencyModifier=1 end
			end
		end
		shot.clone=clone
		shot.home=clone:GetPivot()
		for _,p in vessel:GetDescendants() do
			if p:IsA("BasePart") then shot.hidden[p]=p.LocalTransparencyModifier; p.LocalTransparencyModifier=1 end
		end
		local nozzle=Instance.new("Attachment")
		nozzle.Parent=clone.PrimaryPart
		local fire=Instance.new("ParticleEmitter")
		fire.Texture="rbxasset://textures/particles/smoke_main.dds"
		fire.EmissionDirection=Enum.NormalId.Bottom
		fire.Speed=NumberRange.new(40,52)
		fire.Rate=85
		fire.Lifetime=NumberRange.new(.23,.43)
		fire.SpreadAngle=Vector2.new(8,8)
		fire.LightEmission=.92
		fire.Color=ColorSequence.new(Color3.fromRGB(255,235,184),tint())
		fire.Size=NumberSequence.new(5.3,.6)
		fire.Enabled=false
		shot.fire=fire
		fire.Parent=nozzle
	end
	cam.CameraType=Enum.CameraType.Scriptable
	cam.FieldOfView=54
	Session.show("campaignFlight")
	cinema.Enabled=true
	black.Visible=false
	caption.Visible=true
	skip.Text=I18n.t("flight.skip")
	skip.Visible=not coop
end
local function receiveSignal(at)
	restore()
	Session.show("signal")
	signal=at
	cinema.Enabled=true
	black.Visible=true
	caption.Visible=false
	skip.Visible=false
	channel.Text=tr("ЭФИР    /    ТИТАН     ·     КАНАЛ  07","AETHER    /    TITAN     ·     CHANNEL  07")
	reveal.Text=tr("Поиск несущей…","Searching for carrier…")
	message.Text=""
	finish.Text=tr("Вернуться на базу Титана","Return to Titan base")
	finish.Visible=false
	Flight.finishLoading()
end
finish.Activated:Connect(function() restore() end)
skip.Activated:Connect(function()
	if not shot or not skip.Visible then return end
	local destination=Route.order[Route.rank[shot.world]+1]
	Flight.showLoading(destination or shot.world)
	restore()
	travel:FireServer("skip")
end)
remote.OnClientEvent:Connect(function(action,world,at,pos,ids,coop)
	if action=="close" then restore(); Flight.finishLoading()
	elseif action=="open" and id==world and not shot and not signal then Session.show("expedition")
	elseif action=="retry" then retryUntil=os.clock()+1.3;refresh()
	elseif action=="ice" and id=="europa" and not shot then
		iceIndex=at
		Session.show("iceMenu")
	elseif action=="ascent" then ascend(world,at,pos,ids,coop)
	elseif action=="signal" then receiveSignal(at) end
end)
travel.OnClientEvent:Connect(function(action)
	if action=="begin" or action=="return" then restore() end
end)
local nextRefresh=0
Run.RenderStepped:Connect(function()
	local now=workspace:GetServerTimeNow()
	if now>=nextRefresh then nextRefresh=now+.2;refresh() end
	if shot then
		local t=math.max(0,now-shot.at)
		if t<FlightData.BoardingTime then
			local raise,swing=FlightData.boarding(t)
			shot.lift:PivotTo(shot.low:Lerp(shot.high,raise))
			shot.hatch:PivotTo(FlightData.hatchPose(shot.shut,swing))
			Rig.boardFrame(shot.board,t,shot.camera)
			caption.Text=title().."   /   "..tr("Посадка экипажа","Boarding")
			return
		end
		releaseBoarding(shot)
		t-=FlightData.BoardingTime
		local cabinTime=FlightData.CabinHoldTime
		if shot.coop then cabinTime+=FlightData.CoopCountdown end
		if t<cabinTime then
			if not shot.cabin then shot.cabin=Rig.cabin(shot.crew) end
			Rig.cabinFrame(shot.camera,t,false)
			caption.Text=if shot.coop and t>=FlightData.CabinHoldTime
				then I18n.t("rocket.count",math.ceil(cabinTime-t)) else tr("Кабина герметична","Cabin sealed")
			return
		end
		releaseCabin(shot)
		t-=cabinTime
		if shot.coop then t+=1.6; skip.Visible=true end
		if shot.fire then shot.fire.Enabled=t>1.3 end
		local y=math.max(0,t-1.6)^2*7.7
		local center=shot.origin+Vector3.new(0,16+y,0)
		local eye=center+Vector3.new(-48+2*t,5-t*5,37-2*t)
		if shot.world=="ceres" then
			eye=center+Vector3.new(-36+2*t,34+3*t,34-2*t)
		end
		shot.camera.FieldOfView=54
		shot.camera.CFrame=Rig.safeView(eye,center+Vector3.new(0,2,0),{shot.vessel,shot.clone})
		shot.camera.Focus=CFrame.new(center)
		if shot.clone then shot.clone:PivotTo(shot.home+Vector3.new(0,y,0)) end
		caption.Text=title().."    /    "..(if t<1.6 then tostring(math.ceil((1.6-t)*2)) else tr("Взлёт","Liftoff"))
		if t>6.05 then black.Visible=true; caption.Visible=false end
		if t>9 then restore() end
	elseif signal then
		local t=now-signal
		signalFill.Size=UDim2.fromScale(math.clamp(t/6.5,0,1),1)
		for j,b in trace do
			local p=j/#trace
			local k=math.sin(5.8*t-19*p)
			local intensity=if t<1.9 then .10 else math.abs(k)^5
			b.Size=UDim2.fromOffset(4,3+intensity*(26+52*math.abs(math.sin(j*1.3+t*11))))
			b.BackgroundTransparency=.1+.45*math.abs(k)
		end
		if t>1.9 then reveal.Text=tr("Сигнал из неизвестной системы","Signal from an unknown system") end
		if t>3.6 then message.Text=tr("«Мы слышали все шесть запусков.\nТеперь слушайте».","“We heard all six launches.\nNow listen.”") end
		if t>6.5 then
			channel.Text=tr("КОЛЛЕКЦИЯ    ·    ЗАПИСЬ СИГНАЛА ТИТАНА","COLLECTION    ·    TITAN SIGNAL RECORD")
			finish.Visible=true
		end
	end
end)
return CampaignUI
