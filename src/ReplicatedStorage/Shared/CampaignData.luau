-- Order is also the save format. A frontier of 7 means the Titan transmission was received.
local Route = {}
Route.order = {"earth","mars","venus","ceres","europa","titan"}
Route.rank = {}
for i,id in Route.order do Route.rank[id] = i end
-- A full base hold produces one press block before the world's yield multiplier.
Route.baseRocketTrips = 70
Route.titanSignalThresholds = {.25,.5,.75}
function Route.titanSignalsAvailable(paid,total)
	local count=0
	for _,threshold in Route.titanSignalThresholds do
		if paid<math.ceil(total*threshold) then break end
		count+=1
	end
	return count
end
Route.worlds = {
	mars   = {yield=2, ship="Арес",    english="Ares",   scrap={"regolith","roverHub"}, tint={255,149,92}},
	venus  = {yield=3, ship="Аврора",  english="Aurora", scrap={"aerocell","radiator"}, tint={255,194,81}},
	ceres  = {yield=4, ship="Базальт", english="Basalt", scrap={"towJaw","orePod"}, tint={194,170,255}},
	europa = {yield=5, ship="Полюс",   english="Pole",   scrap={"cryoBit","iceCore"}, tint={112,229,255}},
	titan  = {yield=6, ship="Эфир",    english="Aether", scrap={"sonar","buoy"}, tint={119,247,193}},
}
for _,world in Route.worlds do world.price = Route.baseRocketTrips*world.yield end
function Route.allowed(frontier, id)
	return Route.rank[id] ~= nil and Route.rank[id] <= frontier
end
return Route
