local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RocketProgress = require(Shared:WaitForChild("RocketProgress"))
local ScrapData = require(Shared:WaitForChild("ScrapData"))

local FlightData=require(Shared:WaitForChild("FlightData"))
local Yard = require(Shared:WaitForChild("YardActivities"))
local Profile = {}
Profile.ArchiveReward=650
local sandbox=script.Parent:FindFirstChild("QuickRocketTest")
local store = if RunService:IsStudio() or (sandbox and sandbox.Value) then nil else DataStoreService:GetDataStore("MagnetRebirthV1")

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
	return {
		milestones=milestones,
		frontier=math.clamp(math.floor(tonumber(saved.frontier) or 1),1,7),
		archiveMedal=saved.archiveMedal==true,
		coins=if type(saved.coins)=="number" then math.max(0,math.floor(saved.coins)) else 0,
		owned=if type(saved.owned)=="table" then saved.owned else {},
		applied=if type(saved.applied)=="table" then saved.applied else {},
		collection=collection,
		contracts=Yard.read(saved.contracts),
		yardDrone=if Yard.DroneById[saved.yardDrone] then saved.yardDrone else nil,
		tutorialSeen=saved.tutorialSeen==true,
		orbitCleared=saved.orbitCleared==true,
		destination=if FlightData.isDestination(saved.destination) then saved.destination else nil,
	}
end

function Profile.new(player)
	local profile = {key=tostring(player.UserId),saved=record(),pendingScrap={},pendingMilestones={},pendingRefinery=0,knownOnLoad={},ready=not store}
	if store then
		task.spawn(function()
			for attempt=1,4 do
				local ok,value=pcall(store.GetAsync,store,profile.key)
				if ok then
					profile.saved=record(value)
					profile.knownOnLoad=table.clone(profile.saved.collection)
					profile.ready=true
					return
				end
				task.wait(attempt*2)
			end
			warn("Rebirth profile could not load",profile.key)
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
		target[id] = (target[id] or 0)+count
	end
end

function Profile.collection(profile)
	local counts=table.clone(profile.saved.collection)
	if profile.transaction then addFinds(counts,profile.transaction.scrap) end
	addFinds(counts,profile.pendingScrap)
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

local function flush(profile, item, claim, archive)
	if not profile.ready or profile.writing then return false end
	if not profile.transaction and not next(profile.pendingScrap) and not profile.pendingFrontier and not profile.pendingOrbit and not profile.pendingDestination and not profile.pendingContracts
		and not profile.pendingDrone and not profile.pendingTutorial and not next(profile.pendingMilestones) and profile.pendingRefinery==0 and not item and not claim and not archive then return true end
	local transaction = profile.transaction
	if not transaction then
		transaction={id=HttpService:GenerateGUID(false),scrap=profile.pendingScrap,item=item,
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
	end
	profile.writing=true
	local function apply(value)
		local saved=record(value)
		if table.find(saved.applied,transaction.id) then return saved end
		saved.coins += transaction.refinery + milestoneCredit(saved,transaction.milestones)
		for id in transaction.milestones do saved.milestones[id]=true end
		addFinds(saved.collection,transaction.scrap)
		if transaction.archive and not saved.archiveMedal then
			local complete=true
			for _,id in ScrapData.Order do
				if not saved.collection[id] then complete=false; break end
			end
			if complete then
				saved.archiveMedal=true
				saved.coins+=Profile.ArchiveReward
			end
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
	if ok then
		profile.saved=record(result)
		profile.transaction=nil
	end
	profile.writing=false
	return ok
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

function Profile.creditRefinery(profile,amount)
	profile.pendingRefinery+=amount
end

function Profile.claimArchive(profile)
	if profile.writing or not profile.ready then return false,"rebirth.sync" end
	if profile.transaction and not flush(profile) then return false,"rebirth.sync" end
	if profile.saved.archiveMedal then return false,"archive.claimed" end
	for _,id in ScrapData.Order do
		if not Profile.hasSpecimen(profile,id) then return false,"archive.incomplete" end
	end
	if not flush(profile,nil,nil,true) then return false,"rebirth.sync" end
	return profile.saved.archiveMedal,"archive.incomplete"
end

function Profile.save(profile)
	return flush(profile)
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
