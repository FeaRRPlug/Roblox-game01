local Parts = require(script.Parent.Parts)
local rgb, at, turn = Color3.fromRGB, CFrame.new, CFrame.Angles
local rock, wood, leaf = Enum.Material.Rock, Enum.Material.Wood, Enum.Material.Grass
local bark, pine, spruce = rgb(91,67,54),rgb(52,93,76),rgb(42,78,79)
local gold, birch = rgb(224,150,51),rgb(197,181,149)

-- The two sloping faces meet at their tall (+Z) ends.
local function peak(s, y, height, left, right, depth, color, material)
	s.box("Slope",-left/2,y,0,depth,height,left,color,material,turn(0,math.pi/2,0),"WedgePart")
	s.box("Slope",right/2,y,0,depth,height,right,color,material,turn(0,-math.pi/2,0),"WedgePart")
end

local function mountains(parent, origin)
	local random = Random.new(271)
	for _, arc in {{-156,-82},{-54,40},{78,161}} do
		for degree=arc[1],arc[2],9 do
			local a = math.rad(degree)
			local x,z = math.cos(a)*1.12,math.sin(a)
			local h = random:NextNumber(118,218)
			local frame = origin*at(x*391,0,z*391)*turn(0,-a-math.pi/2,0)
			local far = Parts.new(parent,frame)
			local left,right = random:NextNumber(50,94),random:NextNumber(55,98)
			local stone = rgb(87,99,122):Lerp(rgb(122,130,148),random:NextNumber())
			peak(far,(h-22)/2,h+22,left,right,79,stone,rock)
			if h>179 then
				peak(far,h-14,32,left*.16,right*.16,80,rgb(218,219,213),Enum.Material.Snow)
			end

			local cliff = Parts.new(parent,origin*at(x*338,0,z*338)*turn(0,-a-math.pi/2,0))
			local rise = random:NextNumber(45,99)
			local tilt = random:NextNumber(-.39,.39)
			cliff.box("Basalt",0,rise*.38,0,77,rise+12,49,rgb(66,77,93),Enum.Material.Slate,turn(.09,0,tilt))
			cliff.box("Strata",21,rise*.19,24,51,rise*.64,23,rgb(100,89,85),rock,turn(-.16,.22,tilt-.18))
		end
	end
end

local function tree(s, kind, height, tint)
	local function crown(x,y,w,h,d,color,angle)
		s.box("Crown",x*height,y*height,0,w*height,h*height,d*height,color:Lerp(gold,tint),leaf,turn(0,angle,.09))
	end
	if kind == 5 then
		s.beam(0,-2,0,4,height,0,2,bark,wood)
		s.beam(2,height*.45,0,-7,height*.71,1,1.3,bark,wood)
		s.beam(3,height*.62,0,10,height*.83,-1,1.1,bark,wood)
		s.beam(-6,height*.67,1,-7,height*.88,1,.76,bark,wood)
		return
	end
	local bend = if kind==4 then height*.22 else 0
	s.beam(0,-2,0,bend,height*.9,0,height*.047,if kind==3 then birch else bark,wood)
	if kind==1 then
		for i=0,2 do
			local w = height*(.24-i*.047)
			peak(s,height*(.39+i*.207),height*.4,w,w,w*1.25,spruce:Lerp(pine,i*.27+tint),leaf)
		end
	elseif kind==2 then
		crown(-.075,.7,.33,.23,.33,pine,.54)
		crown(.08,.81,.32,.21,.3,spruce,-.35)
		crown(-.02,.93,.22,.17,.22,pine,.22)
	elseif kind==3 then
		crown(-.085,.64,.27,.39,.28,rgb(196,106,38),.3)
		crown(.09,.74,.29,.38,.27,gold,-.3)
		crown(0,.88,.25,.28,.24,rgb(244,181,64),.8)
	else
		crown(.04,.48,.51,.13,.35,spruce,.37)
		crown(.24,.71,.56,.14,.41,pine,-.22)
		crown(.26,.9,.41,.13,.28,pine,.24)
	end
end

-- Ellipses sit outside the fence, between road and mill footprints.
local groves = {
	{-281,-77,56,31}, {-238,-136,34,32}, {-32,-237,65,21}, {205,-182,40,44},
	{241,-94,32,46}, {249,-4,40,34}, {283,200,27,22}, {62,245,52,36},
	{-71,248,65,34}, {-164,186,37,29}, {-275,160,52,25}, {-340,60,17,30},
}
local heights = {48,54,39,43,35}

local function forest(parent, origin, ultra)
	for index, patch in groves do
		local random = Random.new(70+index)
		local positions = {}
		local x,z,rx,rz = table.unpack(patch)
		for _=1,48 do
			local angle = random:NextNumber(0,2*math.pi)
			local r = math.sqrt(random:NextNumber())
			local u,v = x+rx*r*math.cos(angle),z+rz*r*math.sin(angle)
			local point = Vector2.new(u,v)
			local free = point.Magnitude > 207
			for _, other in positions do
				if (other-point).Magnitude < 14 then
					free = false
					break
				end
			end
			if not free then continue end
			table.insert(positions,point)
			local kind = if index==7 and #positions%2==1 then 5 else random:NextInteger(1,4)
			local height = heights[kind]*random:NextNumber(.71,1.13)
			local base = origin*at(u,0,v)*turn(0,random:NextNumber(-.7,.7),0)
			tree(Parts.new(parent,base),kind,height,random:NextNumber(0,.13))
			if #positions >= (if ultra then 11 else 6) then break end
		end
	end
end

return function(parent, origin, ultra)
	mountains(parent,origin)
	forest(parent,origin,ultra)
end
