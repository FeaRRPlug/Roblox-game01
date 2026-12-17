local AssetService = game:GetService("AssetService")
local InsertService = game:GetService("InsertService")
local ServerStorage = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")

local FenceLayout=require(script.Parent:WaitForChild("FenceLayout"))
local AssetLoader = {}

local definitions = {
	Fence = { id = 109950272021933, originalName = "Metal Chainlink Fence", template = "FenceTemplate", fallback = "FenceFallback", width = 17.14 },
	Mountain = { id = 8761896930, originalName = "Mountain", template = "MountainTemplate", fallback = "MountainFallback", width = 166, height = 125 },
	Floodlight = { id = 9593307687, originalName = "Searchlight", template = "FloodlightTemplate", fallback = "FloodlightFallback", width = 4.65, height = 5.2 },
	Car = { id = 13639314270, originalName = "Scrap Car", template = "CarTemplate", fallback = "ShowcaseCars", width = 10.1, height = 4.85 },
	Sky = { id = 14627324250, originalName = "Turbulent Dark Sky", template = "SkyTemplate" },
}

local function asModel(source)
	if source:IsA("Model") then
		return source
	end
	local model = Instance.new("Model")
	if source:IsA("BasePart") then
		source.Parent = model
	else
		for _, child in source:GetChildren() do
			child.Parent = model
		end
		source:Destroy()
	end
	return model
end

local function sanitize(model)
	for _, item in model:GetDescendants() do
		if item:IsA("LuaSourceContainer") or item:IsA("Seat") or item:IsA("VehicleSeat")
			or item:IsA("ProximityPrompt") or item:IsA("ClickDetector") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
		end
	end
	return model
end

local function templateFor(name, spec, editor)
	local localAssets = ServerStorage:FindFirstChild("JunkyardAssets") or ServerStorage
	local known = localAssets:FindFirstChild(spec.template, true) or localAssets:FindFirstChild(name, true) or localAssets:FindFirstChild(spec.originalName,true)
	if known and known.Archivable then
		return known:Clone()
	end
	if editor then
		local ok, objects = pcall(game.GetObjects, game, "rbxassetid://" .. spec.id)
		if ok and #objects > 0 then
			local container = Instance.new("Model")
			for _, object in objects do
				object.Parent = container
			end
			return container
		end
	end
	local ok, model = pcall(function() return AssetService:LoadAssetAsync(spec.id) end)
	if ok and model then
		return model
	end
	ok, model = pcall(InsertService.LoadAsset, InsertService, spec.id)
	if ok and model then
		return model
	end
	return nil
end

local function place(template, cf, spec, alignLongSide, width)
	local model = template:Clone()
	local boxCf, size = model:GetBoundingBox()
	local longest = math.max(size.X, size.Z)
	if longest <= 0.01 or size.Y <= 0.01 then
		model:Destroy()
		return nil
	end
	local scale = (width or spec.width) / longest
	if spec.height then
		scale = math.min(scale, spec.height / size.Y)
	end
	model:ScaleTo(model:GetScale() * scale)
	boxCf, size = model:GetBoundingBox()
	local yaw = alignLongSide and size.Z > size.X and math.pi / 2 or 0
	local pivotToBox = model:GetPivot():ToObjectSpace(boxCf)
	local boxTarget = cf * CFrame.new(0, size.Y / 2, 0) * CFrame.Angles(0, yaw, 0)
	model:PivotTo(boxTarget * pivotToBox:Inverse())
	return model
end

