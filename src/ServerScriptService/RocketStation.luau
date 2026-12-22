local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RocketProgress = require(ReplicatedStorage.Shared:WaitForChild("RocketProgress"))
local FlightData=require(ReplicatedStorage.Shared:WaitForChild("FlightData"))
local LaunchProgram = require(script.Parent:WaitForChild("LaunchProgram"))
local RocketStation = {}

function RocketStation.new(model,quickTest)
	local rocket = model:WaitForChild("Rocket")
	local template=rocket:Clone()
	template.Parent=nil
	local launchPoint = model:WaitForChild("LaunchPoint")
	local launchPrompt = launchPoint:WaitForChild("LaunchPrompt")
	local gantry = model:WaitForChild("Crew Boarding Gantry")
	local lift = gantry:WaitForChild("Crew Lift")
	local home = gantry:WaitForChild("Lift Home").CFrame
	local dock = gantry:WaitForChild("Lift Dock").CFrame
	local function newProgress(tier)
		local state=RocketProgress.new(tier)
		if quickTest and state.tier==1 then
			state.costs=table.create(#RocketProgress.Sections,0)
			state.costs[1]=1
		end
		return state
	end
	local state=newProgress()
	local program = LaunchProgram.new(model,rocket,gantry)
	state.programCompleted = 0
	state.programEvent = 0
	local queue = {}
	local draining = false
	local sections

	local function prepare()
		sections = {}
		for index, definition in RocketProgress.Sections do
			local parts = {}
			for _, part in rocket:WaitForChild(definition.name):GetDescendants() do
				if part:IsA("BasePart") and part.Transparency < 1 then
					parts[part] = {color=part.Color,material=part.Material,alpha=part.Transparency,shadow=part.CastShadow}
					part.Color = Color3.fromRGB(142,164,170)
					part.Material = Enum.Material.SmoothPlastic
					part.Transparency = .84
					part.CastShadow = false
				end
			end
			sections[index] = {parts=parts,complete=false}
		end
	end

	local function render()
		for index, section in sections do
			local complete = index<state.stage or (index==state.stage and state.phase~="building")
			if complete and not section.complete then
				section.complete = true
				for part, appearance in section.parts do
					part.Color = appearance.color
					part.Material = appearance.material
					part.Transparency = appearance.alpha
					part.CastShadow = appearance.shadow
				end
			end
		end
		model:SetAttribute("RocketTotal",RocketProgress.total(state))
		model:SetAttribute("RocketBlocks",state.blocks)
		model:SetAttribute("RocketCountdown",state.countdown)
		model:SetAttribute("RocketStage",state.stage)
		model:SetAttribute("RocketTier",state.tier)
		model:SetAttribute("RocketPhase",state.phase)
		launchPrompt.Enabled = state.phase == "launched" or (state.phase == "ready" and not draining
			and state.programCompleted == #RocketProgress.Milestones)
	end

	local function addBlocks(blocks)
		if quickTest and state.tier==1 and state.phase=="building" and blocks>=1 then
			state.blocks=1
			state.stage=#RocketProgress.Sections
			state.paid=0
			state.phase="ready"
			render()
			return 1,#RocketProgress.Sections
		end
		local added,completed=RocketProgress.addBlocks(state,blocks)
		if added>0 then render() end
		return added,completed
	end

	local function runEvents(events,beforeEvent,onStart,onChange)
		for _, event in events do table.insert(queue,event) end
		if draining or #queue==0 then return end
		draining = true
		render()
		task.defer(function()
			while #queue>0 do
				local event=table.remove(queue,1)
				local index=event.index
				if index>state.programCompleted then
					state.programEvent=index
					beforeEvent(index)
					if index>state.programCompleted then
						state.programCompleted=index
						onStart(event)
						program.play(index,quickTest)
					end
					state.programEvent=0
					onChange()
				end
			end
			draining=false
			render()
			onChange()
		end)
	end

	local function selectProject(tier)
		if draining or state.phase=="boarding" or state.phase=="countdown" or state.phase=="flying" then return false end
		if tier==state.tier and state.phase~="launched" then return false end
		local nextState=newProgress(tier)
		for key,value in nextState do state[key]=value end
		state.programCompleted=0
		state.programEvent=0
		state.phaseAt=nil
		program.resetBridge()
		rocket:Destroy()
		rocket=template:Clone()
		prepare()
		rocket.Parent=model
		program=LaunchProgram.new(model,rocket,gantry)
		render()
		return true
	end

	local function merge(project)
		if not project then return {} end
		if project.checks>state.programCompleted then
			state.programCompleted=project.checks
			program.restore(project.checks)
		end
		local milestones={}
		while state.blocks<project.blocks and state.phase=="building" do
			local added, section=addBlocks(project.blocks-state.blocks)
			if added<=0 then break end
			if quickTest and state.tier==1 then
				for index=state.programCompleted+1,#RocketProgress.Milestones do table.insert(milestones,index) end
			else
				local index=RocketProgress.MilestoneAtSection[section]
				if index and index>state.programCompleted then table.insert(milestones,index) end
			end
		end
		render()
		return milestones
	end

	local function canLaunch()
		return state.phase == "ready" and not draining and state.programCompleted == #RocketProgress.Milestones
	end

	local function launch(onChange, onLaunched, isSkipping, coop)
		if not canLaunch() then
			return
		end

		state.phase = "boarding"
		state.phaseAt = workspace:GetServerTimeNow()
		render()
		onChange()
		local airlock = rocket:WaitForChild("Upper"):WaitForChild("Crew Airlock")
		local hatch = airlock:WaitForChild("Pressure Hatch")
		local shut = airlock:WaitForChild("Shut").CFrame
		while not isSkipping() do
			local elapsed = workspace:GetServerTimeNow() - state.phaseAt
			local raise, swing = FlightData.boarding(elapsed)
			lift:PivotTo(home:Lerp(dock, raise))
			hatch:PivotTo(FlightData.hatchPose(shut, swing))
			if elapsed >= FlightData.BoardingTime then break end
			RunService.Heartbeat:Wait()
		end
		hatch:PivotTo(shut)

		state.phase = "countdown"
		state.phaseAt = workspace:GetServerTimeNow()
		state.countdown = 0
		render()
		onChange()
		local function hold(seconds)
			local deadline=workspace:GetServerTimeNow()+seconds
			while not isSkipping() and workspace:GetServerTimeNow()<deadline do
				RunService.Heartbeat:Wait()
			end
		end
		hold(FlightData.CabinHoldTime)
		for remaining = if coop then FlightData.CoopCountdown else 3, 1, -1 do
			if isSkipping() then break end
			state.countdown = remaining
			render()
			onChange()
			hold(1)
		end

		state.phase = "flying"
		state.phaseAt = workspace:GetServerTimeNow()
		state.countdown = 0
		render()
		onChange()

		local exhaust = rocket:WaitForChild("Exhaust")
		local fire = Instance.new("Fire")
		fire.Color = Color3.fromRGB(255, 195, 86)
		fire.SecondaryColor = Color3.fromRGB(174, 64, 32)
		fire.Size = 14
		fire.Heat = 12
		fire.Parent = exhaust

		local smokeSource = Instance.new("Part")
		smokeSource.Name = "LaunchSmoke"
		smokeSource.Anchored = true
		smokeSource.CanCollide = false
		smokeSource.CanQuery = false
		smokeSource.CanTouch = false
		smokeSource.Transparency = 1
		smokeSource.Position = exhaust.Position - Vector3.new(0, 0.7, 0)
		smokeSource.Parent = model

		local smoke = Instance.new("Smoke")
		smoke.Color = Color3.fromRGB(184, 169, 147)
		smoke.Opacity = 0.40
		smoke.RiseVelocity = 12
		smoke.Size = 15
		smoke.Parent = smokeSource

		local origin = rocket:GetPivot()
		local elapsed = 0
		while elapsed < FlightData.AscentTime and not isSkipping() do
			elapsed += RunService.Heartbeat:Wait()
			local t = math.min(elapsed / FlightData.AscentTime, 1)
			rocket:PivotTo(origin + Vector3.new(0, 164 * t ^ 2, 0))
			lift:PivotTo(dock:Lerp(home, FlightData.ease(elapsed, .90, FlightData.AscentTime)))
		end

		lift:PivotTo(home)
		rocket:Destroy()
		smoke.Enabled = false
		task.delay(4, function()
			smokeSource:Destroy()
		end)
		state.phase = "launched"
		render()
		onLaunched()
	end

	prepare()
	render()
	return {
		state = state,
		addBlocks = addBlocks,
		runEvents=runEvents,
		canLaunch=canLaunch,
		selectProject=selectProject,
		merge=merge,
		launch = launch,
		launchPoint = launchPoint,
		shipPosition = template:WaitForChild("Exhaust").Position,
		launchPrompt = launchPrompt,
	}
end

return RocketStation
