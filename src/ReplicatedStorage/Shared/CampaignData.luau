-- Order is also the save format. A frontier of 7 means the Titan transmission was received.
local Route = {}
Route.order = {"earth","mars","venus","ceres","europa","titan"}
Route.rank = {}
for i,id in Route.order do Route.rank[id] = i end
Route.worlds = {
	mars   = {price=600,  yield=2, ship="Арес",    english="Ares",   scrap={"regolith","roverHub"}, tint={255,149,92}},
	venus  = {price=1080, yield=3, ship="Аврора",  english="Aurora", scrap={"aerocell","radiator"}, tint={255,194,81}},
	ceres  = {price=1680, yield=4, ship="Базальт", english="Basalt", scrap={"towJaw","orePod"}, tint={194,170,255}},
	europa = {price=2400, yield=5, ship="Полюс",   english="Pole",   scrap={"cryoBit","iceCore"}, tint={112,229,255}},
	titan  = {price=3300, yield=6, ship="Эфир",    english="Aether", scrap={"sonar","buoy"}, tint={119,247,193}},
}
function Route.allowed(frontier, id)
	return Route.rank[id] ~= nil and Route.rank[id] <= frontier
end
return Route
