local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RocketProgress = require(Shared:WaitForChild("RocketProgress"))
local ScrapData = require(Shared:WaitForChild("ScrapData"))

local FlightData=require(Shared:WaitForChild("FlightData"))
local Yard = require(Shared:WaitForChild("YardActivities"))
local Route = require(Shared:WaitForChild("CampaignData"))
local Profile = {}
local leaseDuration = 120
Profile.ProjectIds=table.clone(Route.order)
table.insert(Profile.ProjectIds,"earthBonus")

function Profile.mergeProjects(target, source)
	if type(source) ~= "table" then return target end
	for _, id in Profile.ProjectIds do
		local incoming = source[id]
		if type(incoming) ~= "table" then continue end
		local old = target[id] or {blocks=0, checks=0, launched=false}
		local limit = if id=="earth" then RocketProgress.ProjectPrices[1]
			elseif id=="earthBonus" then RocketProgress.ProjectPrices[2] else Route.worlds[id].price
		local blocks=tonumber(incoming.blocks) or 0
		local checks=tonumber(incoming.checks) or 0
		blocks=if blocks==blocks then math.clamp(math.floor(blocks),0,limit) else 0
		checks=if checks==checks then math.clamp(math.floor(checks),0,3) else 0
		if id=="earth" or id=="earthBonus" then
			local cost=0
			for section,price in RocketProgress.quote(if id=="earth" then 1 else 2) do
				cost+=price
				local milestone=RocketProgress.MilestoneAtSection[section]
				if milestone and blocks<cost then
					checks=math.min(checks,milestone-1)
					break
				end
			end
		else
			checks=math.min(checks,RocketProgress.expeditionChecks(blocks,limit))
		end
		target[id] = {blocks=math.max(old.blocks,blocks), checks=math.max(old.checks,checks),
			launched=old.launched or (incoming.launched==true and blocks==limit and checks==3)}
		if id=="titan" then
			local signals=tonumber(incoming.signals) or 0
			target[id].signals=math.max(old.signals or 0,if target[id].launched then 3
				elseif signals==signals then math.clamp(math.floor(signals),0,Route.titanSignalsAvailable(blocks,limit)) else 0)
		end
	end
	return target
end
Profile.ArchiveReward=650
local sandbox=script.Parent:FindFirstChild("QuickRocketTest")
-- Keep the pre-beta MagnetRebirthV1 profiles intact. All CBT servers share this store.
local store = if RunService:IsStudio() or (sandbox and sandbox.Value) then nil else DataStoreService:GetDataStore("MagnetRebirthCBT1")
Profile.persistent=store~=nil

