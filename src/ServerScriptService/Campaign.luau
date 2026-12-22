local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local FlightData = require(Shared:WaitForChild("FlightData"))
local Route = require(Shared:WaitForChild("CampaignData"))
local RocketProgress = require(Shared:WaitForChild("RocketProgress"))
local Profile = require(script.Parent:WaitForChild("RebirthProfile"))
local Campaign = {}
Campaign.__index = Campaign

-- Server-only keys. Each new attempt gets a revision, so two simultaneous taps
-- from the crew can never advance the same question twice.
local function problem(id,round,random)
	local answer=random:NextInteger(1,3)
	local labels={"square","triangle","circle"}
	if id=="mars" then
		labels={"low","low","low"}
		labels[answer]="full"
	elseif id=="venus" or id=="europa" then
		labels[answer]=if id=="venus" then "snow" else "ice"
	elseif id=="ceres" then
		for i=1,3 do labels[i]=tostring(if i==answer then round else round+3+i) end
	end
	return {buttons=labels,lit=if id=="titan" then answer else nil},answer
end

local function preparePuzzle(job,id,random)
	local signalActive=id=="titan" and job.signals<Route.titanSignalsAvailable(job.paid,job.total)
	if not signalActive and (job.paid<job.total or job.round>3) then return end
	job.signalActive=signalActive
	job.puzzle,job.answer=problem(id,if signalActive then job.signals+1 else job.round,random)
	if signalActive then
		job.puzzle.clue=job.puzzle.buttons[job.answer]
		job.puzzle.lit=nil
	end
end

local function draw(job)
	local fraction=job.paid/job.total
	for _,part in job.parts do
		local visible=fraction>=part.at
		part.body.Transparency=if visible then part.alpha else 1
		part.body.CanCollide=visible and part.solid
	end
end

function Campaign:attach(id,region,press)
	local complex=region:WaitForChild("Flight Complex")
	local control=complex:WaitForChild("Ignition control"):WaitForChild("Ignition")
	local ship=if id=="mars" then region:WaitForChild("Exterior launch complex"):WaitForChild("Mars expedition rocket")
		else complex:WaitForChild("Orbiter")
	local job=self.jobs[id]
	job.pad,job.prompt,job.ship,job.press=control,control:WaitForChild("Ignition Prompt"),ship,press
	job.parts={}
	for _,section in ship:GetChildren() do
		local threshold=RocketProgress.ExpeditionThresholds[section.Name]
		if not threshold then continue end
		for _,p in section:GetDescendants() do
			if p:IsA("BasePart") then
				table.insert(job.parts,{body=p,at=threshold,alpha=p.Transparency,solid=p.CanCollide})
			end
		end
	end
	draw(job)
	local api=self.api
	local prompt=job.prompt
	prompt.Triggered:Connect(function(player)
		local state=api.states[player]
		if job.pad==control and state and state.biome==id and not state.travelling and api.near(player,control,prompt) then
			api.send(player)
			api.remote:FireClient(player,"open",id)
		end
	end)
end

function Campaign:detach(id)
	local job=self.jobs[id]
	if job.timer then task.cancel(job.timer) end
	job.timer,job.flying=nil,false
	job.pad,job.prompt,job.ship,job.press,job.parts=nil,nil,nil,nil,nil
	job.revision+=1
end

function Campaign:frontier(state)
	return math.max(Profile.frontier(state.profile),self.preview)
end

function Campaign:snapshot(state)
	local job=self.jobs[state.biome]
	local summary={frontier=self:frontier(state)}
	if job and job.pad then
		summary.built=job.paid
		summary.price=job.total
		summary.pad=job.pad.Position
		summary.rocketModel=job.ship
		summary.press=job.press.Position
		summary.round=job.round
		summary.revision=job.revision
		summary.puzzle=job.puzzle
		summary.signalActive=job.signalActive
		if state.biome=="titan" then summary.signals=job.signals end
		summary.busy=job.flying
	end
	return summary
end

function Campaign:update(id)
	for member,state in self.api.states do
		if state.biome==id then self.api.send(member) end
	end
end

function Campaign:projects()
	local projects={}
	for id,job in self.jobs do
		projects[id]={blocks=job.paid, checks=job.round-1, launched=job.launched,
			signals=if id=="titan" then job.signals else nil}
	end
	return projects
end

function Campaign:merge(projects)
	for id,job in self.jobs do
		local project=projects[id]
		if not project then continue end
		local paid=math.min(job.total,math.max(job.paid,project.blocks))
		local round=math.max(job.round,math.min(4,project.checks+1))
		local signals=math.max(job.signals,project.signals or 0)
		job.launched=job.launched or project.launched
		if paid==job.paid and round==job.round and signals==job.signals then continue end
		job.paid,job.round,job.signals=paid,round,signals
		job.revision+=1
		job.puzzle,job.answer,job.signalActive=nil,nil,false
		preparePuzzle(job,id,self.random)
		if job.parts then draw(job) end
		self:update(id)
	end
