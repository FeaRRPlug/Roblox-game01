-- Only the current outpost owns a backdrop. Terrain anchors may arrive after world selection.
local Config = require(game:GetService("ReplicatedStorage").Shared.VisualConfig)
local Parts = require(script.Parent:WaitForChild("EarthScenery"):WaitForChild("Parts"))
local layout = require(script:WaitForChild("Layout"))
local landform = require(script:WaitForChild("Landforms"))
local Planets = {}
local anchors = {}
local scene
local anchorNames = {
	["North regolith"]=true, ["South regolith"]=true, ["Terrain foundation"]=true,
	["Dark frozen channel floor"]=true, ["Dark hydrocarbon channel"]=true,
}

function Planets.register(item)
	if not anchorNames[item.Name] or not item:IsA("BasePart") or not item.Anchored then return end
	local terrain = item.Parent
	local region = terrain and terrain.Parent
	if not region then return end
	local id = region.Name
	if region.Name == "Mars Outpost" and terrain.Name == "Mars terrain models" then
		id = "mars"
	elseif terrain.Name ~= "Terrain" or not region.Parent or region.Parent.Name ~= "Other Destinations" then
		return
	end
	if not Config.Mist[id] then return end
	anchors[item] = id
	return id
end

function Planets.remove(item)
	local id = anchors[item]
	anchors[item] = nil
	return id
end

local function footprint(id, anchor)
	local pos, size = anchor.Position, anchor.Size
	local halfX,halfZ = size.X/2,size.Z/2
	local center = pos + Vector3.yAxis*(size.Y/2)
	if id == "mars" then
		-- The north and south strips reach opposite edges of the square regolith field.
		local sign = if anchor.Name == "North regolith" then 1 else -1
		center += Vector3.zAxis*(sign*(halfX-halfZ))
		halfZ = halfX
	elseif id == "europa" then
		-- Channel centre to outer edge of the two 150-stud shelves.
		halfX = 150 + size.X/2
	elseif id == "titan" then
		-- The 48-stud channel overlaps each 140-stud dock island by one stud.
		halfX = 139 + size.X/2
	end
	return CFrame.new(center),halfX,halfZ
end

local function fog(sceneData, slab, span, depth, turn, layer)
	local mist = Config.Mist[sceneData.id]
	local scale = sceneData.scale
	local height = mist.height*scale*(1+.25*layer)
	local function endpoint(sign)
		local point = Instance.new("Attachment")
		local offset = Vector3.new(sign*span,height*.17,depth)
		point.Position = slab.CFrame:PointToObjectSpace(sceneData.frame * (turn * offset))
		point.Parent = slab
		return point
	end
	local beam = Instance.new("Beam")
	beam.Name = "Ground mist"
	beam.Attachment0 = endpoint(-1)
	beam.Attachment1 = endpoint(1)
	beam.FaceCamera = true
	beam.Width0 = height
	beam.Width1 = height
	beam.Segments = 12
	beam.Color = ColorSequence.new(Color3.fromRGB(table.unpack(mist.color)))
	beam.LightInfluence = .6
	beam.Texture = Config.Smoke
	beam.TextureMode = Enum.TextureMode.Wrap
	beam.TextureLength = height*4.8
	beam.TextureSpeed = 0
	local alpha = 1 - mist.opacity
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(.08,alpha),
		NumberSequenceKeypoint.new(.92,alpha), NumberSequenceKeypoint.new(1,1),
	})
	beam.Parent = slab
	table.insert(sceneData.mist,beam)
end

local function outskirts(data, halfX, halfZ)
	local anchor = data.anchor
	local scale = data.scale
	local draw = Parts.new(data.root,data.frame)
	local extend = 396*scale
	local material = if data.id == "titan" then Enum.Material.SmoothPlastic else anchor.Material
	-- Butt the four extensions against the authored terrain and against one another.
	for side=0,3 do
		local alongX = side%2 == 0
		local span = if alongX then halfX else halfZ
		local edge = if alongX then halfZ else halfX
		local turn = CFrame.Angles(0,side*math.pi/2,0)
		local p = turn * Vector3.new(0,-3,edge+extend/2)
		local width = if alongX then 2*(span+extend) else 2*span
		local slab = draw.box("Outer terrain",p.X,p.Y,p.Z,width,6,extend,anchor.Color,material,turn)
		if data.id == "titan" then slab.Reflectance = .1 end
		if Config.GroundFog then
			for layer=1,data.quality do
				local distance = (76+120*(layer-1))*scale
				fog(data,slab,span+distance,edge+distance,turn,layer-1)
			end
		end
	end
end

local function build(data)
	local frame,halfX,halfZ = footprint(data.id,data.anchor)
	data.frame = frame
	outskirts(data,halfX,halfZ)
	local sites = layout(halfX,halfZ,data.scale,data.quality)
	for index, site in sites do
		if index%4 == 0 then
			task.wait()
			if scene ~= data then return end
		end
		local base = frame*CFrame.new(site.x,0,site.z)*CFrame.Angles(0,site.yaw,0)
		landform(data.root,base,data.id,site,data.quality)
	end
	data.root.Parent = workspace
end

function Planets.update(id, quality, moving)
	if scene and (scene.id ~= id or scene.quality ~= quality or not anchors[scene.anchor]) then
		scene.root:Destroy()
		scene = nil
	end
	if not Config.PlanetScenery or not Config.Mist[id] then return end
	if not scene then
		for anchor, world in anchors do
			if world == id then
				scene = {
					id=id, quality=quality, anchor=anchor, root=Instance.new("Folder"), mist={},
					scale=if id=="mars" then 1.16 else 1,
				}
				scene.root.Name = "Outpost scenery - "..id
				task.spawn(build,scene)
				break
			end
		end
	end
	if scene then
		for index, beam in scene.mist do
			beam.TextureSpeed = if moving and quality>=2 then .006+.002*(index%3) else 0
		end
	end
end

return Planets
