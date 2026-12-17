local RunService = game:GetService("RunService")

local settings = require(script.Parent:WaitForChild("UiSession"))
local Cycle = require(script.Parent:WaitForChild("YardCraneCycle"))
local world = workspace:WaitForChild("ScrapWorld")
local crane = world:WaitForChild("ScrapYard"):WaitForChild("SortingCrane")
local rails = crane:WaitForChild("Moving Assembly")
local trolley = rails:WaitForChild("Trolley")
local magnet = rails:WaitForChild("Magnetic Head")
local load = rails:WaitForChild("Scrap Load")
local wireA = rails:WaitForChild("Left Cable")
local wireB = rails:WaitForChild("Right Cable")

local trolleyStart = trolley:GetPivot()
local magnetStart = magnet:GetPivot()
local loadStart = load:GetPivot()
local dropDistance = rails:WaitForChild("Travel End").Position.X - trolleyStart.Position.X
local cableOffsets = {-.64, .64}
local cables = {wireA, wireB}
local scraps = load:GetChildren()
local lightHums = {}
for _, node in world:WaitForChild("Yard Prototype Assets"):WaitForChild("07 - Yard Floodlights"):GetDescendants() do
	if node:IsA("Sound") and node.Name == "Light hum" then
		table.insert(lightHums, node)
	end
end

local emitter = rails:WaitForChild("Audio")
local sounds = {
	Hoist = trolley:WaitForChild("Carriage"):WaitForChild("Hoist"),
	Travel = trolley.Carriage:WaitForChild("Travel"),
	Pickup = magnet.PrimaryPart:WaitForChild("Pickup"),
	Drop = emitter:WaitForChild("Drop"),
}
local function cablePose(cable, top, bottom)
	local length = (top - bottom).Magnitude
	cable.Size = Vector3.new(.115, .115, length)
	cable.CFrame = CFrame.lookAt((top + bottom) / 2, top, Vector3.zAxis)
end

local function pose(now)
	local travel, hoist, sway, cargoTravel, cargoHeight, fade, tip, carried = Cycle.sample(now)
	local x = dropDistance * travel
	local trolleyPosition = trolleyStart.Position + Vector3.new(x, 0, 0)
	local magnetPosition = magnetStart.Position + Vector3.new(x + sway, hoist, 0)
	trolley:PivotTo(trolleyStart + Vector3.new(x, 0, 0))
	magnet:PivotTo(magnetStart + Vector3.new(x + sway, hoist, 0))
	for i, cable in cables do
		local z = cableOffsets[i]
		cablePose(cable, trolleyPosition + Vector3.new(0, -.38, z), magnetPosition + Vector3.new(0, .74, z))
	end

	local cargoOffset = Vector3.new(dropDistance * cargoTravel + (if carried then sway else 0), cargoHeight, 0)
	load:PivotTo((loadStart + cargoOffset) * CFrame.Angles(0, 0, tip))
	for _, piece in scraps do
		piece.LocalTransparencyModifier = fade
	end
end

local previous
local timeToUpdate = 0
local timeToCheckAmbient = 0
RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then return end
	local viewer = camera.CFrame.Position
	timeToCheckAmbient -= dt
	if timeToCheckAmbient <= 0 then
		timeToCheckAmbient = .22
		for _, hum in lightHums do
			local audible = settings.started and settings.sound
				and (viewer - hum.Parent.Position).Magnitude < hum.RollOffMaxDistance + 3
			if audible and not hum.IsPlaying then
				hum:Play()
			elseif not audible and hum.IsPlaying then
				hum:Stop()
			end
		end
	end

	timeToUpdate -= dt
	if timeToUpdate > 0 then return end
	timeToUpdate = 1 / 30
	local distance = (viewer - emitter.Position).Magnitude
	if not settings.started or distance > 310 then
		previous = nil
		return
	end

	local now = workspace:GetServerTimeNow()
	pose(now)
	if settings.sound and distance < 90 and previous and now - previous < .25 then
		for _, cue in Cycle.cues do
			local second, key = table.unpack(cue)
			if Cycle.crossed(previous, now, second) then
				local clip = sounds[key]
				if (viewer - clip.Parent.Position).Magnitude < clip.RollOffMaxDistance + 1 then
					clip:Play()
				end
			end
		end
	end
	previous = now
end)
