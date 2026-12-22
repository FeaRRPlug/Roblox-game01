-- Сервер «МАГНИТА»: лом, пресс, площадка, монеты и дерево прокачки.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local IslandSessions = require(script.Parent:WaitForChild("IslandSessions"))
if IslandSessions.public then
	IslandSessions.startPublic()
	return
end

local templates=ServerStorage:FindFirstChild("WorldTemplates")
if not templates then
	templates=Instance.new("Folder")
	templates.Name="WorldTemplates"
	templates.Parent=ServerStorage
end
local function storeTemplate(region)
	-- Workspace takes precedence for places that still ship the maps there.
	local previous=templates:FindFirstChild(region.Name)
	if previous then previous:Destroy() end
	region.Archivable=true
	region.Parent=templates
end
local authoredMars=workspace:FindFirstChild("Mars Outpost")
if authoredMars then storeTemplate(authoredMars) end
local destinations=workspace:FindFirstChild("Other Destinations") or Instance.new("Folder")
destinations.Name="Other Destinations"
for _,region in destinations:GetChildren() do storeTemplate(region) end
destinations.Parent=workspace

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ScrapData = require(Shared:WaitForChild("ScrapData"))
local ScrapModel = require(Shared:WaitForChild("ScrapModel"))
local Pace=require(Shared:WaitForChild("BuildPace"))
local TreeData = require(Shared:WaitForChild("TreeData"))
local FlightData=require(Shared:WaitForChild("FlightData"))
local MagnetSkins=require(Shared:WaitForChild("MagnetSkins"))
local RocketProgress = require(Shared:WaitForChild("RocketProgress"))
local RebirthData = require(Shared:WaitForChild("RebirthData"))
local Yard = require(Shared:WaitForChild("YardActivities"))
local Profile = require(script.Parent:WaitForChild("RebirthProfile"))
local Rewards = require(script.Parent:WaitForChild("LoginRewards"))
local PassService = require(script.Parent:WaitForChild("PassService"))
local Catalog = require(Shared:WaitForChild("PassCatalog"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StateUpdate = Remotes:WaitForChild("StateUpdate")
local StateRequest = Remotes:WaitForChild("StateRequest")
local economyTick = Instance.new("RemoteEvent")
economyTick.Name = "EconomyTick"
economyTick.Parent = Remotes
local ImpulseRequest = Remotes:WaitForChild("ImpulseRequest")
local TreeRequest = Remotes:WaitForChild("TreeRequest")
local LaunchRequest = Remotes:WaitForChild("LaunchRequest")
local expeditionRequest=Remotes:WaitForChild("ExpeditionRequest")
local trialRemote=Remotes:WaitForChild("ProgramTrial")
local travelRemote=Remotes:WaitForChild("MarsTravel")
local refineryRemote=Remotes:WaitForChild("Refinery")
local RebirthShopRequest = Remotes:WaitForChild("RebirthShopRequest")
local YardRequest = Remotes:WaitForChild("YardRequest")
require(script.Parent:WaitForChild("LanguagePreferences")).Start()

local random = Random.new(os.clock() * 1000)
local Route=require(Shared:WaitForChild("CampaignData"))
local Campaign=require(script.Parent:WaitForChild("Campaign"))
local campaignRemote=Remotes:WaitForChild("CampaignAction")
local campaign
local states = {}
local scrapParts = {}
local occupied = {}
local lastCleared = {}
local fieldCount = 0
local relicLive={}
local earthProjects={}
local closingProfiles={}

local world = workspace:WaitForChild("ScrapWorld")
local loaded,sites={},{}
local maps,cleanedTerrain={},{}
local loadSurface,unloadSurface
local Outposts=require(script.Parent:WaitForChild("OtherDestinations"))
local SurfaceStations=require(script.Parent:WaitForChild("SurfaceStations"))
for _,id in FlightData.Destinations do
	maps[id]=templates:FindFirstChild(if id=="mars" then "Mars Outpost" else id)
	if maps[id] then
		maps[id].Archivable=true
	else
		warn("[Magnet] Missing world template: "..id)
	end
end
local marsSpawn,marsFallY,marsSort,marsSortPrompt,marsDrones,marsRefinery,marsScrapField,marsSpots
local SurfaceLayout=require(script.Parent:WaitForChild("SurfaceLayout"))
local earthSpawn=world:WaitForChild("PlayerRoute"):WaitForChild("Start")
local function configurePrompt(instance)
	if instance:IsA("ProximityPrompt") then
		instance.Style=Enum.ProximityPromptStyle.Custom
		instance.HoldDuration=0
		instance.Exclusivity=Enum.ProximityPromptExclusivity.OneGlobally
	end
end
workspace.DescendantAdded:Connect(configurePrompt)
for _, instance in workspace:GetDescendants() do configurePrompt(instance) end
SurfaceLayout.fitRoads(world,"earth")
local earthFallY=SurfaceLayout.protect(world,"earth",earthSpawn)
local marsPreview=RunService:IsStudio() and script.Parent:WaitForChild("MarsPreviewStart").Value
local Animation=require(script.Parent:WaitForChild("OutpostMotion"))
local previewSelection=script.Parent:FindFirstChild("OutpostPreviewStart")
local previewId=if RunService:IsStudio() and previewSelection and maps[previewSelection.Value] then previewSelection.Value
	elseif marsPreview and maps.mars then "mars" else "earth"
local earthRefinery
local marsCount=0
local stations = world:WaitForChild("Stations")
local yardActivities=world:WaitForChild("Yard Activities")
SurfaceStations.earth(world,yardActivities)
local contractPoint=yardActivities:WaitForChild("Contracts"):WaitForChild("Contract Desk")
local contractStations={earth={point=contractPoint,prompt=contractPoint:WaitForChild("Contract Desk Prompt")}}
local dronePoint=yardActivities:WaitForChild("Capsules"):WaitForChild("Drone Terminal")
local sortPoint=yardActivities:WaitForChild("Sorting Intake"):WaitForChild("Sorting Terminal")
local sortPrompt=sortPoint:WaitForChild("Sorting Terminal Prompt")
earthRefinery=Animation.refinery(yardActivities:WaitForChild("Sorting Intake"):WaitForChild("Material Recovery Unit"))
local pressStation=stations:WaitForChild("PressStation")
local depositPoint=pressStation:WaitForChild("DepositPoint")
local PressAnimation=require(script.Parent:WaitForChild("PressAnimation"))
local press=PressAnimation.new(pressStation)
local depositPrompt = depositPoint:WaitForChild("DepositPrompt")
local RocketStation = require(script.Parent:WaitForChild("RocketStation"))
local testSwitch=script.Parent:FindFirstChild("QuickRocketTest")
local quickTest=testSwitch~=nil and testSwitch.Value==true
local quickGoldenHour=RunService:IsStudio() and quickTest
pressStation:SetAttribute("QuickRocketTest",quickTest)
local launchModel=stations:WaitForChild("LaunchStation")
local station = RocketStation.new(launchModel,quickTest)
local activeTrial=0
local milestoneContributors = {}
local crewIds,crew={},{}
local skipFlight={}

local scrapField = Instance.new("Folder")
scrapField.Name = "LooseScrap"
scrapField.Parent = world
local spots = world:WaitForChild("ScrapSpawns"):GetChildren()
table.sort(spots, function(a, b)
	return a.Name < b.Name
end)

local function livingRoot(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return character:FindFirstChild("HumanoidRootPart")
	end
	return nil
end

local function isNearby(player, point, prompt)
	local root = livingRoot(player)
	local position = if point:IsA("Attachment") then point.WorldPosition else point.Position
	return root and (root.Position - position).Magnitude <= prompt.MaxActivationDistance + 1
end

local ProgramTrials=require(script.Parent:WaitForChild("ProgramTrials"))
local trials=ProgramTrials.new(launchModel:WaitForChild("Program Console"),trialRemote,function(player,point,prompt)
	local state=states[player]
	return state and state.initialized and state.profile.ready and not state.travelling and state.biome=="earth"
		and player.Parent==Players and isNearby(player,point,prompt)
end)

print("[Magnet] сервер запущен")

local function stateFor(player)
	local state = states[player]
	if not state then
		state = {
			coins = Config.Economy.StartCoins,
			load = 0,
			cargo={},
			workCarry={},
			lastContribution={},
			banked={},
			blocks = 0,
			mods = setmetatable({}, {__index = function() return 0 end}),
			passes={},
			purchased = { root = true },
			scouts={{},{}},
			lastImpulse = -math.huge,
			profile=Profile.new(player),
			biome=previewId,
			productionCarry=0,
			pressBlockCarry=0,
			lastShop=-math.huge,
			friends={},
			friendCount=0,
			findsSeen={},
			discoveryCandidates={},
		}
		states[player] = state
	end
	return state
end

local function droneBonus(state, stat)
	local drone = Yard.DroneById[Profile.activeDrone(state.profile)]
	if not drone or drone.stat ~= stat then return 0 end
	return drone.values[Yard.droneLevel(drone, state.profile.saved.owned)] or 0
end

local function radiusOf(state)
	return (Config.Magnet.BaseRadius + state.mods.radius)*(if state.passes.VIP then 1.2 else 1)
end

local function capacityOf(state)
	return math.floor(Config.Magnet.BaseCapacity*(1+state.mods.capacity)+.0001) + (if state.profile.saved.owned.cargo then 1 else 0)
		+ droneBonus(state, "capacity")
end

local function forceOf(state)
	return Config.Magnet.BaseForce*(1+state.mods.force)
end

local function incomeOf(state)
	local blocks = math.min(state.blocks, Config.Economy.IncomeBlockCap)
	local generator=if state.passes.Generator then math.min(blocks,25)*.5 else 0
	return Config.Economy.BlockIncome*(blocks*(1+state.mods.income)*(1+droneBonus(state,"income"))+generator)
		*(1+.1*state.friendCount)
end

local function impulseCooldown(state)
	return Config.Magnet.ImpulseCooldown*math.max(.25,1-state.mods.impulse)
end

local function applyNode(state,node)
	state.purchased[node.id]=true
	state.researchBought=true
	for stat,amount in node.effect do state.mods[stat]+=amount end
	if node.overload then state.overload=node.overload end
end

local function maxLuck(biome)
	local best = 0
	for _, state in pairs(states) do
		local luck = state.mods.luck + (if state.profile.saved.owned.luck then .05 else 0)
		if state.biome==biome then best=math.max(best,luck) end
	end
	return math.min(.30,best)
end

local CargoHolds=require(script.Parent:WaitForChild("CargoHolds"))
local refineryWeights={common=1,rare=1.5,gold=2.3,obsidian=3,diamond=3.7}
local function refineryQuote(state)
	local categories={steel=0,machines=0,alloys=0}
	local rating=0
	for _,lot in state.cargo do
		local category=if lot.rarity=="common" then "steel" elseif lot.rarity=="rare" then "machines" else "alloys"
		categories[category]+=lot.amount
		local value=refineryWeights[lot.rarity]*(if lot.rarity=="common" then 1 else 1+state.mods.smelting)
		rating+=lot.amount*value*(if lot.mars then 1.65 else 1)
	end
	categories.rate=.27*(1+droneBonus(state,"sort"))*(1+state.mods.dismantle)
		*(if state.passes.VIP then 1.5 else 1)*(if state.passes.Workshop then 2 else 1)
	categories.reward=math.floor(rating*categories.rate)
	return categories
end

local function scrapWaypoint(player,state)
	if not sites[state.biome] then return nil end
	local character=player.Character
	local root=character and character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local best,dist=nil,math.huge
	for _,entry in scrapParts do
		if entry.biome~=state.biome or not entry.root.Parent then continue end
		local d=(entry.root.Position-root.Position).Magnitude
		if d<dist then best,dist=entry.root.Position,d end
	end
	return best
end

local function sendState(player, message, messageArg, event)
	local state = states[player]
	if not state or player.Parent~=Players then return end
	local discoveries
	if state.profile.ready and #state.discoveryCandidates>0 then
		discoveries={}
		for _,id in state.discoveryCandidates do
			if not state.profile.knownOnLoad[id] then table.insert(discoveries,id) end
		end
		table.clear(state.discoveryCandidates)
	end
	local finished,route=Profile.flight(state.profile)
	local pickup,units,origin=state.lastPickup,state.pickupUnits,state.pickupOrigin
	state.lastPickup,state.pickupUnits,state.pickupOrigin=nil,nil,nil
	local drone=Profile.activeDrone(state.profile)
	local researchLevel = TreeData.droneLevel(state.purchased,state.passes.ResearchDrone)
	if not drone and state.profile.saved.owned.drone then researchLevel = math.max(1,researchLevel) end
	if player:GetAttribute("ResearchDroneLevel") ~= researchLevel then
		player:SetAttribute("ResearchDroneLevel",researchLevel)
	end
	local wing=state.mods.wing>0 and researchLevel>0
	if player:GetAttribute("WingDrone")~=wing then player:SetAttribute("WingDrone",wing) end
	if player:GetAttribute("DroneNavigation")~=state.mods.navigation then player:SetAttribute("DroneNavigation",state.mods.navigation) end
	if player:GetAttribute("YardDrone")~=drone then player:SetAttribute("YardDrone",drone) end
	local definition = Yard.DroneById[drone]
	local level = if definition then Yard.droneLevel(definition, state.profile.saved.owned) else 0
	if player:GetAttribute("YardDroneLevel") ~= level then player:SetAttribute("YardDroneLevel", level) end
	local now = os.clock()
	state.lastSync = now
	state.syncedProfile = state.profile.saved
	state.syncedReady = state.profile.ready
	state.syncedSaveStatus = state.profile.status
	state.syncedDay = Yard.day()
	state.syncedCoins = state.coins
	state.syncedCooldown = math.max(0, state.lastImpulse + impulseCooldown(state) - now)
	StateUpdate:FireClient(player, {
		yardContracts=Profile.yardContracts(state.profile,state.syncedDay).tasks,
		yardDrone=drone,
		yardDroneLevel=level,
		dailyStreak=state.rewards and state.rewards.streak,
		dailyReward=state.dailyReward,
		friendBonus=10*state.friendCount,
		tutorialSeen=Profile.tutorialSeen(state.profile),
		researchBought=state.researchBought==true,
		earthPressDone=state.earthPressDone==true,
		earthPresses=state.earthPresses or 0,
		waypoint=scrapWaypoint(player,state),
		holdingIce=state.frozenSample,
		towing=state.towing,
		unitsPerBlock=Config.Economy.UnitsPerBlock,
		refinery=refineryQuote(state),
		biome=state.biome,
		campaign=campaign and campaign:snapshot(state),
		archiveMedal=state.profile.saved.archiveMedal,
		archives=state.profile.saved.archives,
		ringWorld=state.profile.saved.ringWorld,
		magnetSkin=state.magnetSkin,
		coins = state.coins,
		income = incomeOf(state),
		load = state.load,
		capacity = capacityOf(state),
		radius = radiusOf(state),
		force = forceOf(state),
		blocks = state.blocks,
		rocketBlocks = station.state.blocks,
		rocketTotal = RocketProgress.total(station.state),
		rocketTier=station.state.tier,
		quickRocketTest=quickTest,
		rocketStage=station.state.stage,
		rocketStagesCompleted=RocketProgress.completedCount(station.state),
		rocketStagePaid=station.state.paid,
		rocketCosts=station.state.costs,
		rebirthCoins=Profile.balance(state.profile),
		rebirthOwned=state.profile.saved.owned,
		rebirthReady=state.initialized==true and state.profile.ready,
		saveStatus=state.profile.status,
		programEvent=event,
		programActive=station.state.programEvent,
		programTrial=activeTrial,
		programCompleted=station.state.programCompleted,
		scrapCollection=Profile.collection(state.profile),
		scrapFinds=discoveries,
		scrapPickup=pickup, pickupUnits=units, pickupOrigin=origin,
		bankedBlocks=state.banked[station.state.tier] or 0,
		mainRocketReady=station.state.tier==1 and (station.canLaunch() or station.state.phase=="launched"),
		rocketPhase = station.state.phase,
		countdown = station.state.countdown,
		launchSkipLocked = crew[player]==state and state.launchSkipLocked==true and
			(station.state.phase=="boarding" or station.state.phase=="countdown"),
		purchased = state.purchased,
		impulseCooldown = state.syncedCooldown,
		message = message,
		messageArg = messageArg,
		launchReward = state.launchReward,
		onFlightCrew=crew[player]==state,
		flightCrew=crewIds,
		flightPhaseAt=station.state.phaseAt,
		orbitCleared=finished,
		destination=if route and Route.allowed(Profile.frontier(state.profile),route) then route elseif finished then "mars" else nil,
	})
end

local function activePlayers()
	local active={}
	for player in states do
		if player.Parent==Players then table.insert(active,player) end
	end
	return active
end

local function broadcastState()
	for _,player in activePlayers() do sendState(player) end
end

local function teamSize()
	return math.max(1,#activePlayers())
end

local function earthProjectId()
	return if station.state.tier==1 then "earth" else "earthBonus"
end

local function rememberEarth()
	local id=earthProjectId()
	local project={blocks=station.state.blocks, checks=station.state.programCompleted,
		launched=station.state.phase=="launched"}
	if quickTest then
		local prior=earthProjects[id]
		if station.state.phase=="launched" or (prior and prior.launched) then project.launched=true end
		earthProjects[id]=project
	else
		Profile.mergeProjects(earthProjects,{[id]=project})
	end
end

local function constructionCredit(state,blocks,id,remaining)
	if quickTest then
		local credit=math.min(blocks,remaining)
		return credit,blocks-credit
	end
	local now=os.clock()
	state.lastContribution[id]=now
	local contributors=0
	for player,other in states do
		if player.Parent==Players and now-(other.lastContribution[id] or -math.huge)<=Pace.Window then
			contributors+=1
		end
	end
	local credit,carry,excess=Pace.credit(blocks,if id=="earth" or id=="earthBonus" then contributors else 1,
		state.profile.saved.owned.discount==true,state.workCarry[id] or 0,remaining,state.friendCount)
	state.workCarry[id]=carry
	return credit,excess
end

local function takeMilestone(index)
	local event={index=index,contributors=milestoneContributors}
	milestoneContributors={}
	return event
end

local function playTrial(index)
	activeTrial=index
	trials.run(index,function()
		for _,player in activePlayers() do if states[player].biome=="earth" then sendState(player,"trial.available") end end
	end,function() return station.state.programCompleted>=index end)
	activeTrial=0
end

local function announceMilestone(event)
	local rewardKey=RocketProgress.rewardKey(event.index,station.state.tier)
	for _,player in activePlayers() do
		local state=states[player]
		local amount=0
		if event.contributors[player.UserId] then
			amount=Profile.grantMilestone(state.profile,rewardKey)
			if amount>0 then task.spawn(Profile.save,state.profile) end
		end
		sendState(player,nil,nil,{index=event.index,reward=amount})
	end
end

local function sendBanked(player,state)
	local events={}
	local tier=station.state.tier
	local bank=state.banked[tier] or 0
	while bank>0 and station.state.phase=="building" do
		local added,completed=station.addBlocks(bank)
		if added<=0 then break end
		bank-=added
		state.launchWork[earthProjectId()]=true
		if quickTest and station.state.tier==1 then
			for i in RocketProgress.Milestones do table.insert(events,{index=i,contributors={}}) end
		else
			milestoneContributors[player.UserId]=true
			local milestone=RocketProgress.MilestoneAtSection[completed]
			if milestone then table.insert(events,takeMilestone(milestone)) end
		end
	end
	state.banked[tier]=0
	return events,bank
end

local function refreshProject()
	rememberEarth()
	broadcastState()
end

local function restoreEarth()
	local events={}
	for _,index in station.merge(earthProjects[earthProjectId()]) do
		table.insert(events,{index=index,contributors={}})
	end
	station.runEvents(events,playTrial,announceMilestone,refreshProject)
	refreshProject()
end

local function reconcileStore(player,state)
	local saved=state.profile.saved
	PassService.restoreBoost(state.profile)
	player:SetAttribute("ModulePurchasePending",state.modulePrompt==true or saved.moduleIntent~=nil)
	if saved.lastModuleReceipt~=state.lastModuleReceipt then
		state.lastModuleReceipt=saved.lastModuleReceipt
		Profile.mergeProjects(earthProjects,{earth=saved.projects.earth,earthBonus=saved.projects.earthBonus})
		campaign:merge(saved.projects)
		restoreEarth()
	end
end

local function chooseSpot()
	local now = os.clock()
	local cooldown = Config.World.RespawnDelay / (1 + .10 * (teamSize()-1))
	local available = {}
	for _, spot in spots do
		if not occupied[spot] and now - (lastCleared[spot] or -math.huge) >= cooldown then
			table.insert(available, spot)
		end
	end
	if #available > 0 then
		return available[random:NextInteger(1, #available)]
	end
	return nil
end

local function makeScrap(spot, id, isMars,dropPosition)
	local biome=if isMars==true then "mars" elseif type(isMars)=="string" then isMars else "earth"
	local site=sites[biome]
	if not dropPosition then
		spot = spot or chooseSpot()
		if not spot or occupied[spot] then return end
	end
	if biome~="earth" and biome~="mars" and not site then return end
	id = id or ScrapData.Roll(random,maxLuck("earth"))
	local data = ScrapData.Types[id]
	if data.unique and relicLive[id] then return end
	local model = ScrapModel.create(id,biome)
	local root = model.PrimaryPart
	local bounds,size = model:GetBoundingBox()
	local height = model:GetPivot().Position.Y-bounds.Position.Y+size.Y/2
	model:PivotTo(CFrame.new((dropPosition or spot.Position)+Vector3.new(0,height,0))*CFrame.Angles(0,random:NextNumber(0,math.pi*2),0))
	if data.glow then
		local light = Instance.new("PointLight")
		light.Color = data.color
		light.Range = 7
		light.Brightness = .7
		light.Parent = root
	end
	if biome=="mars" then
		-- One thin outline per active collectible, never drawn through the terrain.
		local edge = Instance.new("Highlight")
		edge.Name = "Salvage edge"
		edge.Adornee = model
		edge.DepthMode = Enum.HighlightDepthMode.Occluded
		edge.FillTransparency = 1
		edge.OutlineColor = data.color
		edge.OutlineTransparency = .32
		edge.Parent = model
	end
	if data.unique then relicLive[id]=model end
	if spot then occupied[spot] = model end
	scrapParts[model] = {spot=spot,id=id,root=root,data=data,mars=biome=="mars",biome=biome}
	if site then
		if spot then site.count=(site.count or 0)+1 end
		model.Parent=site.stock
	elseif biome=="mars" then
		marsCount+=1
		model.Parent=marsScrapField
	else
		fieldCount+=1
		model.Parent=scrapField
	end
	return model
end

local function removeScrap(model, entry)
	if relicLive[entry.id]==model then relicLive[entry.id]=nil end
	if entry.spot then
		occupied[entry.spot] = nil
		lastCleared[entry.spot] = os.clock()
		local site=sites[entry.biome]
		if site then site.count-=1 elseif entry.mars then marsCount-=1 else fieldCount-=1 end
	end
	scrapParts[model] = nil
	model:Destroy()
end

local function canCarry(state,entry,capacity)
	if not state.initialized or not state.profile.ready or state.travelling or entry.biome~=state.biome then return false end
	if entry.data.unique then
		return state.profile.ready and not Profile.hasSpecimen(state.profile,entry.id)
	end
	return state.load+entry.data.units<=(capacity or capacityOf(state))
end

local function unload(state,amount)
	local remaining,overload=amount,0
	state.streak,state.lastStreak=0,nil
	while remaining>0 and #state.cargo>0 do
		local lot=state.cargo[1]
		local consumed=math.min(remaining,lot.amount)
		remaining-=consumed
		overload+=consumed*(lot.overload or 0)
		lot.overload=0
		lot.amount-=consumed
		if lot.amount==0 then table.remove(state.cargo,1) end
	end
	state.load-=amount
	for _,lot in state.cargo do lot.overload=0 end
	return overload/amount
end

local function collect(player, model, entry)
	local state = states[player]
	if not state or not scrapParts[model] or not canCarry(state,entry) then return false end
	if entry.data.units>0 then
		local units=entry.data.units
		if state.mods.quantum>0 and state.load+2*units<=capacityOf(state) and random:NextNumber()<state.mods.quantum then
			units*=2
		end
		state.load+=units
		state.pickupUnits=(state.pickupUnits or 0)+units
		if state.overload then
			local now=os.clock()
			state.streak=if now-(state.lastStreak or -math.huge)<=2 then math.min(state.streak+1,state.overload.limit) else 1
			state.lastStreak=now
		end
		table.insert(state.cargo,{amount=units,rarity=entry.data.rarity,mars=entry.mars,
			overload=if state.overload then state.streak*state.overload.rate else 0})
	end
	Profile.findScrap(state.profile,entry.id)
	if state.profile.ready then
		local day=Yard.day()
		Profile.progressContract(state.profile,"collect",1,day)
		if entry.data.rarity~="common" then Profile.progressContract(state.profile,"find",1,day) end
		if entry.data.unique then task.spawn(Profile.save,state.profile) end
	end
	if not state.findsSeen[entry.id] then
		state.findsSeen[entry.id]=true
		table.insert(state.discoveryCandidates,entry.id)
	end
	if entry.data.units>0 and (not state.lastPickup or entry.data.units>=ScrapData.Types[state.lastPickup].units) then
		state.lastPickup=entry.id
		state.pickupOrigin=entry.root.Position
	end
	removeScrap(model,entry)
	return true
end

local function setSurfaceGravity(root,biome)
	local buoyancy=root:FindFirstChild("Ceres Character Gravity")
	if biome~="ceres" then
		if buoyancy then buoyancy:Destroy() end
		return
	end
	local attach=root:FindFirstChild("Ceres Gravity Attachment")
	if not attach then
		attach=Instance.new("Attachment")
		attach.Name="Ceres Gravity Attachment"
		attach.Parent=root
	end
	if not buoyancy then
		buoyancy=Instance.new("VectorForce")
		buoyancy.Name="Ceres Character Gravity"
		buoyancy.Attachment0=attach
		buoyancy.RelativeTo=Enum.ActuatorRelativeTo.World
		buoyancy.ApplyAtCenterOfMass=true
		buoyancy.Parent=root
	end
	buoyancy.Force=Vector3.new(0,(workspace.Gravity or 196.2)*(root.AssemblyMass or 0)*.43,0)
end

local function surfaceSpawn(biome)
	local site=sites[biome]
	if site then return site.spawn,site.fallY end
	if biome=="mars" then return marsSpawn,marsFallY end
	return earthSpawn,earthFallY
end

local function moveToBase(root,start)
	root.CFrame=start.CFrame+Vector3.new(0,start.Size.Y/2+3.1,0)
	root.AssemblyLinearVelocity=Vector3.zero
	root.AssemblyAngularVelocity=Vector3.zero
end

local function setupCharacter(character,player)
	local root = character:WaitForChild("HumanoidRootPart")
	local humanoid = character:WaitForChild("Humanoid")
	local state=states[player]
	if not state or player.Character~=character then return end

	root.Anchored = false
	humanoid.WalkSpeed = 16*(1+state.mods.movement)
	humanoid.JumpPower = 50
	setSurfaceGravity(root,state.biome)
	moveToBase(root,surfaceSpawn(state.biome))
	print("[Magnet] персонаж готов: " .. character.Name)
end

local function trackPlayer(player)
	if states[player] then return end
	if not IslandSessions.admit(player) then return end
	if #activePlayers()>=4 then
		player:Kick("Island full / Остров заполнен (4/4)")
		return
	end
	loadSurface(previewId)
	if player.Parent~=Players then return end
	stateFor(player)
	local state=states[player]
	for friend, other in states do
		if friend==player then continue end
		task.defer(function()
			local ok, isFriend=pcall(player.IsFriendsWithAsync,player,friend.UserId)
			if not ok or not isFriend or states[player]~=state or states[friend]~=other then return end
			state.friends[friend],other.friends[player]=true,true
			state.friendCount+=1
			other.friendCount+=1
			sendState(player)
			sendState(friend)
		end)
	end
	player.CharacterAdded:Connect(function(character) setupCharacter(character,player) end)
	if player.Character then
		task.spawn(setupCharacter,player.Character,player)
	end
end

local function releaseFocus(player,state)
	local focus=state.landingFocus
	if not focus then return end
	state.landingFocus=nil
	player:RemoveReplicationFocus(focus.point)
	focus.point=nil
end

local function closeProfile(profile)
	if closingProfiles[profile] then return end
	closingProfiles[profile]=true
	Profile.close(profile,os.clock()+24)
	closingProfiles[profile]=nil
end

Players.PlayerRemoving:Connect(function(player)
	local state=states[player]
	states[player]=nil
	crew[player]=nil
	skipFlight[player]=nil
	if state then
		-- Start the final write before tearing down the player's streamed world.
		task.spawn(closeProfile,state.profile)
		for _,scout in state.scouts do
			if scout.run then scout.run.entry.drone=nil end
		end
		for friend in state.friends do
			local other=states[friend]
			if other then
				other.friends[player]=nil
				other.friendCount-=1
				sendState(friend)
			end
		end
		releaseFocus(player,state)
		if state.cancelLanding then state.cancelLanding() end
		unloadSurface(state.biome)
		if state.inbound then unloadSurface(state.inbound) end
	end
end)

game:BindToClose(function()
	for _,state in states do task.spawn(closeProfile,state.profile) end
	local deadline=os.clock()+25
	while next(closingProfiles) and os.clock()<deadline do task.wait(.1) end
end)

StateRequest.OnServerEvent:Connect(function(player, action)
	local state=states[player]
	local now=os.clock()
	if not state or now-(state.lastRequest or -math.huge)<.5 then return end
	state.lastRequest=now
	if action=="save" then
		if not state.initialized or not state.profile.ready or state.profile.writing or now-(state.lastManualSave or -math.huge)<10 then return end
		state.lastManualSave=now
		if state.profile.status~="session" then state.profile.status="pending" end
		task.defer(function()
			Profile.save(state.profile)
			sendState(player)
		end)
		sendState(player)
	elseif action==nil then
		sendState(player)
	end
end)

-- Покупка узла дерева
YardRequest.OnServerEvent:Connect(function(player, verb, id)
	local state=states[player]
	if not state or type(verb)~="string" or type(id)~="string" then return end
	local now=os.clock()
	if now-(state.lastYard or -math.huge)<.30 then return end
	state.lastYard=now
	if not state.initialized or not state.profile.ready then sendState(player,"rebirth.sync"); return end
	local day=Yard.day()

	if verb=="promo" and #id<=32 then
		local amount,reason=Rewards.redeem(state.rewards,id)
		if amount then
			state.coins+=amount
			task.defer(Profile.save,state.profile)
		end
		sendState(player,reason,amount)
	elseif verb=="magnetSkin" and MagnetSkins.styles[id] then
		if state.travelling or state.magnetSkin==id then return end
		state.magnetSkin=id
		player:SetAttribute("MagnetSkin",id)
		sendState(player)
	elseif verb=="archive" and (id=="all" or Route.archiveRewards[id]) then
		local ok,reason=Profile.claimArchive(state.profile,id)
		sendState(player,reason,if ok then Route.archiveRewards[id] else nil)
	elseif verb=="tutorial" and id=="done" then
		if Profile.finishTutorial(state.profile) then task.spawn(Profile.save, state.profile) end
		sendState(player)
	elseif verb=="accept" or verb=="claim" then
		local job=Yard.ContractById[id]
		local desk=contractStations[state.biome]
		if not job or state.travelling or not desk or not desk.prompt.Enabled or not isNearby(player,desk.point,desk.prompt) then return end
		if verb=="accept" then
			if Profile.acceptContract(state.profile,id,day) then
				sendState(player,"yard.accepted")
				task.spawn(Profile.save,state.profile)
			end
		else
			local ok,reason=Profile.claimContract(state.profile,id,day)
			if ok then sendState(player,"yard.reward",job.reward) else sendState(player,reason) end
		end
	elseif verb=="drone" or verb=="droneUpgrade" then
		local drone=Yard.DroneById[id]
		if not drone or state.travelling then return end
		local point, prompt
		if state.biome=="earth" then
			point = dronePoint
			prompt = point:FindFirstChild("Drone Terminal Prompt")
		elseif state.biome=="mars" then
			point = marsDrones
			prompt = point:FindFirstChild("Mars Drones Prompt")
		else
			local site = sites[state.biome]
			local pad = site and site.root:FindFirstChild("Drone service pad")
			point = pad and pad:FindFirstChild("Drone Terminal")
			prompt = point and point:FindFirstChild("Outpost Drones Prompt")
		end
		if not prompt or not prompt.Enabled or not isNearby(player,point,prompt) then return end
		if verb=="droneUpgrade" then
			local level = Yard.droneLevel(drone, state.profile.saved.owned)
			local cost = drone.upgradeCosts[level]
			if not cost then return end
			if level>=Yard.PreOrbitDroneLevel and not Profile.flight(state.profile) then
				sendState(player,"upgrade.orbit")
				return
			end
			local previous = if level == 1 then drone.product else Yard.droneProduct(drone, level)
			local ok,reason = Profile.buy(state.profile,{id=Yard.droneProduct(drone,level+1),cost=cost,requires=previous})
			sendState(player,if ok then "yard.droneUpgraded" else reason,if ok then level+1 else nil)
		elseif state.profile.saved.owned[drone.product] then
			if Profile.selectDrone(state.profile,id) then
				sendState(player,"yard.droneEquipped")
				task.spawn(Profile.save,state.profile)
			end
		else
			local ok,reason=Profile.buy(state.profile,{id=drone.product,cost=drone.cost,yardDrone=id})
			sendState(player,if ok then "yard.droneUnlocked" else reason)
		end
	end
end)

local function motion(id,key,cycleScale)
	for member,other in states do
		if other.biome==id then campaignRemote:FireClient(member,"machine",id,key,cycleScale) end
	end
end

local function refineryFor(player)
	local state=states[player]
	if not state or not state.initialized or state.travelling then return nil end
	local site=sites[state.biome]
	if site then
		local device=site.root:WaitForChild("Outer Sorting")
		if isNearby(player,device,device:WaitForChild("Outer Sorting Prompt")) then return function() return true end,device end
	elseif state.biome=="earth" and isNearby(player,sortPoint,sortPrompt) then
		return earthRefinery,sortPoint
	elseif state.biome=="mars" and isNearby(player,marsSort,marsSortPrompt) then
		return marsRefinery,marsSort
	end
	return nil
end
local function openRefinery(player)
	if not states[player] or not refineryFor(player) then return end
	if not states[player].researchBought then
		sendState(player,"refinery.researchLocked")
		return
	end
	sendState(player)
	refineryRemote:FireClient(player,"open")
end
sortPrompt.Triggered:Connect(openRefinery)
refineryRemote.OnServerEvent:Connect(function(player,action)
	local state=states[player]
	if action~="process" or not state or not state.profile.ready or not state.researchBought then return end
	local now=os.clock()
	local cycle=2.15/(1+state.mods.sortSpeed)
	if now<(state.sortReadyAt or 0) or now-(state.lastRefinery or -math.huge)<.3 then return end
	state.lastRefinery=now
	local machine,point=refineryFor(player)
	if not machine or state.load==0 then return end
	local quote=refineryQuote(state)
	if quote.reward==0 or not machine(1/(1+state.mods.sortSpeed)) then return end
	state.sortReadyAt=now+cycle
	if state.mods.alloy>0 and random:NextNumber()<math.min(.30,state.mods.alloy) then
		quote.reward+=math.max(1,math.floor(refineryWeights.gold*quote.rate))
	end
	if sites[state.biome] then motion(state.biome,"Local Sorter",1/(1+state.mods.sortSpeed)) end
	unload(state,state.load)
	Profile.creditRefinery(state.profile,quote.reward)
	campaignRemote:FireClient(player,"stationFeedback","sort",point.Position,quote.reward)
	task.spawn(Profile.save,state.profile)
	sendState(player,"refinery.success",quote.reward)
end)

TreeRequest.OnServerEvent:Connect(function(player, id)
	if not states[player] or type(id) ~= "string" then
		return
	end

	local node = TreeData.ById[id]
	if not node or (node.cost or 0) <= 0 then
		return
	end

	local state = states[player]
	if not state.initialized or not state.profile.ready or state.travelling then return end
	if not campaign then return end
	local pass=state.passes.ResearchDrone
	if TreeData.owns(id,state.purchased,pass) then return end
	local frontier=campaign:frontier(state)
	local reason
	if not TreeData.available(node,frontier,state.purchased,pass) then
		reason=TreeData.lockReason(node,frontier,state.purchased,pass)
	elseif node.parent and not TreeData.owns(node.parent,state.purchased,pass) then
		reason="message.prerequisite"
	elseif state.coins<node.cost then
		reason="message.coins"
	end
	if reason then
		-- Limit repeated error replies only. A valid next tier can be bought immediately.
		local now=os.clock()
		if now-(state.lastTreeError or -math.huge)>=.5 then
			state.lastTreeError=now
			sendState(player,reason)
		end
		return
	end

	state.coins -= node.cost
	applyNode(state,node)
	if node.effect.movement then
		local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then humanoid.WalkSpeed=16*(1+state.mods.movement) end
	end

	sendState(player, "message.bought",id)
end)

RebirthShopRequest.OnServerEvent:Connect(function(player,id)
	if not states[player] or type(id)~="string" then return end
	local upgrade=RebirthData.ById[id]
	if not upgrade then return end
	local state=states[player]
	if not state.initialized or state.travelling then return end
	if os.clock()-state.lastShop<.45 then return end
	state.lastShop=os.clock()
	local bought,reason=Profile.buy(state.profile,upgrade)
	if states[player]~=state then return end
	sendState(player,if bought then "rebirth.bought" else reason,if bought then id else nil)
end)

-- Two starter pieces can fill the base hold on the marked route.
local seeded = 0
for _, spot in spots do
	if spot.Name:sub(1, 4) == "Lead" then
		seeded += 1
		makeScrap(spot,if seeded<=2 then "gold" else "common")
	end
end
for _ = seeded + 1, Config.World.ScrapCount do
	makeScrap()
end

-- Share a single player snapshot across all pickups in each magnet step.
local magnetInterval = 1 / 30
local magnetElapsed, respawnElapsed = 0, 0
local collectors = {}
local changed = {}
RunService.Heartbeat:Connect(function(dt)
	respawnElapsed += dt
	magnetElapsed += dt
	if magnetElapsed < magnetInterval then return end
	local step = magnetElapsed
	magnetElapsed = 0

	local playerCount, count = 0, 0
	for player, state in states do
		if player.Parent ~= Players then continue end
		playerCount += 1
		if state.travelling then continue end
		local root = livingRoot(player)
		if not root then continue end
		local base, fallY = surfaceSpawn(state.biome)
		if not root.Anchored and root.Position.Y < fallY then
			moveToBase(root,base)
			continue
		end
		if not state.initialized or not state.profile.ready then continue end
		count += 1
		local candidate = collectors[count]
		if not candidate then
			candidate = {}
			collectors[count] = candidate
		end
		candidate.player = player
		candidate.state = state
		candidate.position = root.Position
		candidate.radiusSquared = radiusOf(state)^2
		candidate.capacity = capacityOf(state)
		candidate.travel = forceOf(state) * step
		candidate.biome = state.biome
	end
	for i = #collectors, count + 1, -1 do collectors[i] = nil end

	local teammates = math.max(0, playerCount - 1)
	local delay = Config.World.RespawnInterval / (1 + .31 * teammates)
	if respawnElapsed >= delay then
		respawnElapsed %= delay
		if fieldCount < Config.World.ScrapCount + Config.World.ScrapPerTeammate * teammates then
			makeScrap()
		end
	end
	if count == 0 and not next(changed) then return end

	local pickupSquared = Config.Magnet.PickupDistance^2
	for model, entry in scrapParts do
		if not model.Parent then
			removeScrap(model, entry)
			continue
		end
		local position = entry.root.Position
		local best, bestDelta
		local nearest = math.huge
		for _, candidate in collectors do
			if candidate.biome ~= entry.biome then continue end
			local delta = candidate.position - position
			local square = delta:Dot(delta)
			if square > candidate.radiusSquared or square >= nearest then continue end
			if not canCarry(candidate.state, entry, candidate.capacity) then continue end
			best, bestDelta, nearest = candidate, delta, square
		end
		if not best then continue end
		if nearest < pickupSquared then
			if collect(best.player, model, entry) then changed[best.player] = true end
		else
			local fraction = math.min(1, best.travel / math.sqrt(nearest))
			model:PivotTo(model:GetPivot() + bestDelta * fraction)
		end
	end
	-- Coalesce bursts while still sending the last pickup if the player stops moving.
	local now=os.clock()
	for player in changed do
		local state=states[player]
		if not state or (not state.pickupUnits and #state.discoveryCandidates==0) then
			changed[player]=nil
		elseif now-(state.lastPickupSync or -math.huge)>=.1 then
			state.lastPickupSync=now
			changed[player]=nil
			sendState(player)
		end
	end
end)

ImpulseRequest.OnServerEvent:Connect(function(player)
	local state=states[player]
	if not state or not state.initialized or not state.profile.ready or state.travelling then return end
	local now = os.clock()
	if now - state.lastImpulse < impulseCooldown(state) then
		return
	end
	local root = livingRoot(player)
	if not root then
		return
	end

	state.lastImpulse = now
	local multiplier = Config.Magnet.ImpulseRadiusMultiplier
	local radius = radiusOf(state) * multiplier
	local collected = 0
	for model, entry in scrapParts do
		if (entry.root.Position - root.Position).Magnitude <= radius and collect(player, model, entry) then
			collected += 1
		end
	end
	sendState(player, if collected > 0 then "message.impulse" else "message.impulseEmpty", if collected > 0 then collected else nil)
end)

local function applyProduction(state,blocks)
	if not state.profile.saved.owned.production then return blocks end
	state.productionCarry+=blocks
	local extra=math.floor(state.productionCarry/10)
	state.productionCarry%=10
	return blocks+extra
end

local function processCargo(state)
	local now=os.clock()
	if now<(state.pressReadyAt or 0) then return nil,"message.pressBusy" end
	local batch=Config.Economy.UnitsPerBlock
	local blocks=math.floor(state.load/batch)
	if blocks<=0 then return nil,"message.load" end
	local cycleTime=if state.biome=="earth" then 3.6 else 2.15
	state.pressReadyAt=now+cycleTime*math.max(.3,1-state.mods.pressTime)
	local consumed=blocks*batch
	local overload=unload(state,consumed)
	Profile.progressContract(state.profile,"press",consumed,Yard.day())
	local baseBlocks=applyProduction(state,blocks)
	local produced=baseBlocks
	if state.mods.extraBlock>0 and random:NextNumber()<math.min(.30,state.mods.extraBlock) then produced+=1 end
	produced,state.pressBlockCarry=Catalog.pressBlocks(produced,state.passes,state.pressBlockCarry)
	local base=baseBlocks*Config.Economy.DepositBonus
	local heat=if now-(state.lastBatch or -math.huge)<=30 then state.mods.thermal else 0
	state.lastBatch=now
	local goldenHour=Catalog.goldenHour(math.floor(workspace:GetServerTimeNow()),quickGoldenHour)
	state.coins+=Catalog.pressCoins(base,state.passes,goldenHour,
		PassService.boosted(),state.mods.income+overload+heat)*(1+.1*state.friendCount)
	return produced
end

local function pressEarth(player,state)
	local before=state.coins
	local blocks,message=processCargo(state)
	if not blocks then
		if message then sendState(player,message) end
		return false
	end
	state.earthPresses=(state.earthPresses or 0)+1
	local first=not state.earthPressDone
	if first then
		state.earthPressDone=true
		state.coins+=Config.Economy.FirstDepositBonus
	end
	press:enqueue(math.max(.3,1-state.mods.pressTime))
	local tier=station.state.tier
	local bank=state.banked[tier] or 0
	local remaining=math.max(0,RocketProgress.total(station.state)-station.state.blocks-bank)
	local credit,excess=constructionCredit(state,blocks,earthProjectId(),remaining)
	state.banked[tier]=bank+credit
	local events,bankedExcess=sendBanked(player,state)
	state.blocks+=blocks-excess
	local payout=(excess+bankedExcess)*Config.Economy.DepositBonus*(10+state.friendCount)/10
	state.coins+=payout
	campaignRemote:FireClient(player,"stationFeedback","press",depositPoint.Position,math.floor(state.coins)-math.floor(before))
	local key=if payout>0 then "message.pressOverflow"
		elseif #events==0 and station.canLaunch() then "message.ready" else "message.blocks"
	sendState(player,key,if payout>0 then payout elseif key=="message.blocks" then blocks else nil)
	rememberEarth()
	if first then task.defer(Profile.save,state.profile) end
	station.runEvents(events,playTrial,announceMilestone,refreshProject)
	for _,observer in activePlayers() do
		if observer~=player then sendState(observer) end
	end
	return true
end

local travel
travelRemote.OnServerEvent:Connect(function(player, action)
	local state=states[player]
	local skip=skipFlight[player]
	if action~="skip" or not state or not state.travelling or not skip then return end
	local now=os.clock()
	if now-(state.lastFlightSkip or -math.huge)<.25 then return end
	state.lastFlightSkip=now
	skip()
end)

local function flightCrew(player,id,expected)
	local job=campaign.jobs[id]
	local pad=if job then job.pad else station.launchPoint
	if not pad then return end
	local ship=if job then job.ship:GetPivot().Position else station.shipPosition
	local seats={}
	for member,other in states do
		if member.Parent~=Players or not other.initialized or not other.profile.ready
			or other.travelling or other.biome~=id then continue end
		if not Route.allowed(campaign:frontier(other),id)
			or (id=="titan" and Profile.frontier(other.profile)>#Route.order) then continue end
		local root=livingRoot(member)
		if root and FlightData.inBoardingZone(root.Position,pad.Position,ship) then
			table.insert(seats,{player=member,state=other,root=root})
		end
	end
	table.sort(seats,function(a,b)
		if a.player==player then return b.player~=player end
		if b.player==player then return false end
		return a.player.UserId<b.player.UserId
	end)
	local ids={}
	for i,seat in seats do ids[i]=seat.player.UserId end
	if expected~=nil and (ids[1]~=player.UserId or not FlightData.sameCrew(expected,ids)) then
		sendState(player,"message.crewChanged")
		return
	end
	return seats,ids
end

local function launchRocket(player,expected)
	local state=states[player]
	if not state or not state.initialized or not state.profile.ready or state.biome~="earth" or state.travelling then return end
	local now=os.clock()
	if now-(state.lastLaunch or -math.huge)<.5 then return end
	state.lastLaunch=now
	local root=livingRoot(player)
	if not root or (root.Position-station.launchPoint.Position).Magnitude>24
		or not isNearby(player,station.launchPoint,station.launchPrompt) then
		sendState(player,"message.pad")
		return
	end
	local seats,ids=flightCrew(player,"earth",expected)
	if not seats then return end
	if station.state.phase=="launched" then
		for _,other in crew do if other.travelling then return end end
		if station.selectProject(station.state.tier) then restoreEarth() end
	end
	if not station.canLaunch() then return end

	local tier=station.state.tier
	local projectId=earthProjectId()
	table.clear(crew)
	crewIds=ids
	local coop=#seats>1
	local skipping=false
	local depart
	local function skipLaunch()
		if skipping then return end
		if coop and (station.state.phase=="boarding" or station.state.phase=="countdown") then return end
		skipping=true
		if depart then depart() end
	end
	for _,seat in seats do
		local member,other=seat.player,seat.state
		crew[member]=other
		other.travelling=true
		other.launchSkipLocked=coop
		skipFlight[member]=skipLaunch
	end
	station.launch(broadcastState,function()
		rememberEarth()
		local boarded=table.clone(crew)
		local launchCrewIds=crewIds
		for participant,other in states do
			if other.initialized and other.profile.ready and other.launchWork[projectId] and not other.launchRewards[projectId] then
				local reward=math.floor(RocketProgress.LaunchReward*(1+.18*(tier-1))+.5)
				if other.profile.saved.owned.launch then reward=math.floor(reward*1.1+.5) end
				other.launchRewards[projectId]=true
				other.coins+=reward
				other.launchReward=reward
				task.spawn(Profile.save,other.profile)
				sendState(participant,"message.launch",reward)
			else
				sendState(participant)
			end
		end
		local landings={}
		depart=function()
			if not depart then return end
			depart=nil
			for participant,other in boarded do
				if states[participant]~=other then continue end
				skipFlight[participant]=nil
				other.travelling=false
				if tier==1 and not travel(participant,"mars","earth",landings,skipping) then
					campaignRemote:FireClient(participant,"endOrbit")
				elseif tier==2 then
					campaignRemote:FireClient(participant,"endOrbit")
				end
				crew[participant]=nil
				sendState(participant)
			end
			if crewIds~=launchCrewIds then return end
			crewIds={}
			if tier==1 then
				for _,remaining in states do
					if remaining.biome=="earth" and not remaining.inbound then
						if station.selectProject(tier) then restoreEarth() end
						break
					end
				end
			end
		end
		if skipping then depart() else task.delay(2.6,depart) end
	end,function() return skipping end,coop)
end

station.launchPrompt.Triggered:Connect(function(player)
	local state=states[player]
	if not state or not state.initialized or not state.profile.ready or state.biome~="earth" or state.travelling then return end
	if station.launchPrompt.Enabled and isNearby(player,station.launchPoint,station.launchPrompt) then
		LaunchRequest:FireClient(player,"open")
	end
end)
LaunchRequest.OnServerEvent:Connect(function(player,action,value)
	if action=="launch" and type(value)=="table" then
		launchRocket(player,value)
	elseif action=="preview" and type(value)=="number" then
		local state=states[player]
		local now=os.clock()
		if not state or not state.initialized or state.travelling or now-(state.lastPreview or -math.huge)<.2 then return end
		state.lastPreview=now
		local _,ids=flightCrew(player,state.biome)
		LaunchRequest:FireClient(player,"crew",value,ids or {})
	end
end)

expeditionRequest.OnServerEvent:Connect(function(player)
	local state=states[player]
	if quickTest or not state or not state.initialized or not state.profile.ready or state.biome~="earth" or state.travelling then return end
	local tier=if station.state.tier==1 then 2 else 1
	if tier==2 and not (station.canLaunch() or station.state.phase=="launched") then return end
	for _,other in crew do if other.travelling then return end end
	rememberEarth()
	if not station.selectProject(tier) then return end
	table.clear(crew)
	crewIds={}
	table.clear(milestoneContributors)
	restoreEarth()
end)

local function pressLocal(player,state)
	if not state.initialized or not state.profile.ready then return end
	local before=state.coins
	local blocks,message=processCargo(state)
	if not blocks then
		if message then sendState(player,message) end
		return false
	end
	motion(state.biome,"Local Press",math.max(.3,1-state.mods.pressTime))
	local job=campaign.jobs[state.biome]
	local remaining=math.ceil((job.total-job.paid)/Route.worlds[state.biome].yield)
	local credit,excess=constructionCredit(state,blocks,state.biome,remaining)
	state.blocks+=blocks-excess
	local payout=excess*Config.Economy.DepositBonus*(10+state.friendCount)/10
	state.coins+=payout
	campaignRemote:FireClient(player,"stationFeedback","press",job.press.Position,math.floor(state.coins)-math.floor(before))
	campaign:deposit(state.biome,credit)
	sendState(player,if payout>0 then "message.pressOverflow" else "world.pressResult",if payout>0 then payout else blocks)
	return true
end

-- Camera cues are available before the distant map streams in.
local approach = Instance.new("Folder")
approach.Name = "Mars Camera Cues"
for _,id in FlightData.Destinations do
	local area=maps[id]
	if not area then continue end
	local folder=Instance.new("Folder")
	folder.Name=id
	for _,name in {"Landing Datum","Dome Look"} do
		local cue=Instance.new("CFrameValue")
		cue.Name=name
		cue.Value=area:WaitForChild(name).CFrame
		cue.Parent=folder
	end
	folder.Parent=approach
end
approach.Parent = ReplicatedStorage

local function prepareLanding(player, point, duration)
	if not workspace.StreamingEnabled then return end
	local state=states[player]
	releaseFocus(player,state)
	local focus={point=point}
	state.landingFocus=focus
	player:AddReplicationFocus(point)
	task.delay(duration, function()
		if states[player]==state and state.landingFocus==focus then releaseFocus(player,state) end
	end)
	local position=point.Position
	task.spawn(function()
		pcall(function() player:RequestStreamAroundAsync(position,6) end)
	end)
end

local function changeSurface(state,id)
	state.lastBatch=nil
	state.holds=state.holds or {}
	state.holds[state.biome]={load=state.load,cargo=state.cargo}
	local hold=state.holds[id] or {load=0,cargo={}}
	state.load,state.cargo=hold.load,hold.cargo
	state.frozenSample=false
	state.streak,state.lastStreak=0,nil
	state.biome=id
end
travel=function(player,action,origin,landings,skipping)
	local state=states[player]
	if not state or not state.initialized or not state.profile.ready or state.travelling
		or not FlightData.isDestination(action) or origin~=state.biome
		or Route.order[Route.rank[origin]+1]~=action then return false end
	if not maps[action] then return false end
	state.inbound=action
	local destination=loadSurface(action)
	local characterRoot=livingRoot(player)
	local exit=destination.exit
	prepareLanding(player,exit,16)
	state.travelling=true
	-- The launch is committed even if the player leaves during the arrival cinematic.
	Profile.arrive(state.profile,action)
	task.spawn(Profile.save,state.profile)
	if characterRoot then characterRoot.Anchored=true end
	travelRemote:FireClient(player,"begin",workspace:GetServerTimeNow(),action,skipping)
	local timer
	local function cancelLanding()
		if timer then task.cancel(timer); timer=nil end
		landings[player]=nil
		state.cancelLanding=nil
		if characterRoot and characterRoot.Parent then characterRoot.Anchored=false end
	end
	local function finish(skipped)
		if not landings[player] then return end
		cancelLanding()
		skipFlight[player]=nil
		if skipped and not skipping then travelRemote:FireClient(player,"skipping") end
		state.travelling=false
		state.inbound=nil
		changeSurface(state,action)
		if state.profile.transaction or state.profile.pendingWorld then task.spawn(Profile.save,state.profile) end
		local rootPart=livingRoot(player)
		if rootPart then
			moveToBase(rootPart,exit)
			rootPart.Anchored=false
			setSurfaceGravity(rootPart,action)
		end
		unloadSurface(origin)
		sendState(player,if action=="mars" then "mars.landed" else "world.landed."..action)
		travelRemote:FireClient(player,"landed",nil,action)
	end
	landings[player]=finish
	state.cancelLanding=cancelLanding
	skipFlight[player]=function()
		for _,land in table.clone(landings) do land(true) end
	end
	if skipping then
		finish(true)
	else
		timer=task.delay(FlightData.LandingTime,function()
			timer=nil
			finish(false)
		end)
	end
	return true
end

local function dropSalvage(player,id)
	local site=sites[id]
	local root=livingRoot(player)
	if not site or not root or not states[player] or states[player].biome~=id then return end
	local count=random:NextInteger(5,10)
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances={site.root}
	params.RespectCanCollide=true
	for i=1,count do
		local angle=i*2*math.pi/count
		local offset=Vector3.new(math.cos(angle),0,math.sin(angle))*(if i%2==0 then 5 else 8)
		local ground=workspace:Raycast(root.Position+offset+Vector3.yAxis*3,-Vector3.yAxis*14,params)
		local point=if ground then ground.Position else root.Position+offset*.45-Vector3.yAxis*2
		local item=if i==1 then Route.worlds[id].scrap[1] else ScrapData.Roll(random,0,if i%3==0 then "rare" else "common")
		local model=makeScrap(nil,item,id,point)
		if model then
			task.delay(45,function()
				local entry=scrapParts[model]
				if entry then removeScrap(model,entry) end
			end)
		end
	end
end

local function chipExpeditionScrap(player,point)
	local state=states[player]
	if not state or not state.initialized or not state.profile.ready or occupied[point] then return false end
	local scrapId=Route.worlds[state.biome].scrap[1]
	if state.load+ScrapData.Types[scrapId].units>capacityOf(state) then
		sendState(player,"world.full")
		return false
	end
	local model=makeScrap(point,scrapId,state.biome)
	if not model or not collect(player,model,scrapParts[model]) then return false end
	dropSalvage(player,state.biome)
	return true
end

local function rewardExpedition(player,state,id)
	if states[player]~=state or not state.profile.ready or state.profile.closing then return false end
	local scrapId=Route.worlds[id].scrap[2]
	local item=ScrapData.Types[scrapId]
	local reward=math.floor(item.units*refineryWeights[item.rarity]*refineryQuote(state).rate)
	Profile.findScrap(state.profile,scrapId)
	Profile.creditRefinery(state.profile,reward)
	dropSalvage(player,id)
	task.defer(Profile.save,state.profile)
	return true
end

campaign=Campaign.new({
	states=states,preview=previewId,quick=quickTest,
	near=isNearby,crew=flightCrew,send=sendState,remote=campaignRemote,travel=travel,skipFlight=skipFlight,
})

local function finite(value,default)
	return if type(value)=="number" and value==value and math.abs(value)<math.huge then math.max(0,value) else default
end

local function initializePlayer(player,state)
	local profile=state.profile
	local saved=profile.saved
	local gameplay=saved.gameplay or {}
	state.magnetSkin=if MagnetSkins.styles[gameplay.magnetSkin] then gameplay.magnetSkin else "standard"
	player:SetAttribute("MagnetSkin",state.magnetSkin)
	local rewards=if type(gameplay.rewards)=="table" then gameplay.rewards else {}
	state.rewards={
		day=tonumber(rewards.day),
		streak=tonumber(rewards.streak),
		codes=if type(rewards.codes)=="table" then table.clone(rewards.codes) else {},
	}
	state.coins=finite(gameplay.coins,Config.Economy.StartCoins)
	state.blocks=finite(gameplay.blocks,0)
	state.productionCarry=finite(gameplay.productionCarry,0)%10
	state.pressBlockCarry=finite(gameplay.pressBlockCarry,0)%1
	state.launchRewards={}
	state.launchWork={}
	for _,id in Profile.ProjectIds do
		state.workCarry[id]=if type(gameplay.workCarry)=="table" then finite(gameplay.workCarry[id],0)%100 else 0
		state.launchRewards[id]=type(gameplay.launchRewards)=="table" and gameplay.launchRewards[id]==true
		state.launchWork[id]=type(gameplay.launchWork)=="table" and gameplay.launchWork[id]==true
	end
	for tier=1,2 do
		state.banked[tier]=if type(gameplay.banked)=="table" then finite(gameplay.banked[tier],0) else 0
	end
	if type(gameplay.purchased)=="table" then
		for _,node in TreeData.Nodes do
			if node.id=="root" or gameplay.purchased[node.id]~=true then continue end
			applyNode(state,node)
		end
	end
	state.earthPressDone=gameplay.earthPressDone==true or state.blocks>0 or state.researchBought
	local worldId=saved.world or saved.destination
	if previewId=="earth" and worldId and maps[worldId] and Route.allowed(Profile.frontier(profile),worldId) then
		loadSurface(worldId)
		state.biome=worldId
		prepareLanding(player,surfaceSpawn(worldId),16)
		if player.Character then task.spawn(setupCharacter,player.Character,player) end
	end
	CargoHolds.restore(state,gameplay.holds,Route.order,refineryWeights,
		Config.Magnet.BaseCapacity+Config.Magnet.CapacityPerLevel*Config.Magnet.MaxCapacityLevel)
	profile.capture=function()
		rememberEarth()
		local projects=Profile.mergeProjects(campaign:projects(),earthProjects)
		return {coins=state.coins, blocks=state.blocks, productionCarry=state.productionCarry,
			pressBlockCarry=state.pressBlockCarry,magnetSkin=state.magnetSkin,
			earthPressDone=state.earthPressDone, holds=CargoHolds.snapshot(state),
			purchased=table.clone(state.purchased), banked=table.clone(state.banked),
			workCarry=table.clone(state.workCarry), launchRewards=table.clone(state.launchRewards),
			launchWork=table.clone(state.launchWork),
			rewards={day=state.rewards.day,streak=state.rewards.streak,codes=table.clone(state.rewards.codes)}}, projects
	end
	state.initialized=true
	player:SetAttribute("ModulePurchasePending",saved.moduleIntent~=nil)
	state.lastModuleReceipt=saved.lastModuleReceipt
	player:SetAttribute("StoreReady",Profile.persistent)
	PassService.restoreBoost(profile)
	PassService.load(player,state)
	local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then humanoid.WalkSpeed=16*(1+state.mods.movement) end
	Profile.mergeProjects(earthProjects,{earth=saved.projects.earth,earthBonus=saved.projects.earthBonus})
	campaign:merge(saved.projects)
	restoreEarth()
	local reward=Rewards.login(state.rewards,Yard.day(),Config.Economy.DailyRewards)
	state.dailyReward=reward
	if reward then
		Profile.creditRefinery(profile,reward)
		task.defer(Profile.save,profile)
	end
	sendState(player,if reward then "rewards.daily" else nil,reward)
end

local function bindDeposit(prompt, biome)
	prompt.KeyboardKeyCode=Enum.KeyCode.E
	prompt.Triggered:Connect(function(player)
		local state=states[player]
		if not state or not state.initialized or not state.profile.ready or state.travelling or state.biome~=biome then return end
		if not prompt.Enabled or not prompt:IsDescendantOf(workspace) or not isNearby(player,prompt.Parent,prompt) then return end
		local now=os.clock()
		if now-(state.lastDeposit or -math.huge)<.25 then return end
		state.lastDeposit=now
		if biome=="earth" then pressEarth(player,state) else pressLocal(player,state) end
	end)
end
bindDeposit(depositPrompt,"earth")

local outpostActions={
	state=function(player)
		local state=states[player]
		return if state and state.initialized and state.profile.ready then state else nil
	end,
	near=isNearby,
	root=livingRoot,
	notify=sendState,
	chip=chipExpeditionScrap,
	reward=rewardExpedition,
	towSpeed=function(player,state,scale)
		local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then humanoid.WalkSpeed=16*(1+state.mods.movement)*scale end
	end,
	remote=campaignRemote,fx=motion,
}

-- Server owns the target and pickup. Clients only animate the trip.
local function researchFlight(player,state,scout,attribute,now,speed)
	local root=livingRoot(player)
	local run=scout.run
	if run then
		local available=root and scrapParts[run.model]==run.entry and canCarry(state,run.entry)
			and (run.entry.root.Position-run.point).Magnitude<5
		if available and now<run.arrival then return end
		run.entry.drone=nil
		scout.run=nil
		player:SetAttribute(attribute,nil)
		scout.returnAt=now+run.duration
		if available and collect(player,run.model,run.entry) then sendState(player) end
		return
	end
	if not root or state.travelling or not state.initialized or state.load>=capacityOf(state)
		or now<(scout.returnAt or 0) or now-(scout.checked or -math.huge)<4/speed then return end
	scout.checked=now
	local target
	local distance=300*(1+state.mods.droneRange+state.mods.navigation)
	for model,entry in scrapParts do
		if entry.drone or entry.data.unique or not canCarry(state,entry) then continue end
		local d=(entry.root.Position-root.Position).Magnitude
		if d<distance and d>radiusOf(state) then
			target,distance=model,d
		end
	end
	if not target then return end
	local entry=scrapParts[target]
	local duration=math.max(.6,distance/(Yard.ResearchDroneSpeed*(1+state.mods.navigation)))
	entry.drone=player
	scout.run={model=target,entry=entry,point=entry.root.Position,duration=duration,arrival=now+duration}
	player:SetAttribute(attribute,entry.root.Position)
end

task.spawn(function()
	while true do
		task.wait(.25)
		for player, state in states do
			local passBonus=if state.passes.ResearchDrone and not state.purchased.drone1 then TreeData.ById.drone1.effect.drone else 0
			local speed=(1+state.mods.drone+passBonus)*(if state.passes.Workshop then 1.5 else 1)
			if TreeData.owns("drone1",state.purchased,state.passes.ResearchDrone) then
				local now=os.clock()
				researchFlight(player,state,state.scouts[1],"DroneTarget",now,speed)
				if state.mods.wing>0 then
					researchFlight(player,state,state.scouts[2],"WingTarget",now,speed*(1+state.mods.wingSpeed))
				end
			elseif (Profile.activeDrone(state.profile) or state.profile.saved.owned.drone)
				and state.load < capacityOf(state)
				and state.initialized and not state.travelling and os.clock()-(state.droneChecked or -math.huge)>=4/speed then
				state.droneChecked=os.clock()
				local root = livingRoot(player)
				if root then
					for model, entry in scrapParts do
						if not entry.data.unique and (entry.root.Position - root.Position).Magnitude <= radiusOf(state)*(1+state.mods.droneRange)
							and collect(player, model, entry) then
							sendState(player)
							break
						end
					end
				end
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(30)
		for _,state in states do task.spawn(Profile.save,state.profile) end
	end
end)

local function localScrap(id,rarity,first)
	local pool=Route.worlds[id].scrap
	if first or random:NextNumber()<.73 then
		return pool[if rarity=="gold" or rarity=="obsidian" then 2 else 1]
	end
	return ScrapData.Roll(random,0,"gold")
end

local function spawnMarsScrap()
	local available={}
	for _,spot in marsSpots do
		if not occupied[spot] and os.clock()-(lastCleared[spot] or -math.huge)>=17 then
			table.insert(available,spot)
		end
	end
	if #available==0 then return end
	local roll=random:NextNumber()
	local id=if marsCount==0 or roll<.36 then "regolith" elseif roll<.52 then "roverHub"
		elseif roll<.87+maxLuck("mars")*.3 then ScrapData.Roll(random,0,"rare") else ScrapData.Roll(random,0,"common")
	makeScrap(available[random:NextInteger(1,#available)],id,true)
end

local fieldRarity={venus=.44,ceres=.34,europa=.38,titan=.35}
local function spawnExpeditionScrap(id, site)
	if (site.count or 0)>=10 then return end
	local ready={}
	local now=os.clock()
	for _,spot in site.spawns do
		if not occupied[spot] and now-(lastCleared[spot] or -math.huge)>=17 then table.insert(ready,spot) end
	end
	if #ready==0 then return end
	local roll=random:NextNumber()
	local rarity=if roll<.07 then "gold" elseif roll<math.min(1,fieldRarity[id]+maxLuck(id)) then "rare" else "common"
	makeScrap(ready[random:NextInteger(1,#ready)],localScrap(id,rarity,(site.count or 0)==0),id)
end
loadSurface=function(id)
	if id=="earth" then return end
	if loaded[id] then return loaded[id] end
	local template=maps[id]
	if not cleanedTerrain[id] then
		SurfaceLayout.cleanTerrain(template,id)
		cleanedTerrain[id]=true
	end
	local region=template:Clone()
	local surface={root=region,exit=region:WaitForChild("Exterior Exit")}
	local pressPoint, contract
	if id=="mars" then
		for _,child in region:GetChildren() do
			if child.Name=="Mars Loose Salvage" then child:Destroy() end
		end
		SurfaceLayout.fitRoads(region,id)
		marsSpawn=region:WaitForChild("Habitat Spawn")
		marsFallY=SurfaceLayout.protect(region,id,marsSpawn)
		marsSpots=region:WaitForChild("Mars Scrap Spawns"):GetChildren()
		marsScrapField=Instance.new("Folder")
		marsScrapField.Name="Mars Loose Salvage"
		marsScrapField.Parent=region
		local buildings=region:WaitForChild("Interior buildings")
		local sorting=buildings:WaitForChild("Sorting and metallurgy")
		marsSort=sorting:WaitForChild("Mars Sorting")
		marsSortPrompt=marsSort:WaitForChild("Mars Sorting Prompt")
		marsSortPrompt.Triggered:Connect(openRefinery)
		local stopRefinery
		marsRefinery,stopRefinery=Animation.refinery(sorting:WaitForChild("Material Recovery Unit"))
		marsDrones=buildings:WaitForChild("Drone service shelter"):WaitForChild("Mars Drones")
		pressPoint=buildings:WaitForChild("Press building"):WaitForChild("Mars Press")
		local help=region:WaitForChild("Exterior arrival court"):WaitForChild("Mars Arrival Help")
		local helpPrompt=help:WaitForChild("Mars Arrival Help Prompt")
		helpPrompt.Triggered:Connect(function(player)
			if states[player] and states[player].biome==id and isNearby(player,help,helpPrompt) then
				sendState(player,"mars.entryHint")
			end
		end)
		local stopAirlock=Animation.airlock(buildings:WaitForChild("Habitat and airlock"),Players)
		surface.stop=function()
			stopAirlock()
			stopRefinery()
		end
		Animation.crane(region:WaitForChild("Quarry crane"))
		contract=SurfaceStations.mars(region)
		for _=1,10 do spawnMarsScrap() end
	else
		local site=Outposts.create(region,id)
		sites[id]=site
		region:WaitForChild("Outer Sorting"):WaitForChild("Outer Sorting Prompt").Triggered:Connect(openRefinery)
		surface.stop=Outposts.bind(id,region,outpostActions)
		contract=site.contractPrompt
		pressPoint=region:WaitForChild("Outer Press")
		for _=1,7 do spawnExpeditionScrap(id,site) end
	end
	contractStations[id]={point=contract.Parent,prompt=contract}
	surface.pressPrompt=pressPoint:WaitForChild(if id=="mars" then "Mars Press Prompt" else "Outer Press Prompt")
	bindDeposit(surface.pressPrompt,id)
	campaign:attach(id,region,pressPoint)
	loaded[id]=surface
	region.Parent=if id=="mars" then workspace else destinations
	return surface
end

unloadSurface=function(id)
	local surface=loaded[id]
	if not surface then return end
	for _,state in states do
		if state.biome==id or state.inbound==id then return end
	end
	surface.stop()
	campaign:detach(id)
	for model,entry in scrapParts do
		if entry.biome==id then removeScrap(model,entry) end
	end
	for spot in lastCleared do
		if spot:IsDescendantOf(surface.root) then lastCleared[spot]=nil end
	end
	loaded[id],sites[id],contractStations[id]=nil,nil,nil
	if id=="mars" then
		marsSpawn,marsFallY,marsSort,marsSortPrompt,marsDrones,marsRefinery,marsScrapField,marsSpots=nil,nil,nil,nil,nil,nil,nil,nil
	end
	surface.root:Destroy()
end

task.spawn(function()
	while true do
		task.wait(5)
		if loaded.mars and marsCount<12 then spawnMarsScrap() end
		for id,site in sites do spawnExpeditionScrap(id,site) end
	end
end)

-- A named trophy enters the yard at most once per island server.
task.spawn(function()
	task.wait(150)
	while true do
		task.wait(70)
		if random:NextNumber()<.15 then
			local eligible={}
			for _,id in ScrapData.Trophies do
				if not relicLive[id] then
					for player,state in states do
						if player.Parent==Players and state.initialized and state.biome=="earth" and state.profile.ready
						and not Profile.hasSpecimen(state.profile,id) then
							table.insert(eligible,id)
							break
						end
					end
				end
			end
			if #eligible>0 then makeScrap(nil,eligible[random:NextInteger(1,#eligible)]) end
		end
	end
end)

-- Progression events send complete snapshots. Passive income and cooldown
-- need only two numbers, with periodic resync and immediate profile updates.
local function syncEconomy(player, state, now, day)
	if not state.initialized and state.profile.ready then initializePlayer(player,state) end
	if state.initialized and state.syncedProfile~=state.profile.saved then reconcileStore(player,state) end
	if state.initialized and state.profile.ready and state.blocks>0 then state.coins+=incomeOf(state) end
	if not state.lastSync or now - state.lastSync >= 15 or state.syncedDay ~= day
		or state.syncedReady ~= state.profile.ready or state.syncedProfile ~= state.profile.saved
		or state.syncedSaveStatus ~= state.profile.status then
		sendState(player)
		return
	end
	local cooldown = math.max(0, state.lastImpulse + impulseCooldown(state) - now)
	if state.coins == state.syncedCoins and state.syncedCooldown == cooldown then return end
	state.syncedCoins, state.syncedCooldown = state.coins, cooldown
	economyTick:FireClient(player, state.coins, cooldown)
end

task.spawn(function()
	while true do
		task.wait(1)
		local now, day = os.clock(), Yard.day()
		for player, state in states do
			syncEconomy(player, state, now, day)
		end
	end
end)

workspace:SetAttribute("QuickGoldenHour",quickGoldenHour)
workspace:SetAttribute("StoreEnabled",Profile.persistent)
do
	PassService.start(Remotes:WaitForChild("PassRequest"),{
		state=function(player)
			local state=states[player]
			return if state and state.initialized and state.profile.ready then state else nil
		end,
		deposit=function(player,state)
			if state.travelling or not livingRoot(player) or state.load<Config.Economy.UnitsPerBlock then return false end
			if state.biome=="earth" then
				return depositPrompt.Enabled and depositPrompt:IsDescendantOf(workspace) and pressEarth(player,state)
			end
			local surface=loaded[state.biome]
			local prompt=surface and surface.pressPrompt
			return prompt and prompt.Enabled and prompt:IsDescendantOf(workspace) and pressLocal(player,state)
		end,
		module=function(player,state)
			if state.travelling or not livingRoot(player) or not Route.allowed(Profile.frontier(state.profile),state.biome) then return nil end
			if state.biome=="earth" then
				local rocket=station.state
				if rocket.phase~="building" or not isNearby(player,station.launchPoint,station.launchPrompt) then return nil end
				for index,milestone in RocketProgress.Milestones do
					if milestone.section<rocket.stage and rocket.programCompleted<index then return nil end
				end
				return {id=earthProjectId(),stage=rocket.stage,blocks=rocket.blocks+rocket.costs[rocket.stage]-rocket.paid}
			end
			local project=campaign.jobs[state.biome]
			if project and project.paid<project.total and project.prompt and isNearby(player,project.pad,project.prompt) then
				for stage,section in RocketProgress.Sections do
					local boundary=math.ceil(RocketProgress.ExpeditionThresholds[section.name]*project.total)
					if boundary>project.paid then return {id=state.biome,stage=stage,blocks=boundary} end
				end
			end
			return nil
		end,
		notify=sendState,
		sync=function(player,state)
			reconcileStore(player,state)
			sendState(player)
		end,
	})
end

Players.PlayerAdded:Connect(trackPlayer)
for _,player in Players:GetPlayers() do task.spawn(trackPlayer,player) end

local worldReady = Instance.new("BoolValue")
worldReady.Name = "WorldReady"
worldReady.Value = true
worldReady.Parent = ReplicatedStorage
