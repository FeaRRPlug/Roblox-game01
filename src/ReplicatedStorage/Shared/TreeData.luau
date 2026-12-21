local TreeData = {}

local requirements = {
	press={"income2","cap2"},
	luck={"radius3","force2"},
	overload={"force3","impulse3"},
	automation={"radius3","income3"},
	dismantle={"force3","income3"},
	pressEngineering={"cap3","impulse3"},
}

TreeData.Branches = {
	{id="income", accent=0xF2C45B, cost=40, stat="income", values={.05,.07,.09}},
	{id="press", accent=0xE58945, cost=40, stat="pressTime", values={.05,.07,.09}},
	{id="pressEngineering", accent=0xF19B55, cost=50, stat="extraBlock", values={.05,.03,.04}},
	{id="force", accent=0x63A8F5, cost=35, stat="force", values={.10,.12,.15}, levels=7},
	{id="movement", accent=0x66DDB3, cost=35, stat="movement", values={.05,.06,.07}},
	{id="impulse", accent=0xFF735F, cost=35, stat="impulse", values={.05,.07,.09}},
	{id="overload", accent=0xF064A1, cost=45},
	{id="cap", accent=0xE8B34E, cost=40, stat="capacity", values={.10,.12,.15}, levels=7},
	{id="drone", accent=0x71D7F2, cost=40, stat="drone", values={.05,.07,.09}},
	{id="automation", accent=0x75D99A, cost=40},
	{id="radius", accent=0x46DCC4, cost=50, stat="radius", values={1,1,1.5}, levels=7},
	{id="dismantle", accent=0xE78AAB, cost=45},
	{id="luck", accent=0xB98AF0, cost=35, stat="luck", values={.01,.015,.02}},
}

local root = {id="root", cost=0, effect={}}
TreeData.Nodes = {root}
TreeData.ById = {root=root}
local budgets = {1800,2100,2400,2700,3000,3300,3300}
local weights, allocated = {}, {}
for _, branch in TreeData.Branches do
	for level = 1, branch.levels or 6 do
		weights[level]=(weights[level] or 0)+branch.cost
	end
end
for index, branch in TreeData.Branches do
	for level = 1, branch.levels or 6 do
		local band = if level==1 then 1 elseif level<=3 then 2 else 3
		local effect
		if branch.id=="automation" then
			if level==1 then effect={droneRange=.08}
			elseif level<=3 then effect={sortSpeed=.10}
			elseif level%2==0 then effect={droneRange=.12}
			else effect={sortSpeed=.12} end
		elseif branch.id=="dismantle" then
			effect={dismantle=({.10,.12,.15})[band], alloy=if band==3 then .02 else .01}
		elseif branch.id=="overload" then
			effect=if level==1 then {} else {impulse=.03}
		else
			effect={[branch.stat]=branch.values[band]}
		end
		local previous=allocated[level] or 0
		allocated[level]=previous+branch.cost
		local cost=math.round(budgets[level]*allocated[level]/weights[level])
			-math.round(budgets[level]*previous/weights[level])
		local node = {
			id=branch.id..level, branch=branch, direction=index, level=level,
			parent=if level==1 then "root" else branch.id..(level-1),
			cost=cost, effect=effect,
			frontier=level,
			overload=if branch.id=="overload" then {rate=({.05,.06,.07})[band], limit=band+2} else nil,
		}
		table.insert(TreeData.Nodes,node)
		TreeData.ById[node.id]=node
	end
end

function TreeData.visible(node,purchased)
	local needed = node.branch and requirements[node.branch.id]
	if not needed then return true end
	return purchased[needed[1]] == true and purchased[needed[2]] == true
end

function TreeData.owns(id,purchased,dronePass)
	return purchased[id] == true or (id == "drone1" and dronePass == true)
end

function TreeData.available(node,frontier,purchased)
	return node.id ~= "drone1" and TreeData.visible(node,purchased)
		and (frontier or 1)>=(node.frontier or 1)
end

function TreeData.lockReason(node,purchased)
	if node.id == "drone1" then return "research.dronePass" end
	if not TreeData.visible(node,purchased) then return "message.prerequisite" end
	return "upgrade.world."..node.frontier
end

return TreeData
