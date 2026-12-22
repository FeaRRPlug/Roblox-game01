local Yard = {}
Yard.ResearchDroneSpeed=48
Yard.Contracts = {
	{id = "collect", goal = 12, reward = 15},
	{id = "press", goal = 30, reward = 20},
	{id = "find", goal = 6, reward = 25},
}
Yard.SortRates={common=1.35,rare=2.15,gold=3.2,obsidian=3.8,diamond=4.4}
Yard.PreOrbitDroneLevel=7
Yard.Drones = {
	{id="hauler", product="yard.drone.hauler", cost=25, stat="capacity",
		values={2,4,7,8,9,10,11,12,13,14,15,16,17,18,19}, curve=1},
	{id="scanner", product="yard.drone.scanner", cost=40, stat="sort",
		values={.06,.08,.10,.12,.14,.16,.18,.20,.22,.24,.26,.28,.30,.32,.35}, curve=1.10},
	{id="engineer", product="yard.drone.engineer", cost=55, stat="income",
		values={.10,.16,.24,.25,.26,.27,.28,.29,.30,.31,.32,.33,.34,.35,.36}, curve=1.19},
}
for _,drone in Yard.Drones do
	drone.upgradeCosts={}
	for rank=1,#drone.values-1 do
		drone.upgradeCosts[rank]=5*math.round(drone.curve*(23+4.1*rank+.23*rank^2)/5)
	end
end

Yard.ContractById = {}
Yard.DroneById = {}
for _, job in Yard.Contracts do Yard.ContractById[job.id] = job end
for _, drone in Yard.Drones do Yard.DroneById[drone.id] = drone end

function Yard.droneProduct(drone, level)
	return drone.product .. ".level" .. level
end

function Yard.droneLevel(drone, owned)
	if not owned[drone.product] then return 0 end
	local level = 1
	while level < #drone.values and owned[Yard.droneProduct(drone, level + 1)] do
		level += 1
	end
	return level
end

function Yard.day(unix)
	return math.floor((unix or os.time()) / 86400)
end

function Yard.empty(day)
	return {day = day, tasks = {}}
end

function Yard.read(value)
	local day = type(value) == "table" and value.day
	if type(day) ~= "number" or day < 0 or day % 1 ~= 0 or type(value.tasks) ~= "table" then
		return Yard.empty(-1)
	end
	local result = Yard.empty(day)
	for _, job in Yard.Contracts do
		local data = value.tasks[job.id]
		if job.id=="find" and data==nil then
			local old=value.tasks.sort
			if type(old)=="table" and old.claimed==true then data={count=job.goal,claimed=true} end
		end
		if type(data) == "table" and type(data.count) == "number" and data.count == data.count then
			result.tasks[job.id] = {
				count = math.clamp(math.floor(data.count), 0, job.goal),
				claimed = data.claimed == true and data.count >= job.goal,
			}
		end
	end
	return result
end

function Yard.merge(base, delta)
	if not delta or delta.day < base.day then return base end
	if delta.day > base.day then base = Yard.empty(delta.day) end
	for _, job in Yard.Contracts do
		local added = delta.tasks[job.id]
		if added ~= nil then
			local old = base.tasks[job.id]
			if not old then
				old = {count = 0, claimed = false}
				base.tasks[job.id] = old
			end
			old.count = math.min(job.goal, old.count + added)
		end
	end
	return base
end

return Yard
