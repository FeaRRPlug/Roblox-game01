local TreeData = {}

TreeData.Requirements = {
	income={"press","luck"},
	pressEngineering={"press","luck"},
	movement={"radius","force"},
	overload={"impulse","radius"},
	drone={"force","cap"},
	automation={"cap","press"},
	dismantle={"luck","impulse"},
	thermal={"income","pressEngineering"},
	swarm={"drone","navigation"},
	navigation={"drone","automation"},
	quantum={"overload","dismantle"},
	smelting={"dismantle","income"},
}

TreeData.Branches = {
	{id="income", accent=0xF2C45B, stat="income", values={.05,.07,.09}},
	{id="press", accent=0xE58945, stat="pressTime", values={.05,.07,.09}},
	{id="pressEngineering", accent=0xF19B55, stat="extraBlock", values={.05,.03,.04}},
	{id="force", accent=0x63A8F5, stat="force", values={.10,.12,.15}, levels=7},
	{id="movement", accent=0x66DDB3, stat="movement", values={.05,.06,.07}},
	{id="impulse", accent=0xFF735F, stat="impulse", values={.05,.07,.09}},
	{id="overload", accent=0xF064A1},
	{id="cap", accent=0xE8B34E, stat="capacity", values={.50,.25,.30}, levels=7},
	{id="drone", accent=0x71D7F2, stat="drone", values={.05,.07,.09}},
	{id="automation", accent=0x75D99A},
	{id="radius", accent=0x46DCC4, stat="radius", values={1,1,1.5}, levels=7},
	{id="dismantle", accent=0xE78AAB},
	{id="luck", accent=0xB98AF0, stat="luck", values={.01,.015,.02}},
	{id="thermal", accent=0xFF874D, stat="thermal", values={.04,.04,.06}},
	{id="swarm", accent=0x99E589, worlds={4,4,5,5,6,6}},
	{id="navigation", accent=0x4ABEFF, stat="navigation", values={.05,.05,.05}},
	{id="quantum", accent=0xDD89FF, stat="quantum", values={.03,.03,.04}},
	{id="smelting", accent=0xFFD680, stat="smelting", values={.05,.05,.07}},
}

local root = {id="root", cost=0, effect={}}
TreeData.Nodes = {root}
TreeData.ById = {root=root}
local firstCost = 60 -- One base batch including the first deposit bonus.
for index, branch in TreeData.Branches do
	local advanced = TreeData.Requirements[branch.id] ~= nil
	for level = 1, branch.levels or 6 do
		local band = if level==1 then 1 elseif level<=3 then 2 else 3
		local effect
		if branch.id=="swarm" then
			effect=if level==1 then {wing=1} else {wingSpeed=.10}
		elseif branch.id=="automation" then
			if level==1 then effect={droneRange=.08}
			elseif level<=3 then effect={sortSpeed=.10}
			elseif level%2==0 then effect={droneRange=.12}
			else effect={sortSpeed=.12} end
		elseif branch.id=="dismantle" then
			effect={dismantle=({.10,.12,.15})[band], alloy=if band==3 then .02 else .01}
		elseif branch.id=="overload" then
			effect=if level==1 then {} else {impulse=.03}
		else
			if branch.id=="cap" and level==2 then band=1 end
			effect={[branch.stat]=branch.values[band]}
		end
		local node = {
			id=branch.id..level, branch=branch, direction=index, level=level,
			parent=if level==1 then "root" else branch.id..(level-1),
			cost=math.round(firstCost*1.65^(level-1)), effect=effect,
			frontier=if branch.worlds then branch.worlds[level]
				elseif level<=2 then (if advanced then 2 else 1) else math.min(level,6),
			overload=if branch.id=="overload" then {rate=({.05,.06,.07})[band], limit=band+2} else nil,
		}
		table.insert(TreeData.Nodes,node)
		TreeData.ById[node.id]=node
	end
end

local function hasBranchRequirements(needed,purchased,dronePass)
	for _,id in needed do
		if not TreeData.owns(id.."1",purchased,dronePass) or purchased[id.."2"] ~= true then return false end
	end
	return true
end

function TreeData.visible(node,frontier,purchased,dronePass)
	local needed = node.branch and TreeData.Requirements[node.branch.id]
	return not needed or ((frontier or 1)>=2 and hasBranchRequirements(needed,purchased,dronePass))
end

function TreeData.owns(id,purchased,dronePass)
	return purchased[id] == true or (id == "drone1" and dronePass == true)
end

function TreeData.droneLevel(purchased, dronePass)
	if not TreeData.owns("drone1", purchased, dronePass) then return 0 end
	local level = 1
	while TreeData.ById["drone"..(level+1)] and purchased["drone"..(level+1)] do
		level += 1
	end
	return level
end

function TreeData.available(node,frontier,purchased,dronePass)
	return TreeData.visible(node,frontier,purchased,dronePass)
		and (frontier or 1)>=(node.frontier or 1)
end

function TreeData.lockReason(node,frontier,purchased,dronePass)
	local needed = TreeData.Requirements[node.branch.id]
	if needed then
		if (frontier or 1)<2 then return "upgrade.world.2" end
		if not hasBranchRequirements(needed,purchased,dronePass) then return "research.branchPrerequisite" end
	end
	return "upgrade.world."..node.frontier
end

return TreeData
