-- Each silhouette fits inside a unit radius. The layout supplies the scale and heading.
local Parts = require(script.Parent.Parent:WaitForChild("EarthScenery"):WaitForChild("Parts"))
local vec, rgb = Vector3.new, Color3.fromRGB
local rock, slate, ice, snow = Enum.Material.Rock, Enum.Material.Slate, Enum.Material.Ice, Enum.Material.Snow
local neon = Enum.Material.Neon

-- Split along the altitude to the longest edge so both right triangles stay inside the face.
local function triangle(draw, a, b, c, color, material)
	local ab, ac, bc = (a-b).Magnitude, (a-c).Magnitude, (b-c).Magnitude
	if ab > bc and ab >= ac then
		a,c = c,a
	elseif ac > bc then
		a,b = b,a
	end
	local axis = (c-b).Unit
	local foot = b + axis*(a-b):Dot(axis)
	local height = (a-foot).Magnitude
	if height < .02 then return end
	local up = (a-foot).Unit
	local function half(point, back)
		local length = (point-foot).Magnitude
		if length < .02 then return end
		local mid = (point+a)/2
		local rotation = CFrame.fromMatrix(Vector3.zero,up:Cross(back),up,back)
		draw.box("Facet",mid.X,mid.Y,mid.Z,.08,height,length,color,material,rotation,"WedgePart")
	end
	half(b,axis)
	half(c,-axis)
end

local function sculpt(parent, frame, radius, sides)
	local draw = Parts.new(parent,frame)
	local function quad(a,b,c,d,color,material)
		triangle(draw,a,b,c,color,material)
		triangle(draw,a,c,d,color,material)
	end

	-- Connect polygon rings. Each ring specifies height, width radius, depth radius,
	-- horizontal offset, surface colour, then optional tilt and material.
	local function mound(x,z,material,rings,seam)
		local previous
		for _, ring in rings do
			local y,rx,rz,offset,color,tilt,finish = table.unpack(ring)
			local points = {}
			for i=1,sides do
				local angle = math.pi/2 + (i-1)*2*math.pi/sides
				local u,v = math.cos(angle),math.sin(angle)
				points[i] = vec(x+offset+rx*u, y+(tilt or 0)*u, z+rz*v)*radius
			end
			if previous then
				if seam and rx>0 then
					local a,b = previous[1],points[1]
					draw.beam(a.X,a.Y,a.Z,b.X,b.Y,b.Z,radius*.032,seam,neon)
				end
				for i=1,sides do
					local j = i%sides+1
					if rx == 0 then
						triangle(draw,previous[i],previous[j],points[i],color,finish or material)
					else
						quad(previous[i],previous[j],points[j],points[i],color,finish or material)
					end
				end
			end
			previous = points
		end
	end
	return mound, quad
end

local function mars(kind, r, mound, quad)
	local red, clay, sun = rgb(153,64,43),rgb(195,88,54),rgb(232,132,76)
	if kind == 1 then
		mound(0,0,rock,{{-.04,.98,.69,0},{.31,.42,.3,-.24,red,.09},{.46,0,0,-.18,clay}})
	elseif kind == 2 then
		mound(0,0,Enum.Material.Sandstone,{
			{-.04,.99,.78,0},{.38,.83,.62,-.04,red,.03},{.43,.57,.44,.08,sun,.03},
			{1.02,.46,.39,.14,clay,.06},{1.08,0,0,.12,sun},
		})
	else
		-- An open arch, with continuous inner and outer surfaces and no solid block across the span.
		local last
		for _, section in {{-.91,-.04,-.53,-.04},{-.72,.74,-.45,.49},{-.42,1.03,-.25,.78},
			{.14,1.19,.12,.87},{.62,1.43,.38,.68},{.78,.6,.47,.42},{.94,-.04,.55,-.04}} do
			local x,y,u,v = table.unpack(section)
			local band = {vec(x,y,.23)*r,vec(u,v,.26)*r,vec(u,v,-.26)*r,vec(x,y,-.23)*r}
			if last then
				for i=1,4 do
					local j = i%4+1
					local color = if i==4 then sun elseif i==2 then red else clay
					quad(last[i],last[j],band[j],band[i],color,Enum.Material.Sandstone)
				end
			end
			last = band
		end
	end
end