end

function Campaign:deposit(id,blocks)
	local job=self.jobs[id]
	if not job or job.paid>=job.total or blocks<=0 then return end
	local added=if self.quick then 1 else blocks*Route.worlds[id].yield
	job.paid=math.min(job.total,job.paid+added)
	draw(job)
	if not job.puzzle then
		preparePuzzle(job,id,self.random)
		if job.puzzle then job.revision+=1 end
	end
	self:update(id)
end

function Campaign:launch(player,id,job)
	local api=self.api
	local rank=Route.rank[id]+1
	local target=Route.order[rank]
	if not target and Profile.frontier(api.states[player].profile)>=rank then return end
	local crew={}
	local at=workspace:GetServerTimeNow()+.35
	local coop=api.teamSize()>1
	local extra=if coop then FlightData.CoopCountdown-1.6 else 0
	local ignition=at+FlightData.BoardingTime+FlightData.CabinHoldTime+1.6+extra
	for member,state in api.states do
		local root=api.root(member)
		if not state.initialized or state.biome~=id or not root or state.travelling or not state.profile.ready then continue end
		if not Route.allowed(self:frontier(state),id) or (not target and Profile.frontier(state.profile)>=rank) then continue end
		if member==player or (root.Position-job.pad.Position).Magnitude<=24 then
			table.insert(crew,{player=member,state=state,root=root})
		end
	end
	if #crew==0 then return end
	local ids={player.UserId}
	for _,seat in crew do if seat.player~=player then table.insert(ids,seat.player.UserId) end end
	job.flying=true
	job.revision+=1
	local function finish(skipping)
		if not job.flying then return end
		job.timer=nil
		job.flying=false
		job.launched=true
		local landings={}
		for _,seat in crew do
			local member,state=seat.player,seat.state
			if api.states[member]~=state then continue end
			api.skipFlight[member]=nil
			if seat.root.Parent then seat.root.Anchored=false end
			state.travelling=false
			if target then
				if not api.travel(member,target,id,landings,skipping) then api.remote:FireClient(member,"close") end
			else
				Profile.unlock(state.profile,rank)
				task.spawn(Profile.save,state.profile)
				api.remote:FireClient(member,"signal",id,workspace:GetServerTimeNow())
			end
			api.send(member)
		end
		self:update(id)
	end
	job.timer=task.delay(ignition+5-workspace:GetServerTimeNow(),finish)
	local function skip()
		if not job.timer or (coop and workspace:GetServerTimeNow()<ignition) then return end
		task.cancel(job.timer)
		finish(true)
	end
	for _,seat in crew do
		seat.state.travelling=true
		api.skipFlight[seat.player]=skip
		seat.root.Anchored=true
		api.remote:FireClient(seat.player,"ascent",id,at,job.ship:GetPivot().Position,ids,coop)
	end
	self:update(id)
end

function Campaign.new(api)
	local self=setmetatable({jobs={},api=api,random=Random.new(),quick=api.quick,
		preview=Route.rank[api.preview] or 1},Campaign)
	for id in Route.worlds do
		self.jobs[id]={paid=0,launched=false,total=if api.quick then 1 else Route.worlds[id].price,
			round=1,signals=0,revision=0,flying=false}
	end
	api.remote.OnServerEvent:Connect(function(player,id,rev,choice)
		local state=api.states[player]
		if not state or not state.initialized or state.travelling or id~=state.biome or not state.profile.ready then return end
		local job=self.jobs[id]
		if not job or not job.pad or job.flying or job.revision~=rev then return end
		if not job.signalActive and job.paid<job.total then return end
		if not Route.allowed(self:frontier(state),id) or not api.near(player,job.pad,job.prompt) then return end
		local now=os.clock()
		if now-(state.lastCommand or -math.huge)<.25 then return end
		state.lastCommand=now
		if job.round>3 and not job.signalActive then
			if choice=="launch" and (id~="titan" or job.signals==3) then self:launch(player,id,job) end
			return
		end
		if type(choice)~="number" or choice%1~=0 or choice<1 or choice>3 then return end
		if choice==job.answer then
			if job.signalActive then
				job.signals+=1
				task.defer(Profile.save,state.profile)
			else
				job.round+=1
			end
		else
			api.remote:FireClient(player,"retry",id)
		end
		job.revision+=1
		job.puzzle,job.answer,job.signalActive=nil,nil,false
		preparePuzzle(job,id,self.random)
		self:update(id)
	end)
	return self
end
return Campaign