local function putOnMap(world, assets, name, spec, source)
	if name == "Sky" then
		local sky = if source:IsA("Sky") then source else source:FindFirstChildWhichIsA("Sky", true)
		if sky then
			for _, oldSky in Lighting:GetChildren() do
				if oldSky:IsA("Sky") then
					oldSky:Destroy()
				end
			end
			sky.Parent = Lighting
		end
		if sky ~= source then
			source:Destroy()
		end
		return sky ~= nil
	end

	local template = sanitize(asModel(source))
	local parts = template:FindFirstChildWhichIsA("BasePart", true)
	if not parts then
		template:Destroy()
		return false
	end
	local placements={}
	local anchors=world.AssetAnchors
	local fenceLayout=if name=="Fence" then FenceLayout.measure(anchors,spec.width) else {}
	for _,anchor in anchors:GetChildren() do
		if anchor:IsA("BasePart") and anchor.Name==name then
			local layout=fenceLayout[anchor]
			table.insert(placements,{
				cf=if layout then layout.cf else anchor.CFrame,
				width=if layout then layout.width
					elseif name=="Fence" or name=="Gate" then spec.width*anchor.Size.X else nil,
			})
		end
	end

	local group = Instance.new("Folder")
	group.Name = name
	for _, placement in placements do
		local placed=place(template,placement.cf,spec,name=="Fence" or name=="Gate" or name=="Car",placement.width)
		if not placed then
			group:Destroy()
			template:Destroy()
			return false
		end
		placed.Name = name
		if name=="Fence" then
			local ground=placement.cf.Position.Y
			local scale=.60
			for _,part in placed:GetDescendants() do
				if part:IsA("BasePart") then
					local frame=part.CFrame
					local function length(axis)
						return math.sqrt(1-(1-scale^2)*axis.Y^2)
					end
					part.Size*=Vector3.new(length(frame.RightVector),length(frame.UpVector),length(frame.LookVector))
					local y=ground+(frame.Position.Y-ground)*scale
					part.CFrame+=Vector3.new(0,y-frame.Position.Y,0)
				end
			end
		end
		if name == "Car" then
			local bounds, size = placed:GetBoundingBox()
			local collider = Instance.new("Part")
			collider.Name = "Car body collision"
			collider.Anchored = true
			collider.CanCollide = true
			collider.CanTouch = false
			collider.CanQuery = true
			collider.CastShadow = false
			collider.Transparency = 1
			collider.Size = Vector3.new(size.X * .82, size.Y * .74, size.Z * .79)
			collider.CFrame = bounds * CFrame.new(0, -size.Y * .10, 0)
			collider.Parent = placed
		end
		placed.Parent = group
	end
	template:Destroy()
	if #placements == 0 then
		group:Destroy()
		return false
	end
	group.Parent = assets
	local fallback = spec.fallback and world:FindFirstChild(spec.fallback, true)
	if fallback then
		fallback:Destroy()
	end
	return true
end

function AssetLoader.Run(world)
	local rendered = Instance.new("Folder")
	rendered.Name = "ImportedAssets"
	rendered.Parent = world
	local pending = 0
	local canApply = true
	for name, spec in definitions do
		pending += 1
		task.spawn(function()
			local source = templateFor(name, spec, false)
			if source and canApply then
				local saved, inserted = pcall(putOnMap, world, rendered, name, spec, source)
				world:SetAttribute("Asset_" .. name, if saved and inserted then "imported" else "fallback")
			elseif source then
				source:Destroy()
			end
			pending -= 1
		end)
	end
	local deadline = os.clock() + 11
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
	canApply = false
	for name in definitions do
		if not world:GetAttribute("Asset_" .. name) then
			world:SetAttribute("Asset_" .. name, "fallback")
		end
	end
	world:SetAttribute("AssetsResolved", true)
end

-- From an authorized Studio session, this saves downloaded models into the place for future starts.
function AssetLoader.InstallTemplates()
	local templates = ServerStorage:FindFirstChild("JunkyardAssets")
	if not templates then
		templates = Instance.new("Folder")
		templates.Name = "JunkyardAssets"
		templates.Parent = ServerStorage
	end
	for name, spec in definitions do
		local source = templateFor(name, spec, true)
		if not source then
			warn(spec.template .. " " .. spec.id .. " unavailable")
			continue
		end
		local model = if name == "Sky" then source else sanitize(asModel(source))
		local previous = templates:FindFirstChild(spec.template)
		if previous then
			previous:Destroy()
		end
		model.Name = spec.template
		model.Parent = templates
		print(spec.template .. " " .. spec.id .. " stored")
	end
end

return AssetLoader
