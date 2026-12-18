local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local ScrapModel = require(Shared:WaitForChild("ScrapModel"))

local SurfaceStations = {}

-- Each entrance faces the named road. Z is relative to the center of its slab.
local placements = {
	venus = {road = "Thermoport boulevard", contracts = {-1, 3}, collection = {1, 17}, accent = Color3.fromRGB(66, 174, 166)},
	ceres = {road = "Main concourse", contracts = {-1, -42}, collection = {-1, 46}, accent = Color3.fromRGB(151, 110, 199)},
	europa = {road = "West quay", contracts = {1, -38}, collection = {1, 20}, accent = Color3.fromRGB(100, 170, 212)},
	titan = {road = "West quay", collection = {1, 29}, accent = Color3.fromRGB(223, 173, 65)},
}

local function block(parent, name, size, cf, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.Parent = parent
	return part
end

local function terminal(parent, cf, id, contracts)
	local name = if contracts then "Contract Desk" else "Collection Terminal"
	local key = if contracts then "ContractWorld" else "CollectionWorld"
	for _, child in parent:GetChildren() do
		local prompt = child:FindFirstChild(name .. " Prompt")
		if child:IsA("Attachment") and child.Name == name and prompt and prompt:GetAttribute(key) == id then
			child:Destroy()
		end
	end
	local point = Instance.new("Attachment")
	point.Name = name
	point.CFrame = cf
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name .. " Prompt"
	prompt.ActionText = "Open"
	prompt.ObjectText = if contracts then "Contracts" else "Collection"
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt:SetAttribute(key, id)
	prompt.Parent = point
	point.Parent = parent
	return prompt
end

local function sign(parent, cf, text, accent)
	for _, child in parent:GetChildren() do
		local gui = child:FindFirstChildOfClass("SurfaceGui")
		local label = gui and gui:FindFirstChildOfClass("TextLabel")
		if child.Name == "Station board" and label and label.Text == text then child:Destroy() end
	end
	local board = block(parent, "Station board", Vector3.new(9, 1.8, .18), cf, Color3.fromRGB(24, 31, 39), Enum.Material.Metal)
	board.CanCollide = false
	board.CanQuery = false
	board.CanTouch = false
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = accent
	label.Text = text
	label.Parent = surface
end

local function roadside(region, id, road, plot, accent, contracts)
	local side, along = plot[1], plot[2]
	local edge = road.CFrame * Vector3.new(side * road.Size.X / 2, road.Size.Y / 2, along)
	local outward = road.CFrame.RightVector * side
	local front = edge + outward * 4
	local cf = CFrame.lookAt(front, edge)
	local model = Instance.new("Model")
	model.Name = if contracts then "Contract dispatch" else "Sample gallery"
	local key = if contracts then "ContractWorld" else "CollectionWorld"
	for _, child in region:GetChildren() do
		if child.Name ~= model.Name then continue end
		local point = child:FindFirstChild("Floor")
		local marker = point and point:FindFirstChild(if contracts then "Contract Desk" else "Collection Terminal")
		local prompt = marker and marker:FindFirstChildOfClass("ProximityPrompt")
		if prompt and prompt:GetAttribute(key) == id then child:Destroy() end
	end
	local shell = Color3.fromRGB(57, 66, 76)
	local metal = Enum.Material.Metal
	local floor = block(model, "Floor", Vector3.new(14, .4, 12), cf * CFrame.new(0, -.2, 6), shell, metal)
	block(model, "Entrance approach", Vector3.new(6, .4, 4), cf * CFrame.new(0, -.2, -2), road.Color, road.Material)
	block(model, "Back wall", Vector3.new(14, 7.5, .4), cf * CFrame.new(0, 3.75, 11.8), shell, metal)
	for _, direction in {-1, 1} do
		block(model, "Side wall", Vector3.new(.4, 7.5, 12), cf * CFrame.new(direction * 6.8, 3.75, 6), shell, metal)
		block(model, "Entrance frame", Vector3.new(4, 7.5, .4), cf * CFrame.new(direction * 5, 3.75, .2), accent, metal)
	end
	block(model, "Roof", Vector3.new(14, .3, 12), cf * CFrame.new(0, 7.65, 6), shell, metal)
	block(model, "Counter", Vector3.new(8, 2.4, 1.6), cf * CFrame.new(0, 1.2, 9.5), shell, metal)
	sign(model, cf * CFrame.new(0, 6.5, -.11), if contracts then "КОНТРАКТЫ / CONTRACTS" else "ОБРАЗЦЫ / SAMPLES", accent)
	if contracts then
		sign(model, cf * CFrame.new(0, 4.7, 11.5), "СБОР  •  ПРЕСС  •  НАХОДКИ\nCOLLECT  •  PRESS  •  FIND", accent)
	else
		for i, scrapId in {"common", "rare"} do
			local display = cf * CFrame.new(i * 3 - 4.5, 2.45, 9.5)
			local sample = ScrapModel.create(scrapId)
			local bounds, size = sample:GetBoundingBox()
			local base = bounds.Position - Vector3.yAxis * (size.Y / 2)
			sample:PivotTo(display * CFrame.new(sample:GetPivot().Position - base))
			sample.Parent = model
		end
	end
	local prompt = terminal(floor, CFrame.new(0, 2.8, 1.5), id, contracts)
	model.Parent = region
	return prompt
end

function SurfaceStations.mars(region)
	local dispatch = region:WaitForChild("Interior buildings"):WaitForChild("Dispatch and panorama")
	local floor = dispatch:WaitForChild("Office floor")
	return terminal(floor, CFrame.new(0, 2.8, 1.5), "mars", true)
end

function SurfaceStations.outpost(region, id)
	local placement = placements[id]
	local road = region:WaitForChild("Roads and walkways"):WaitForChild(placement.road):WaitForChild("Transit slab")
	roadside(region, id, road, placement.collection, placement.accent, false)
	if placement.contracts then
		return roadside(region, id, road, placement.contracts, placement.accent, true)
	end

	local dispatch = region:WaitForChild("Stations and landmarks"):WaitForChild("Lighthouse control")
	local floor = dispatch:WaitForChild("Deck")
	local board = floor.CFrame * CFrame.new(0, 4.5, .45 - floor.Size.Z / 2) * CFrame.Angles(0, math.pi, 0)
	sign(dispatch, board, "КОНТРАКТЫ / CONTRACTS", placement.accent)
	return terminal(floor, CFrame.new(0, 2.8, 0), id, true)
end

return SurfaceStations
