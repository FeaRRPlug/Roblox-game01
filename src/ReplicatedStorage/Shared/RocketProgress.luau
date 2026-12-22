local RocketProgress = {}
RocketProgress.Sections = {
	{ name = "Engine", blocks = 8 },
	{ name = "Core", blocks = 26 },
	{ name = "Booster1", blocks = 8 },
	{ name = "Booster2", blocks = 8 },
	{ name = "Booster3", blocks = 8 },
	{ name = "Booster4", blocks = 8 },
	{ name = "Upper", blocks = 10 },
	{ name = "Payload", blocks = 6 },
	{ name = "Fairing", blocks = 12 },
	{ name = "Decor", blocks = 6 },
}

RocketProgress.ProjectPrices = {70,140}
RocketProgress.ExpeditionThresholds = {
	Engine=.001,Core=.18,Booster1=.34,Booster2=.46,Booster3=.55,Booster4=.61,
	Upper=.69,Payload=.82,Fairing=.94,Decor=1,
}
RocketProgress.TotalBlocks = RocketProgress.ProjectPrices[1]
RocketProgress.Milestones = {
	{id="engine", section=1, reward=150, expeditionReward=330, duration=3.0},
	{id="bridge", section=6, reward=300, expeditionReward=650, duration=3.4},
	{id="power", section=10, reward=550, expeditionReward=1120, duration=3.0},
}
RocketProgress.MilestoneAtSection = {}
function RocketProgress.expeditionChecks(blocks,total)
	local reached=0
	for index,milestone in RocketProgress.Milestones do
		local name=RocketProgress.Sections[milestone.section].name
		if blocks<math.ceil(total*RocketProgress.ExpeditionThresholds[name]) then break end
		reached=index
	end
	return reached
end
RocketProgress.MilestoneById = {}
for index, milestone in RocketProgress.Milestones do
	RocketProgress.MilestoneAtSection[milestone.section]=index
	RocketProgress.MilestoneById[milestone.id]=milestone
	RocketProgress.MilestoneById[milestone.id..".expedition"]={reward=milestone.expeditionReward}
end

function RocketProgress.rewardKey(index,tier)
	local id=RocketProgress.Milestones[index].id
	return if tier==2 then id..".expedition" else id
end

RocketProgress.LaunchReward = 100

function RocketProgress.quote(tier)
	local total=RocketProgress.ProjectPrices[tier]
	local previousBoundary, weight = 0,0
	local costs = {}
	for index, section in RocketProgress.Sections do
		weight += section.blocks
		local boundary = math.floor(total*weight/100+.5)
		costs[index] = boundary-previousBoundary
		previousBoundary = boundary
	end
	return costs
end

function RocketProgress.new(tier)
	return {
		tier=tier or 1,stage=1,paid=0,blocks=0,phase="building",countdown=0,
		costs=RocketProgress.quote(tier or 1),
	}
end

function RocketProgress.total(state)
	local total = 0
	for _, cost in state.costs do total += cost end
	return total
end

function RocketProgress.addBlocks(state, blocks)
	if state.phase ~= "building" then return 0 end
	local added = math.clamp(blocks,0,state.costs[state.stage]-state.paid)
	state.paid += added
	state.blocks += added
	if state.paid ~= state.costs[state.stage] then return added end

	local completed=state.stage
	if completed==#state.costs then
		state.phase="ready"
	else
		state.stage += 1
		state.paid = 0
	end
	return added,completed
end

function RocketProgress.completedCount(state)
	return if state.phase=="building" then state.stage-1 else #state.costs
end

return RocketProgress