local function record(value)
	local saved = if type(value)=="table" then value else {}
	local collection = {}
	if type(saved.collection)=="table" then
		for _,id in ScrapData.Order do
			local count = saved.collection[id]
			if type(count)=="number" and count>0 and count<math.huge then
				collection[id] = math.floor(count)
			end
		end
	end
	local milestones = {}
	for id in RocketProgress.MilestoneById do
		if type(saved.milestones)=="table" and saved.milestones[id]==true then milestones[id]=true end
	end
	local projects=Profile.mergeProjects({},saved.projects)
	if not saved.projects then
		for tier,id in {"earth","earthBonus"} do
			local blocks=0
			for section,cost in RocketProgress.quote(tier) do
				blocks+=cost
				local index=RocketProgress.MilestoneAtSection[section]
				if index and milestones[RocketProgress.rewardKey(index,tier)] then
					projects[id]={blocks=blocks,checks=index,launched=false}
				end
			end
			if tier==1 and (saved.orbitCleared==true or (tonumber(saved.frontier) or 1)>=2) then
				projects[id]={blocks=blocks,checks=#RocketProgress.Milestones,launched=true}
			end
		end
	end
	return {
		milestones=milestones,
		passes=if type(saved.passes)=="table" then saved.passes else {},
		receipts=if type(saved.receipts)=="table" then saved.receipts else {},
		moduleIntent=if type(saved.moduleIntent)=="table" then saved.moduleIntent else nil,
		lastBoost=if type(saved.lastBoost)=="table" then saved.lastBoost else nil,
		lastModuleReceipt=saved.lastModuleReceipt,
		frontier=math.clamp(math.floor(tonumber(saved.frontier) or 1),1,7),
		archiveMedal=saved.archiveMedal==true,
		archives=if type(saved.archives)=="table" then saved.archives else {},
		ringWorld=saved.ringWorld,
		coins=if type(saved.coins)=="number" then math.max(0,math.floor(saved.coins)) else 0,
		owned=if type(saved.owned)=="table" then saved.owned else {},
		applied=if type(saved.applied)=="table" then saved.applied else {},
		collection=collection,
		contracts=Yard.read(saved.contracts),
		yardDrone=if Yard.DroneById[saved.yardDrone] then saved.yardDrone else nil,
		tutorialSeen=saved.tutorialSeen==true,
		orbitCleared=saved.orbitCleared==true,
		destination=if FlightData.isDestination(saved.destination) then saved.destination else nil,
		world=if FlightData.isDestination(saved.world) then saved.world else nil,
		gameplay=if type(saved.gameplay)=="table" then saved.gameplay else nil,
		projects=projects,
		lease=if type(saved.lease)=="table" then saved.lease else nil,
	}
end

function Profile.new(player)
	local profile = {key=tostring(player.UserId),saved=record(),pendingScrap={},pendingMilestones={},
		pendingRefinery=0,knownOnLoad={},ready=not store, token=HttpService:GenerateGUID(false),
		status=if store then "loading" else "session"}
	if store then
		task.spawn(function()
			local attempt=0
			while not profile.closing do
				profile.loading=true
				local ok,value=pcall(store.UpdateAsync,store,profile.key,function(raw)
					local saved=record(raw)
					local lease=saved.lease
					if lease and lease.token~=profile.token and (tonumber(lease.expires) or 0)>os.time() then return nil end
					saved.lease={token=profile.token,expires=os.time()+leaseDuration}
					return saved
				end)
				profile.loading=false
				if ok and value then
					profile.saved=record(value)
					profile.knownOnLoad=table.clone(profile.saved.collection)
					profile.status="saved"
					profile.ready=true
					return
				end
				attempt+=1
				profile.status="unavailable"
				task.wait(math.min(2*attempt,10))
			end
		end)
	end
	return profile
end

local function milestoneCredit(saved, pending)
	local amount = 0
	for id in pending do
		if not saved.milestones[id] then amount += RocketProgress.MilestoneById[id].reward end
	end
	return amount
end

function Profile.balance(profile)
	local transaction = profile.transaction
	return profile.saved.coins + profile.pendingRefinery + milestoneCredit(profile.saved,profile.pendingMilestones)
		+ (if transaction then transaction.refinery + milestoneCredit(profile.saved,transaction.milestones) else 0)
end

function Profile.grantMilestone(profile,id)
	local milestone = RocketProgress.MilestoneById[id]
	if not milestone or profile.saved.milestones[id] or profile.pendingMilestones[id]
		or (profile.transaction and profile.transaction.milestones[id]) then return 0 end
	profile.pendingMilestones[id] = true
	return milestone.reward
end

function Profile.hasSpecimen(profile,id)
	return profile.saved.collection[id]~=nil or profile.pendingScrap[id]~=nil
		or (profile.transaction and profile.transaction.scrap[id]~=nil) or false
end

function Profile.findScrap(profile, id)
	profile.pendingScrap[id] = (profile.pendingScrap[id] or 0)+1
end

local function addFinds(target, source)
	for id,count in source do
		target[id] = if ScrapData.Types[id].unique then 1 else (target[id] or 0)+count
	end
end

function Profile.collection(profile)
	local counts=table.clone(profile.saved.collection)
	if profile.transaction then addFinds(counts,profile.transaction.scrap) end
	addFinds(counts,profile.pendingScrap)
	if Profile.frontier(profile)>#Route.order then counts.titanSignal=1 end
	return counts
end

function Profile.completeOrbit(profile)
	if not profile.saved.orbitCleared then profile.pendingOrbit=true end
end

function Profile.chooseDestination(profile,id)
	profile.pendingDestination=id
end

function Profile.flight(profile)
	local transaction=profile.transaction
	return profile.pendingOrbit or (transaction and transaction.orbit) or profile.saved.orbitCleared,
		profile.pendingDestination or (transaction and transaction.destination) or profile.saved.destination
end

function Profile.frontier(profile)
	return math.max(if Profile.flight(profile) then 2 else 1, profile.saved.frontier or 1,
		profile.pendingFrontier or 1, (profile.transaction and profile.transaction.frontier) or 1)
end

function Profile.unlock(profile,rank)
	if rank>=2 then Profile.completeOrbit(profile) end
	if rank>Profile.frontier(profile) then profile.pendingFrontier=math.min(rank,7) end
end

local function completeArchive(collection,id)
	if id~="all" and not Route.archiveRewards[id] then return false end
	for index,item in ScrapData.Order do
		if index>ScrapData.ArchiveCount then break end
		if (id=="all" or Route.collectionFor(item,ScrapData.Types[item].unique)==id)
			and not collection[item] then return false end
	end
	return true
end

local function flush(profile, item, claim, archive, release, commerce)
	if not profile.ready or profile.writing then return false end
	local transaction = profile.transaction
	if not transaction then
		local gameplay, projects
		if profile.capture then gameplay,projects=profile.capture() end
		transaction={id=HttpService:GenerateGUID(false),scrap=profile.pendingScrap,item=item,
			gameplay=gameplay,projects=projects,world=profile.pendingWorld,commerce=commerce,
			milestones=profile.pendingMilestones,refinery=profile.pendingRefinery,archive=archive,
			frontier=profile.pendingFrontier,orbit=profile.pendingOrbit,destination=profile.pendingDestination,
			yardContracts=profile.pendingContracts,yardDrone=profile.pendingDrone,tutorial=profile.pendingTutorial,claim=claim}
		profile.transaction=transaction
		profile.pendingScrap={}
		profile.pendingMilestones={}
		profile.pendingRefinery=0
		profile.pendingOrbit=nil
		profile.pendingFrontier=nil
		profile.pendingDestination=nil
		profile.pendingContracts=nil
		profile.pendingDrone=nil
		profile.pendingTutorial=nil
		profile.pendingWorld=nil
	end
	profile.writing=true
	if store then profile.status="pending" end
	local function apply(value)
		local saved=record(value)
		if store then
			if not saved.lease or saved.lease.token~=profile.token then return nil end
			saved.lease=if release then nil else {token=profile.token,expires=os.time()+leaseDuration}
		end
		if table.find(saved.applied,transaction.id) then return saved end
		if transaction.gameplay then saved.gameplay=transaction.gameplay end
		Profile.mergeProjects(saved.projects,transaction.projects)
		local purchase=transaction.commerce
		if purchase then
			if purchase.pass then saved.passes[purchase.pass]=true end
			if purchase.intent~=nil then saved.moduleIntent=purchase.intent or nil end
			if purchase.receipt and not saved.receipts[purchase.receipt] then
				if purchase.project then
					Profile.mergeProjects(saved.projects,{[purchase.project.id]={blocks=purchase.project.blocks}})
					saved.moduleIntent=nil
					saved.lastModuleReceipt=purchase.receipt
				end
				saved.coins+=purchase.coins or 0
				saved.receipts[purchase.receipt]=true
				if purchase.boost then saved.lastBoost=purchase.boost end
			end
		end
		if transaction.world then saved.world=transaction.world end
		saved.coins += transaction.refinery + milestoneCredit(saved,transaction.milestones)
		for id in transaction.milestones do saved.milestones[id]=true end
		addFinds(saved.collection,transaction.scrap)
		local album=transaction.archive
		if album and completeArchive(saved.collection,album) then
			if album=="all" then
				if not saved.archiveMedal then saved.coins+=Profile.ArchiveReward end
				saved.archiveMedal=true
			else
				if not saved.archives[album] then saved.coins+=Route.archiveRewards[album] end
				saved.archives[album]=true
			end
			saved.ringWorld=album
		end
		if transaction.tutorial then saved.tutorialSeen=true end
		saved.frontier=math.max(saved.frontier,transaction.frontier or 1)
		if transaction.orbit then saved.orbitCleared=true end
		if transaction.destination then saved.destination=transaction.destination end
		saved.contracts=Yard.merge(saved.contracts,transaction.yardContracts)
		local requested=transaction.claim
		if requested and saved.contracts.day==requested.day then
			local job=Yard.ContractById[requested.id]
			local row=saved.contracts.tasks[requested.id]
			if row and not row.claimed and row.count>=job.goal then
				row.claimed=true
				saved.coins += job.reward
			end
		end
		local drone=transaction.yardDrone and Yard.DroneById[transaction.yardDrone]
		if drone and saved.owned[drone.product] then saved.yardDrone=drone.id end
		local upgrade=transaction.item
		if upgrade and (not upgrade.requires or saved.owned[upgrade.requires]) and not saved.owned[upgrade.id] and saved.coins>=upgrade.cost then
			saved.coins -= upgrade.cost
			saved.owned[upgrade.id]=true
			if upgrade.yardDrone then saved.yardDrone=upgrade.yardDrone end
		end
		table.insert(saved.applied,transaction.id)
		if #saved.applied>64 then table.remove(saved.applied,1) end
		return saved
	end
	local ok,result
	if store then
		ok,result=pcall(store.UpdateAsync,store,profile.key,apply)
	else
		ok,result=true,apply(profile.saved)
	end
	if ok and result then
		profile.saved=record(result)
		profile.transaction=nil
	end
	if store then
		profile.status=if ok and result then "saved" else "unavailable"
		if ok and not result then profile.ready=false end
	end
	profile.writing=false
	-- A flight or another reward may have completed while UpdateAsync yielded.
	if profile.saveQueued and not profile.closing and profile.ready then
		profile.saveQueued=nil
		task.defer(Profile.save,profile)
	end
	return ok and result~=nil
end

function Profile.buy(profile,item)
	if profile.writing or not profile.ready then return false,"rebirth.sync" end
	if profile.transaction and not flush(profile) then return false,"rebirth.sync" end
	if profile.saved.owned[item.id] then return false,"upgrade.owned" end
	if Profile.balance(profile)<item.cost then return false,"rebirth.poor" end
	if not flush(profile,item) then return false,"rebirth.sync" end
	if not profile.saved.owned[item.id] then return false,"rebirth.poor" end
	return true
end

function Profile.commerce(profile, purchase)
	if profile.closing or profile.writing or not profile.ready then return false end
	local pending=profile.transaction
	if pending then
		if not flush(profile) then return false end
		if pending.commerce==purchase then return true end
	end
	if profile.closing then return false end
	if purchase.receipt and profile.saved.receipts[purchase.receipt] then return true end
	return flush(profile,nil,nil,nil,nil,purchase)
end

function Profile.creditRefinery(profile,amount)
	profile.pendingRefinery+=amount
end

function Profile.claimArchive(profile,id)
	if profile.writing or not profile.ready then return false,"rebirth.sync" end
	if (profile.transaction or next(profile.pendingScrap)) and not Profile.save(profile) then return false,"rebirth.sync" end
	if not completeArchive(profile.saved.collection,id) then return false,"archive.incomplete" end
	local owned=if id=="all" then profile.saved.archiveMedal else profile.saved.archives[id]
	if owned and profile.saved.ringWorld==id then return false,"archive.claimed" end
	if not flush(profile,nil,nil,id) then return false,"rebirth.sync" end
	return true,if owned then "archive.equipped" elseif id=="all" then "archive.awarded" else "archive.planetAward"
end

function Profile.save(profile)
	if profile.closing then return false end
	if profile.writing then
		profile.saveQueued=true
		return false
	end
	if profile.transaction and not flush(profile) then return false end
	return flush(profile)
end

function Profile.close(profile, deadline)
	profile.closing=true
	while os.clock()<deadline do
		if not profile.loading and not profile.writing then
			if not profile.ready then return end
			if profile.transaction then
				flush(profile)
			elseif flush(profile,nil,nil,nil,true) then
				return
			end
		end
		task.wait(1)
	end
end

function Profile.arrive(profile,id)
	Profile.unlock(profile,Route.rank[id])
	Profile.chooseDestination(profile,id)
	profile.pendingWorld=id
end

function Profile.yardContracts(profile, day)
	local active = Yard.read(profile.saved.contracts)
	if profile.transaction then active = Yard.merge(active, profile.transaction.yardContracts) end
	active = Yard.merge(active, profile.pendingContracts)
	return if active.day == day then active else Yard.empty(day)
end

local function contractDelta(profile, day)
	if not profile.pendingContracts or profile.pendingContracts.day ~= day then
		profile.pendingContracts = Yard.empty(day)
	end
	return profile.pendingContracts.tasks
end

function Profile.acceptContract(profile, id, day)
	if not profile.ready or Profile.yardContracts(profile, day).tasks[id] then return false end
	contractDelta(profile, day)[id] = 0
	return true
end

function Profile.contractRemaining(profile, id, day)
	local taskRow = Profile.yardContracts(profile, day).tasks[id]
	return if taskRow and not taskRow.claimed then Yard.ContractById[id].goal - taskRow.count else 0
end

function Profile.progressContract(profile, id, amount, day)
	local progress = math.min(amount, Profile.contractRemaining(profile, id, day))
	if progress > 0 then
		local pending = contractDelta(profile, day)
		pending[id] = (pending[id] or 0) + progress
	end
	return progress
end

function Profile.claimContract(profile, id, day)
	if not profile.ready or profile.writing then return false, "rebirth.sync" end
	if profile.transaction and not flush(profile) then return false, "rebirth.sync" end
	local taskRow = Profile.yardContracts(profile, day).tasks[id]
	if not taskRow or taskRow.claimed or taskRow.count < Yard.ContractById[id].goal then
		return false, "yard.notReady"
	end
	if not flush(profile, nil, {day = day, id = id}) then return false, "rebirth.sync" end
	local committed = Profile.yardContracts(profile, day).tasks[id]
	return committed and committed.claimed == true, "yard.notReady"
end

function Profile.activeDrone(profile)
	return profile.pendingDrone or (profile.transaction and profile.transaction.yardDrone) or profile.saved.yardDrone
end

function Profile.selectDrone(profile, id)
	if not profile.ready or not Yard.DroneById[id] or not profile.saved.owned[Yard.DroneById[id].product] then
		return false
	end
	profile.pendingDrone = id
	return true
end

function Profile.tutorialSeen(profile)
	return profile.saved.tutorialSeen or profile.pendingTutorial == true
		or (profile.transaction and profile.transaction.tutorial == true) or false
end

function Profile.finishTutorial(profile)
	if profile.ready and not Profile.tutorialSeen(profile) then
		profile.pendingTutorial = true
		return true
	end
	return false
end

return Profile
