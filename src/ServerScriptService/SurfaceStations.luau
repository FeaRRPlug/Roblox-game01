local ServerStorage = game:GetService("ServerStorage")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CampaignData = require(Shared:WaitForChild("CampaignData"))
local ScrapModel = require(Shared:WaitForChild("ScrapModel"))

local templates = ServerStorage:WaitForChild("Surface Stations")
local SurfaceStations = {}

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
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt:SetAttribute("CollectionWorld", id)
	prompt.Parent = gallery["Collection Terminal"]
	gallery.Parent = region
end

function SurfaceStations.mars(region)
	local dispatch = region["Interior buildings"]["Dispatch and panorama"]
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