local function venus(kind, _, mound)
	local basalt, ash, lava = rgb(61,50,48),rgb(105,79,56),rgb(255,111,24)
	if kind == 1 then
		mound(0,0,slate,{{-.05,.96,.78,0},{.31,.55,.49,-.09,basalt,.05},{.38,0,0,-.18,ash}},lava)
	elseif kind == 2 then
		mound(0,0,rock,{
			{-.03,.98,.89,0},{.4,.74,.68,0,basalt},{.84,.4,.36,0,ash},
			{.85,.29,.26,0,basalt},{.73,.24,.21,0,basalt},{.72,0,0,0,lava,0,neon},
		},lava)
	else
		for _, column in {{-.63,.24,.92},{-.03,.34,1.72},{.59,.23,1.16}} do
			local x,w,h = table.unpack(column)
			mound(x,0,slate,{{-.04,w,w,0},{h,w*.71,w*.71,.06,basalt,.08},{h,0,0,.06,ash}})
		end
	end
end

local function ceres(kind, _, mound)
	local stone, grey, salt = rgb(76,75,97),rgb(120,119,145),rgb(221,220,239)
	if kind == 1 then
		mound(0,0,rock,{{-.04,.99,.87,0},{.23,.73,.68,0,grey,.045},{.03,.47,.39,0,stone},{.02,0,0,0,stone}})
	elseif kind == 2 then
		mound(0,0,rock,{
			{-.05,.95,.7,0},{.47,.73,.5,.06,stone,.27},{.56,.7,.47,.08,salt,.27},
			{.93,.44,.32,.23,stone,.18},{.98,0,0,.33,grey},
		})
	else
		mound(0,0,slate,{{-.04,.96,.78,0},{.79,.51,.4,.08,stone,-.18},{1.64,0,0,.19,grey}})
	end
end

local function europa(kind, r, mound, quad)
	local blue, cyan, white = rgb(78,159,208),rgb(82,229,255),rgb(220,242,255)
	if kind == 1 then
		mound(0,0,ice,{{-.04,.99,.71,0},{.19,.76,.53,0,blue,.05},{.42,0,0,-.32,white,0,snow}})
	elseif kind == 2 then
		-- Both shelves follow the same zigzag fault, separated by a luminous channel.
		for _, side in {-1,1} do
			local last
			for _, row in {{-.54,.03,.7},{-.09,-.09,.92},{.21,.06,.82},{.55,-.04,.68}} do
				local z,center,width = table.unpack(row)
				local lip = center+.055*side
				local top = if side>0 then .69 else .55
				local section = {
					vec(width*side,-.03,z)*r, vec(width*side*.94,top-.05,z)*r,
					vec(lip,top,z)*r, vec(lip,.17,z)*r, vec(lip,-.03,z)*r,
				}
				if last then
					quad(last[1],last[2],section[2],section[1],blue,ice)
					quad(last[2],last[3],section[3],section[2],white,snow)
					quad(last[3],last[4],section[4],section[3],blue,ice)
					if side>0 then
						local across = vec(.11*r,0,0)
						quad(last[4],last[4]-across,section[4]-across,section[4],cyan,neon)
					end
				end
				if math.abs(z)>.5 then quad(section[1],section[2],section[3],section[5],blue,ice) end
				last = section
			end
		end
	else
		for _, blade in {{-.65,.24,.96},{-.05,.32,1.56},{.54,.23,.85}} do
			local x,w,h = table.unpack(blade)
			mound(x,0,ice,{{-.03,w,.38,0},{h*.74,w*.67,.22,.21,blue,.12},{h,0,0,.37,white,0,snow}})
		end
	end
end

local function titan(kind, _, mound)
	local umber, copper, plum = rgb(80,48,53),rgb(161,86,54),rgb(64,43,55)
	if kind == 1 then
		mound(0,0,rock,{{-.04,.98,.68,0},{.08,.91,.65,0,copper},{.25,.58,.47,-.12,umber,-.06},{.26,0,0,-.1,plum}})
	elseif kind == 2 then
		mound(0,0,slate,{{-.04,.88,.69,0},{.29,.58,.46,-.1,umber},{.69,.75,.49,.11,plum,.24},{.74,0,0,.18,umber}})
	else
		mound(0,0,slate,{{-.03,.97,.65,0},{.1,.9,.61,0,copper},{.83,.56,.45,.2,plum,.33},{1.5,0,0,.77,umber}})
	end
end

local shapes = {mars=mars, venus=venus, ceres=ceres, europa=europa, titan=titan}
return function(parent, frame, id, site, quality)
	local sides = if quality == 3 then 6 elseif quality == 2 then 5 else 4
	local mound, quad = sculpt(parent,frame,site.radius,sides)
	shapes[id](site.kind,site.radius,mound,quad)
end
