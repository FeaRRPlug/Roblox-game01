-- Дерево прокачки «МАГНИТА».
-- q, r — координаты гекса; parent — предыдущий узел; effect — что даёт.

local TreeData = {}

TreeData.Nodes = {
	{ id = "root", q = 0, r = 0, name = "Новый", desc = "Старт", cost = 0, parent = nil, effect = {} },

	-- Радиус (влево)
	{ id = "radius1", q = -1, r = 0, name = "Магнит I", desc = "+2 к радиусу", cost = 50, unlockAt = 0, parent = "root", effect = { radius = 2 } },
	{ id = "radius2", q = -2, r = 0, name = "Магнит II", desc = "+2 к радиусу", cost = 310, unlockAt = 0.18, parent = "radius1", effect = { radius = 2 } },
	{ id = "radius3", q = -3, r = 0, name = "Магнит III", desc = "+3 к радиусу", cost = 840, unlockAt = 0.43, parent = "radius2", effect = { radius = 3 } },
	{ id = "radius4", q = -4, r = 0, name = "Магнит IV", desc = "+3 к радиусу", cost = 1915, unlockAt = 0.85, parent = "radius3", effect = { radius = 3 } },

	-- Груз (вниз)
	{ id = "cap1", q = 0, r = 1, name = "Груз I", desc = "+5 к грузу", cost = 40, unlockAt = 0, parent = "root", effect = { capacity = 5 } },
	{ id = "cap2", q = 0, r = 2, name = "Груз II", desc = "+5 к грузу", cost = 210, unlockAt = 0.18, parent = "cap1", effect = { capacity = 5 } },
	{ id = "cap3", q = 0, r = 3, name = "Груз III", desc = "+10 к грузу", cost = 770, unlockAt = 0.43, parent = "cap2", effect = { capacity = 10 } },

	-- Сила (вправо)
	{ id = "force1", q = 1, r = 0, name = "Сила I", desc = "+10 к силе", cost = 60, unlockAt = 0, parent = "root", effect = { force = 10 } },
	{ id = "force2", q = 2, r = 0, name = "Сила II", desc = "+10 к силе", cost = 325, unlockAt = 0.18, parent = "force1", effect = { force = 10 } },
	{ id = "force3", q = 3, r = 0, name = "Сила III", desc = "+15 к силе", cost = 920, unlockAt = 0.43, parent = "force2", effect = { force = 15 } },
	{ id = "force4", q = 4, r = 0, name = "Сила IV", desc = "+15 к силе", cost = 2120, unlockAt = 0.85, parent = "force3", effect = { force = 15 } },

	-- Доход (вверх)
	{ id = "income1", q = 0, r = -1, name = "Доход I", desc = "+10% к пассивному доходу", cost = 165, unlockAt = 0, parent = "root", effect = { income = 0.10 } },
	{ id = "income2", q = 0, r = -2, name = "Доход II", desc = "+15% к пассивному доходу", cost = 580, unlockAt = 0.18, parent = "income1", effect = { income = 0.15 } },
	{ id = "income3", q = 0, r = -3, name = "Доход III", desc = "+20% к пассивному доходу", cost = 1330, unlockAt = 0.76, parent = "income2", effect = { income = 0.20 } },

	-- Пресс (диагональ вверх-вправо)
	{ id = "press1", q = 1, r = -1, name = "Пресс I", desc = "+3 монеты за блок", cost = 220, unlockAt = 0, parent = "root", effect = { deposit = 3 } },
	{ id = "press2", q = 2, r = -2, name = "Пресс II", desc = "+5 монет за блок", cost = 1055, unlockAt = 0.54, parent = "press1", effect = { deposit = 5 } },

	-- Удача (диагональ вверх-влево)
	{ id = "luck1", q = -1, r = -1, name = "Удача I", desc = "+10% к редкому лому", cost = 335, unlockAt = 0, parent = "root", effect = { luck = 0.1 } },
	{ id = "luck2", q = -2, r = -2, name = "Удача II", desc = "+15% к редкому лому", cost = 1265, unlockAt = 0.56, parent = "luck1", effect = { luck = 0.15 } },

	-- Импульс (диагональ вниз-вправо)
	{ id = "impulse1", q = 1, r = 1, name = "Импульс I", desc = "+0.15 к радиусу R", cost = 285, unlockAt = 0, parent = "root", effect = { impulse = 1 } },
	{ id = "impulse2", q = 2, r = 2, name = "Импульс II", desc = "+0.15 к радиусу R", cost = 1125, unlockAt = 0.54, parent = "impulse1", effect = { impulse = 1 } },

	-- Дрон (диагональ вниз-влево)
	{ id = "drone1", q = -1, r = 1, name = "Дрон", desc = "Авто-сбор 1 лома / 4 с", cost = 590, unlockAt = 0.25, parent = "root", effect = { drone = 1 } },
	{id="radius5", parent="radius4", cost=2350, afterOrbit=true, expeditionAt=0, effect={radius=2}},
	{id="radius6", parent="radius5", cost=3400, afterOrbit=true, expeditionAt=0.83, effect={radius=2}},
	{id="cap4", parent="cap3", cost=1750, afterOrbit=true, expeditionAt=0, effect={capacity=8}},
	{id="cap5", parent="cap4", cost=2650, afterOrbit=true, expeditionAt=0.59, effect={capacity=10}},
	{id="force5", parent="force4", cost=2400, afterOrbit=true, expeditionAt=0.37, effect={force=12}},
	{id="income4", parent="income3", cost=2700, afterOrbit=true, expeditionAt=0, effect={income=0.14}},
	{id="press3", parent="press2", cost=2450, afterOrbit=true, expeditionAt=0.38, effect={deposit=5}},
	{id="luck3", parent="luck2", cost=2050, afterOrbit=true, expeditionAt=0.67, effect={luck=0.15}},
	{id="impulse3", parent="impulse2", cost=1950, afterOrbit=true, expeditionAt=0.56, effect={impulse=1}},
	{id="drone2", parent="drone1", cost=1950, afterOrbit=true, expeditionAt=0.26, effect={drone=1}},
	{id="cap6", parent="cap5", cost=3600, afterOrbit=true, frontier=3, effect={capacity=10}},
	{id="income5", parent="income4", cost=3400, afterOrbit=true, frontier=3, effect={income=0.2}},
	{id="force6", parent="force5", cost=4900, afterOrbit=true, frontier=4, effect={force=14}},
	{id="press4", parent="press3", cost=4200, afterOrbit=true, frontier=4, effect={deposit=7}},
	{id="radius7", parent="radius6", cost=6400, afterOrbit=true, frontier=5, effect={radius=2}},
	{id="cap7", parent="cap6", cost=6100, afterOrbit=true, frontier=5, effect={capacity=12}},
	{id="income6", parent="income5", cost=8200, afterOrbit=true, frontier=6, effect={income=0.25}},
	{id="press5", parent="press4", cost=7900, afterOrbit=true, frontier=6, effect={deposit=9}},
	{id="force7", parent="force6", cost=10000, afterOrbit=true, frontier=7, effect={force=22}},
	{id="impulse4", parent="impulse3", cost=9400, afterOrbit=true, frontier=7, effect={impulse=1}},
}

TreeData.ById = {}
for _, node in ipairs(TreeData.Nodes) do
	TreeData.ById[node.id] = node
end

for _,node in TreeData.Nodes do
	if node.afterOrbit and not node.frontier then
		node.frontier=if (node.expeditionAt or 0)==0 then 2 elseif node.expeditionAt<.6 then 3 else 4
	end
end

function TreeData.available(node,progress,orbitCleared,tier,frontier)
	if node.afterOrbit and frontier then return frontier>=node.frontier end
	if node.afterOrbit then
		local gate=node.expeditionAt or 0
		return orbitCleared==true and (gate==0 or (tier==2 and progress>=gate))
	end
	return orbitCleared==true or progress >= (node.unlockAt or 0)
end

return TreeData
