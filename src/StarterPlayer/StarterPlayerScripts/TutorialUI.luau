local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Ui = require(script.Parent:WaitForChild("LegacyUi"))
local UITheme = require(script.Parent:WaitForChild("UITheme"))
local I18n = require(script.Parent:WaitForChild("I18n"))
local UiSession = require(script.Parent:WaitForChild("UiSession"))
local request = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("YardRequest")
local player = Players.LocalPlayer

local world = workspace:WaitForChild("ScrapWorld")
local stations = world:WaitForChild("Stations")
local area = world:WaitForChild("Yard Activities")

local steps = {
	{id="collect", marker=world:WaitForChild("ScrapSpawns"):WaitForChild("Lead01")},
	{id="press", marker=stations:WaitForChild("PressStation"):WaitForChild("DepositPoint")},
	{id="research", modal="upgrades", target="ResearchShortcut"},
	{id="contracts", marker=area:WaitForChild("Contracts"):WaitForChild("Contract Desk")},
	{id="sort", marker=area:WaitForChild("Sorting Intake"):WaitForChild("Sorting Terminal")},
	{id="collection", marker=area:WaitForChild("Collection"):WaitForChild("Collection Terminal")},
	{id="drones", marker=area:WaitForChild("Capsules"):WaitForChild("Drone Terminal")},
	{id="launch", marker=stations:WaitForChild("LaunchStation"):WaitForChild("LaunchPoint")},
}

local gui = Ui.screen("JunkyardTutorial",21)
local card = Ui.plate(gui,0,0,370,155)
card.AnchorPoint = Vector2.new(.5,1)
local cardScale = Instance.new("UIScale")
cardScale.Parent = card
local tracker = Ui.label(card,14,9,180,22,"",{size=14,color=Ui.amber})
local direction = Ui.label(card,236,9,118,22,"",{size=14,right=true,color=Ui.amber})
local title = Ui.label(card,14,29,336,29,"",{heading=true,size=22})
local detail = Ui.label(card,15,62,340,43,"",{size=15})
detail.TextWrapped = true
detail.TextYAlignment = Enum.TextYAlignment.Top
local skip = Ui.button(card,13,113,139,35,"",{size=15})
local nextButton = Ui.button(card,222,113,134,35,"",{size=16,background=Ui.amber})
local bar = Ui.bar(card,155,128,63,5)

local marker = Instance.new("BillboardGui")
marker.Name = "TutorialTarget"
marker.Enabled = false
marker.AlwaysOnTop = true
marker.Size = UDim2.fromOffset(194,48)
marker.StudsOffsetWorldSpace = Vector3.new(0,4.4,0)
marker.Parent = gui
local markerBox = Ui.plate(marker,0,0,194,44)
local markerText = Ui.label(markerBox,8,2,178,38,"",{center=true,heading=true,size=15})
markerText.TextWrapped = true
Ui.followViewport(function(view)
	local landscape = view.Y < 490 and view.X >= 555
	local touchPortrait = UserInputService.TouchEnabled and not landscape and view.X < 680
	cardScale.Scale = math.max(.60,math.min(if landscape then .82 else 1,(view.X-22)/370))
	local offset = if landscape then -47 elseif touchPortrait then -207 else -62
	card.Position = UDim2.new(.5,0,1,offset)
end)

local index
local seenSession = false
local lastState
local completedResearch = false
local blockBaseline
local pendingConfirmation = false
local retryAt = 0
local targetOutline = Instance.new("UIStroke")
targetOutline.Name = "TutorialTarget"
targetOutline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
targetOutline.Color = UITheme.Colors.Yellow
targetOutline.Thickness = 2.5

local function refresh()
	local step = index and steps[index]
	local visible = step ~= nil and UiSession.started and UiSession.modal == nil and (not lastState or lastState.biome=="earth")
	gui.Enabled = visible
	targetOutline.Parent = if visible and step.target then UITheme.GetElement(step.target) else nil
	marker.Adornee = step and step.marker
	marker.Enabled = visible and step.marker ~= nil
	if not step then return end
	tracker.Text = I18n.t("tutorial.step",index,#steps)
	title.Text = I18n.t("tutorial."..step.id)
	markerText.Text = title.Text
	local key = "tutorial."..step.id.."Info"
	detail.Text = if step.id == "collect" then I18n.t(key,lastState and lastState.unitsPerBlock or 10) else I18n.t(key)
	skip.Text = I18n.t("tutorial.skip")
	nextButton.Text = I18n.t(if index==#steps then "tutorial.close" else "tutorial.next")
	bar.Size = UDim2.fromScale(index/#steps,1)
	direction.Text = ""
end

local function finish()
	index = nil
	if not (lastState and lastState.tutorialSeen) then
		pendingConfirmation = true
		retryAt = 0
	end
	refresh()
end

local function goNext()
	if not index then return end
	if index == #steps then finish(); return end
	index += 1
	if index == 2 then blockBaseline = lastState and lastState.blocks or 0 end
	refresh()
end

local Tutorial = {}
function Tutorial.start()
	seenSession = true
	completedResearch = false
	index = 1
	refresh()
end

local function autoStart()
	if not seenSession and UiSession.started and lastState and lastState.rebirthReady then
		seenSession = true
		if not lastState.tutorialSeen then Tutorial.start() end
	end
end

function Tutorial.receive(state)
	lastState = state
	if state.biome~="earth" then refresh(); return end
	autoStart()
	if state.tutorialSeen then pendingConfirmation = false end
	if pendingConfirmation and state.rebirthReady and time() >= retryAt then
		retryAt = time()+3
		request:FireServer("tutorial","done")
	end
	if index==1 and state.load >= (state.unitsPerBlock or 10) then goNext() end
	if index==2 and blockBaseline and state.blocks > blockBaseline then goNext() end
end

nextButton.Activated:Connect(goNext)
skip.Activated:Connect(finish)
I18n.Changed:Connect(refresh)
UiSession.Changed:Connect(function()
	autoStart()
	if index==3 then
		if UiSession.modal == steps[3].modal then completedResearch = true end
		if completedResearch and UiSession.modal == nil then goNext() end
	end
	refresh()
end)

local icons={"↑","↗","→","↘","↓","↙","←","↖"}
local timer = 0
RunService.RenderStepped:Connect(function(dt)
	local step = index and steps[index]
	if not gui.Enabled or not step or not step.marker then return end
	timer += dt
	if timer < .12 then return end
	timer = 0
	local camera = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not camera or not root then return end
	local delta = step.marker.Position - root.Position
	local v = camera.CFrame:VectorToObjectSpace(delta)
	local bearing = math.atan2(v.X,-v.Z)
	local icon = icons[(math.floor(bearing/(math.pi/4)+.5)%8)+1]
	direction.Text = string.format("%s  %s",icon,I18n.t("tutorial.distance",math.round(delta.Magnitude)))
end)
refresh()
return Tutorial
