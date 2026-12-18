local ServerStorage = game:GetService("ServerStorage")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CampaignData = require(Shared:WaitForChild("CampaignData"))
local ScrapModel = require(Shared:WaitForChild("ScrapModel"))

local templates = ServerStorage:WaitForChild("Surface Stations")
local SurfaceStations = {}

local function styleGallerySign(gui, legend)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 64
	gui.LightInfluence = .15
	legend.Position = UDim2.fromScale(.04,.08)
	legend.Size = UDim2.fromScale(.92,.84)
	legend.Text = "КОЛЛЕКЦИЯ / COLLECTION"
	legend.Font = Enum.Font.GothamBold
	legend.TextScaled = true
	legend.TextWrapped = false
	legend.BackgroundTransparency = 1
	legend.TextColor3 = Color3.fromRGB(240,245,251)
end

local function configureGallery(model)
	for _, item in model:GetDescendants() do
		if item:IsA("ProximityPrompt")
			and (item.Name == "Collection Terminal Prompt" or item.Name == "Mars Collection Prompt") then
			item.KeyboardKeyCode = Enum.KeyCode.E
			item.HoldDuration = 0
		elseif item:IsA("SurfaceGui") then
			local legend = item:FindFirstChildOfClass("TextLabel")
			if not legend then continue end
			local text = legend.Text
			local english = text:upper()
			if item.Parent.Name == "Gallery sign" or english:find("COLLECTION",1,true)
				or english:find("ARCHIVE",1,true) or english:find("SAMPLE GALLERY",1,true)
				or text:find("КОЛЛЕКЦ",1,true) or text:find("Коллекц",1,true)
				or text:find("АРХИВ",1,true) or text:find("Архив",1,true)
				or text:find("ГАЛЕРЕЯ ОБРАЗЦОВ",1,true) then
				styleGallerySign(item, legend)
			end
		end
	end
end

function SurfaceStations.earth(region, activities)
	local collection = activities:FindFirstChild("Collection")
	if collection then configureGallery(collection) end
	local yards = region:FindFirstChild("IndustrialYards")
	local archive = yards and yards:FindFirstChild("StorageYard")
	if archive then configureGallery(archive) end
end

-- Older place snapshots can contain the boxes baked in by the previous generator.
local function removeLegacyBox(region, name, pointName, key, id)
	local model = region:FindFirstChild(name)
	local floor = model and model:FindFirstChild("Floor")
	local point = floor and floor:FindFirstChild(pointName)
	local prompt = point and point:FindFirstChildOfClass("ProximityPrompt")
	if prompt and prompt:GetAttribute(key) == id then
		model:Destroy()
	end
end

local function removeLegacyDesk(building, floorName, id)
	local floor = building:FindFirstChild(floorName)
	local point = floor and floor:FindFirstChild("Contract Desk")
	local prompt = point and point:FindFirstChildOfClass("ProximityPrompt")
	if prompt and prompt:GetAttribute("ContractWorld") == id then
		point:Destroy()
	end
end

local function placeOffice(region, id)
	local model = templates[id]["Contract Office"]:Clone()
	local prompt = model["Contract Desk"]["Contract Desk Prompt"]
	prompt.HoldDuration = 0
	prompt:SetAttribute("ContractWorld", id)
	model.Parent = region
	return prompt
end

local function placeGallery(region, id)
	local gallery = templates[id]["Sample gallery"]:Clone()
	for i, scrapId in CampaignData.worlds[id].scrap do
		local plinth = gallery["Exhibit platform " .. i]
		local sample = ScrapModel.create(scrapId)
		local box, size = sample:GetBoundingBox()
		local base = box.Position - Vector3.yAxis * (size.Y / 2)
		sample:PivotTo(plinth.CFrame * CFrame.new(0, plinth.Size.Y / 2, 0) * CFrame.new(sample:GetPivot().Position - base))
		sample.Parent = gallery
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Collection Terminal Prompt"
	prompt.ActionText = "Open"
	prompt.ObjectText = "Collection"
	prompt.MaxActivationDistance = 10
	prompt:SetAttribute("CollectionWorld", id)
	prompt.Parent = gallery["Collection Terminal"]
	configureGallery(gallery)
	gallery.Parent = region
end

function SurfaceStations.mars(region)
	local buildings = region["Interior buildings"]
	local gallery = buildings:FindFirstChild("Sample gallery")
	if gallery then configureGallery(gallery) end
	local dispatch = buildings["Dispatch and panorama"]
	removeLegacyDesk(dispatch, "Office floor", "mars")
	return placeOffice(region, "mars")
end

function SurfaceStations.outpost(region, id)
	removeLegacyBox(region, "Sample gallery", "Collection Terminal", "CollectionWorld", id)
	removeLegacyBox(region, "Contract dispatch", "Contract Desk", "ContractWorld", id)
	if id == "titan" then
		local lighthouse = region["Stations and landmarks"]["Lighthouse control"]
		removeLegacyDesk(lighthouse, "Deck", id)
		for _, child in lighthouse:GetChildren() do
			local gui = child.Name == "Station board" and child:FindFirstChildOfClass("SurfaceGui")
			local label = gui and gui:FindFirstChildOfClass("TextLabel")
			if label and label.Text == "КОНТРАКТЫ / CONTRACTS" then
				child:Destroy()
			end
		end
	end
	placeGallery(region, id)
	return placeOffice(region, id)
end

return SurfaceStations
