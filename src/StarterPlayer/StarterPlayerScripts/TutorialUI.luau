local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Ui = require(script.Parent:WaitForChild("Ui"))
local UITheme = require(script.Parent:WaitForChild("UITheme"))
local I18n = require(script.Parent:WaitForChild("I18n"))
local UiSession = require(script.Parent:WaitForChild("UiSession"))
local TreeUI = require(script.Parent:WaitForChild("TreeUI"))
local RocketProgress = require(ReplicatedStorage.Shared:WaitForChild("RocketProgress"))
local request = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("YardRequest")
local player = Players.LocalPlayer

local steps = {
	{id="collect", path={"ScrapSpawns","Lead01"}, target="PulseShortcut"},
	{id="press", path={"Stations","PressStation","DepositPoint"}},
	{id="research", target="ResearchShortcut"},
	{id="contracts", path={"Yard Activities","Contracts","Contract Desk"}},
	{id="sort", path={"Yard Activities","Sorting Intake","Sorting Terminal"}},
	{id="collection", path={"Yard Activities","Collection","Collection Terminal"}, target="CollectionShortcut"},
	{id="drones", path={"Yard Activities","Capsules","Drone Terminal"}},
	{id="launch", path={"Stations","LaunchStation","LaunchPoint"}},
}

local Tutorial = {}
local visibilityChanged = Instance.new("BindableEvent")
Tutorial.VisibilityChanged = visibilityChanged.Event
local shown = false
function Tutorial.isVisible()
	return shown
end

local gui = Ui.screen("JunkyardTutorial",21)
local card = Instance.new("CanvasGroup")
card.Name = "TutorialCard"
card.Size = UDim2.fromOffset(370,164)
card.AnchorPoint = Vector2.new(.5,0)
card.BackgroundTransparency = 1
card.Parent = gui
local panel = UITheme.CreateWindow(card,"Panel",UDim2.fromScale(1,1))
local showCard = Ui.fade(card)
local cardScale = Instance.new("UIScale")
cardScale.Parent = card
local tracker = Ui.label(panel,14,9,180,22,"",{size=14,color=Ui.amber})
local direction = Ui.label(panel,236,9,118,22,"",{size=14,right=true,color=Ui.amber})
local title = Ui.label(panel,14,29,336,29,"",{heading=true,size=22})
local detail = Ui.label(panel,15,59,340,48,"",{size=15})
detail.TextWrapped = true
detail.TextYAlignment = Enum.TextYAlignment.Top
local skip = Ui.button(panel,13,111,139,44,"",{size=15})
local nextButton = Ui.button(panel,222,111,134,44,"",{size=16,skin="orange"})
local bar = Ui.bar(panel,159,130,56,5)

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

function Tutorial.cardBounds(view)
	local portrait = view.X < 760 and (view.X < 500 or view.Y >= 425)
	local compact = view.Y < 425
	local safeTop = if portrait then 248 elseif compact then 200 else 144
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local desiredGap = if touch and not compact then 105 elseif touch then 72 else 46
	local availableHeight = math.max(1, view.Y - safeTop - 8)
	local scale = math.min(1, math.max(1,view.X-20)/370, availableHeight/164)
	local bottomGap = math.clamp(view.Y-safeTop-164*scale,8,desiredGap)
	local width, height = 370*scale, 164*scale
	return Rect.new((view.X-width)/2,view.Y-bottomGap-height,(view.X+width)/2,view.Y-bottomGap), scale
end

local function layout(view)
	local bounds, scale = Tutorial.cardBounds(view)
	cardScale.Scale = scale
	card.Position = UDim2.new(.5,0,0,bounds.Min.Y)
end
Ui.followSafeArea(card,layout)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	local size = gui.AbsoluteSize
	if size.X > 20 and size.Y > 0 then layout(size) end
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

local function launchReady()
	return lastState and lastState.rocketPhase == "ready"
		and (lastState.programCompleted or 0) >= #RocketProgress.Milestones
end

local function findMarker(path)
	local part = workspace:FindFirstChild("ScrapWorld")
	for _, name in path do
		part = part and part:FindFirstChild(name)
	end
	if part and (part:IsA("BasePart") or part:IsA("Attachment")) then return part end
	return nil
end

local function refresh()
	local step = index and steps[index]
	local visible = step ~= nil and UiSession.started and UiSession.modal == nil and (not lastState or lastState.biome=="earth")
	local target = if visible then step.target else nil
	if step and step.id == "research" and UiSession.modal == "upgrades" then
		target = if completedResearch then "upgrades.buy" else "upgrades.node.force1"
	elseif visible and step.id == "launch" then
		target = if launchReady() then "RocketProgressShortcut" else "ProgramShortcut"
	end
	targetOutline.Parent = if target then UITheme.GetElement(target) else nil
	if shown ~= visible then
		shown = visible
		showCard(visible)
		visibilityChanged:Fire()
	end
	local part = if visible and step.path and (step.id ~= "launch" or launchReady()) then findMarker(step.path) else nil
	marker.Adornee = part
	marker.Enabled = part ~= nil
	if not step then return end
	tracker.Text = I18n.t("tutorial.step",index,#steps)
	title.Text = I18n.t("tutorial."..step.id)
	markerText.Text = title.Text
	local key = "tutorial."..step.id.."Info"
	if step.id == "launch" and not launchReady() then
		key = if lastState and lastState.rocketPhase == "launched" then "tutorial.routeInfo" else "tutorial.programInfo"
	end
	detail.Text = if step.id == "collect" then I18n.t(key,lastState and lastState.unitsPerBlock or 10) else I18n.t(key)
	skip.Text = I18n.t("tutorial.skip")
	nextButton.Text = I18n.t(if index==#steps then "tutorial.close" else "tutorial.next")
	bar.Size = UDim2.fromScale(index/#steps,1)
	if not part then direction.Text = "" end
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
	direction.Text = ""
	if index == 2 then blockBaseline = lastState and lastState.blocks or 0 end
	refresh()
end

function Tutorial.start()
	seenSession = true
	completedResearch = false
	direction.Text = ""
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
	if index==#steps then refresh() end
end

nextButton.Activated:Connect(goNext)
skip.Activated:Connect(finish)
I18n.Changed:Connect(refresh)
TreeUI.NodeSelected:Connect(function()
	if index == 3 and UiSession.modal == "upgrades" then
		completedResearch = true
		refresh()
	end
end)
UiSession.Changed:Connect(function()
	autoStart()
	if index==3 and completedResearch and UiSession.modal == nil then goNext() end
	refresh()
end)

local icons={"↑","↗","→","↘","↓","↙","←","↖"}
local timer = 0
RunService.RenderStepped:Connect(function(dt)
	local step = index and steps[index]
	if not shown or not step or not step.path then return end
	timer += dt
	if timer < .12 then return end
	timer = 0
	local part = if step.id ~= "launch" or launchReady() then findMarker(step.path) else nil
	marker.Adornee = part
	marker.Enabled = part ~= nil
	local camera = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not part or not camera or not root then direction.Text = ""; return end
	local position = if part:IsA("Attachment") then part.WorldPosition else part.Position
	local delta = position - root.Position
	local v = camera.CFrame:VectorToObjectSpace(delta)
	local bearing = math.atan2(v.X,-v.Z)
	local icon = icons[(math.floor(bearing/(math.pi/4)+.5)%8)+1]
	direction.Text = string.format("%s  %s",icon,I18n.t("tutorial.distance",math.round(delta.Magnitude)))
end)
refresh()
return Tutorial
