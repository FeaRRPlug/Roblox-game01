local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Ui = require(script.Parent:WaitForChild("Ui"))
local UITheme = require(script.Parent:WaitForChild("UITheme"))
local I18n = require(script.Parent:WaitForChild("I18n"))
local UiSession = require(script.Parent:WaitForChild("UiSession"))
local RocketProgress = require(ReplicatedStorage.Shared:WaitForChild("RocketProgress"))
local TreeData = require(ReplicatedStorage.Shared:WaitForChild("TreeData"))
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
local fieldSteps = {
	mars={id="mars"},
	venus={id="venus",path={"Other Destinations","venus","Cargo Drop"},done="world.venus.opened"},
	ceres={id="ceres",path={"Other Destinations","ceres","Tow Coupling"},done="world.ceres.delivered"},
	europa={id="europa",path={"Other Destinations","europa","Frozen Gather 1"},done="world.europa.thawed"},
	titan={id="titan",path={"Other Destinations","titan","Flight Complex","Ignition control","Ignition"}},
}
local fieldSeen = {}

local Tutorial = {}
local visibilityChanged = Instance.new("BindableEvent")
Tutorial.VisibilityChanged = visibilityChanged.Event
local shown = false
function Tutorial.isVisible()
	return shown
end

local cardWidth, cardHeight = 370, 196
local gui = Ui.screen("JunkyardTutorial",21)
local card = Instance.new("CanvasGroup")
card.Name = "TutorialCard"
card.Size = UDim2.fromOffset(cardWidth,cardHeight)
card.AnchorPoint = Vector2.new(.5,0)
card.BackgroundTransparency = 1
card.Parent = gui
local panel = UITheme.CreateWindow(card,"Panel",UDim2.fromScale(1,1),50)
local showCard = Ui.fade(card)
local cardScale = Instance.new("UIScale")
cardScale.Parent = card
UITheme.CreateIcon(panel,"orders",16,UDim2.fromOffset(26,20),Ui.amber)
local tracker = Ui.label(panel,43,6,173,28,"",{size=19,heading=true})
local direction = Ui.label(panel,235,6,120,28,"",{size=14,right=true,color=Ui.amber})
local directionArrow = UITheme.CreateIcon(panel,"play",12,UDim2.fromOffset(228,20),Ui.amber)
directionArrow.Visible = false
local bar, track = Ui.bar(panel,15,37,340,9)
bar.BackgroundColor3 = UITheme.Colors.Orange
local stepCard = Ui.plate(panel,15,62,340,74,UITheme.Template("7. Обучение 2/5", "Подсказка шага"))
local title = Ui.label(stepCard,50,5,241,24,"",{heading=true,size=17})
local detail = Ui.label(stepCard,50,31,241,39,"",{size=13})
detail.TextWrapped = true
local keyHint = Ui.plate(stepCard,294,19,36,36,UITheme.Template("7. Обучение 2/5", "Подсказка шага", "Клавиша E"))
Ui.label(keyHint,0,0,36,36,"E",{heading=true,size=20,color=Ui.amber,center=true})
local skip = Ui.button(panel,15,145,111,42,"",{size=14,id="tutorial.skip"})
local nextButton = Ui.button(panel,135,145,220,42,"",{size=17,skin="orange",striped=true,id="tutorial.next"})

local marker = Instance.new("BillboardGui")
marker.Name = "TutorialTarget"
marker.Enabled = false
marker.AlwaysOnTop = true
marker.Size = UDim2.fromOffset(158,36)
marker.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
marker.StudsOffsetWorldSpace = Vector3.new(0,4.4,0)
marker.Parent = gui
local markerBox = Ui.plate(marker,1,1,156,34,UITheme.Template("7. Обучение 2/5", "Подсказка шага"))
local markerText = Ui.label(markerBox,7,0,142,34,"",{center=true,heading=true,size=15})
markerText.TextWrapped = false

local function updateMarker(part)
	marker.Adornee = part
	local prompt = part and part:FindFirstChildOfClass("ProximityPrompt")
	marker.Enabled = part ~= nil and not (prompt and UITheme.GetElement("station." .. prompt:GetFullName()))
end

function Tutorial.cardBounds(view)
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local compact = Ui.compactHud(view,touch)
	local portrait = view.X < 760 and not compact
	local safeTop = if portrait then 324 elseif compact then 236 else 144
	local desiredGap = if touch and not compact then 105 elseif touch then 72 else 46
	local availableHeight = math.max(1, view.Y - safeTop - 8)
	local leftInset = if compact and touch then 110 else 10
	local scale = math.min(1, math.max(1,view.X-leftInset-10)/cardWidth, availableHeight/cardHeight)
	local bottomGap = math.clamp(view.Y-safeTop-cardHeight*scale,8,desiredGap)
	local width, height = cardWidth*scale, cardHeight*scale
	local left = math.max(leftInset,(view.X-width)/2)
	return Rect.new(left,view.Y-bottomGap-height,left+width,view.Y-bottomGap), scale
end

local function layout(view)
	local bounds, scale = Tutorial.cardBounds(view)
	cardScale.Scale = scale
	card.Position = UDim2.fromOffset((bounds.Min.X+bounds.Max.X)/2,bounds.Min.Y)
end
Ui.followSafeArea(card,layout)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	local size = gui.AbsoluteSize
	if size.X > 20 and size.Y > 0 then layout(size) end
end)

local index
local seenSession = false
local lastState
local pressBaseline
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
	local part = workspace
	for _, name in path do
		part = part and part:FindFirstChild(name)
	end
	if part and (part:IsA("BasePart") or part:IsA("Attachment")) then return part end
	return nil
end

local function currentStep()
	local biome = lastState and lastState.biome
	if biome == "earth" then return index and steps[index] end
	if not fieldSeen[biome] then return fieldSteps[biome] end
	return nil
end

local function stepMarker(step)
	if step.id=="research" and not lastState.researchBought and (lastState.coins or 0)<TreeData.ById.radius1.cost then
		return findMarker({"ScrapWorld",table.unpack(steps[2].path)})
	end
	if not step.path then return nil end
	if step.id=="titan" and not (lastState.campaign and lastState.campaign.signalActive) then return nil end
	if lastState.biome == "earth" then return findMarker({"ScrapWorld",table.unpack(step.path)}) end
	if lastState.towing and step.id == "ceres" then return findMarker({"Other Destinations","ceres","Tow Terminal"}) end
	if lastState.holdingIce and step.id == "europa" then return findMarker({"Other Destinations","europa","Thaw Terminal"}) end
	return findMarker(step.path)
end

local stepIcons = {collect="magnet",press="collection",research="research",contracts="orders",
	sort="settings",collection="collection",drones="effects",launch="play"}
local stepIcon
local currentIcon
local function refresh()
	local step = currentStep()
	local earth = lastState and lastState.biome == "earth"
	local visible = step ~= nil and lastState.rebirthReady and UiSession.started and UiSession.modal == nil
	local target = if visible then step.target else nil
	if visible and step.id == "research" and not lastState.researchBought and (lastState.coins or 0)<TreeData.ById.radius1.cost then
		target = nil
	elseif visible and step.id == "launch" then
		target = if launchReady() then "RocketProgressShortcut" else "ProgramShortcut"
	end
	targetOutline.Parent = if target then UITheme.GetElement(target) else nil
	if shown ~= visible then
		shown = visible
		showCard(visible)
		visibilityChanged:Fire()
	end
	local part = if visible then stepMarker(step) else nil
	updateMarker(part)
	if not step then return end
	tracker.Text = if earth then I18n.t("tutorial.step",index,#steps) else I18n.t("flight."..step.id)
	title.Text = I18n.t("tutorial."..step.id)
	markerText.Text = title.Text
	if step.id=="collect" then
		title.Text ..= string.format("  %d / %d",lastState.load,lastState.unitsPerBlock)
	end
	local icon = stepIcons[step.id] or "target"
	if currentIcon ~= icon then
		if stepIcon then stepIcon:Destroy() end
		stepIcon = UITheme.CreateIcon(stepCard,icon,22,UDim2.fromOffset(25,36),Color3.fromRGB(180,212,239))
		currentIcon = icon
	end
	keyHint.Visible = step.id == "press" and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	local textWidth = if keyHint.Visible then 241 else 278
	title.Size = UDim2.fromOffset(textWidth,24)
	detail.Size = UDim2.fromOffset(textWidth,39)
	local key = "tutorial."..step.id.."Info"
	if step.id == "research" and not lastState.researchBought and (lastState.coins or 0)<TreeData.ById.radius1.cost then
		key = "tutorial.researchEarn"
	elseif step.id == "ceres" and lastState.towing then
		key = "tutorial.ceresTowInfo"
	elseif step.id == "europa" and lastState.holdingIce then
		key = "tutorial.europaThawInfo"
	elseif step.id == "launch" and not launchReady() then
		key = if lastState and lastState.rocketPhase == "launched" then "tutorial.routeInfo" else "tutorial.programInfo"
	end
	detail.Text = if step.id == "press" then I18n.t(key,lastState.unitsPerBlock or 10) else I18n.t(key)
	skip.Visible = earth
	skip.Text = I18n.t("tutorial.skip")
	nextButton.Interactable = step.id~="research" or lastState.researchBought==true
	nextButton.Selectable = nextButton.Interactable
	nextButton.Text = if not earth or index==#steps then I18n.t("tutorial.close") else I18n.t("tutorial.next") .. " >"
	nextButton.Position = UDim2.fromOffset(if earth then 135 else 15,145)
	nextButton.Size = UDim2.fromOffset(if earth then 220 else 340,42)
	track.Visible = earth
	bar.Size = UDim2.fromScale((index or 0)/#steps,1)
	if not part then
		direction.Text = ""
		directionArrow.Visible = false
	end
end

local function confirm()
	retryAt = time()+3
	request:FireServer("tutorial","done")
end

local function finish()
	index = nil
	if not (lastState and lastState.tutorialSeen) then
		pendingConfirmation = true
		confirm()
	end
	refresh()
end

local function goNext()
	if not index then return end
	if index==3 and not lastState.researchBought then return end
	if index == #steps then finish(); return end
	index += 1
	direction.Text = ""
	if index == 2 then pressBaseline = lastState.earthPresses or 0 end
	refresh()
end

function Tutorial.start(resume)
	if not lastState or lastState.biome~="earth" or not lastState.rebirthReady then return false end
	seenSession = true
	direction.Text = ""
	index = if resume and lastState.researchBought then 4
		elseif resume and lastState.earthPressDone then 3
		elseif lastState.load >= lastState.unitsPerBlock then 2 else 1
	pressBaseline = lastState.earthPresses or 0
	refresh()
end

local function autoStart()
	if not seenSession and UiSession.started and lastState and lastState.rebirthReady then
		seenSession = true
		if lastState.biome=="earth" and not lastState.tutorialSeen then Tutorial.start(true) end
	end
end

function Tutorial.receive(state)
	local changedBiome = not lastState or lastState.biome~=state.biome
	lastState = state
	if state.biome~="earth" then
		local step = fieldSteps[state.biome]
		if step and step.done and state.message == step.done then fieldSeen[state.biome] = true end
		if state.biome=="titan" and state.campaign and (state.campaign.signals or 0)>0 then fieldSeen.titan=true end
		refresh()
		return
	end
	autoStart()
	if state.tutorialSeen then pendingConfirmation = false end
	if pendingConfirmation and state.rebirthReady and time() >= retryAt then
		confirm()
	end
	if (index==1 and state.load >= (state.unitsPerBlock or 10))
		or (index==2 and pressBaseline and (state.earthPresses or 0)>pressBaseline)
		or (index==3 and state.researchBought)
		or (index==4 and state.message=="yard.accepted")
		or (index==5 and state.message=="refinery.success") then
		goNext()
	elseif changedBiome or index==1 or index==3 or index==#steps then
		refresh()
	end
end

nextButton.Activated:Connect(function()
	if lastState and lastState.biome~="earth" then
		fieldSeen[lastState.biome] = true
		refresh()
	else
		goNext()
	end
end)
skip.Activated:Connect(finish)
I18n.Changed:Connect(refresh)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
UiSession.Changed:Connect(function()
	autoStart()
	if lastState and lastState.biome=="earth" and (
		(index==6 and UiSession.modal=="collection")
		or (index==7 and UiSession.modal=="yardDrones")
	) then goNext() end
	refresh()
end)

local timer = 0
RunService.RenderStepped:Connect(function(dt)
	local step = currentStep()
	if not shown or not step then return end
	timer += dt
	if timer < .12 then return end
	timer = 0
	local part = stepMarker(step)
	updateMarker(part)
	local camera = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	directionArrow.Visible = part ~= nil and camera ~= nil and root ~= nil
	if not directionArrow.Visible then direction.Text = ""; return end
	local position = if part:IsA("Attachment") then part.WorldPosition else part.Position
	local delta = position - root.Position
	if step.id=="launch" and delta.Magnitude<=11 then finish(); return end
	local v = camera.CFrame:VectorToObjectSpace(delta)
	local bearing = math.atan2(v.X,-v.Z)
	directionArrow.Rotation = math.floor(bearing/(math.pi/4)+.5)*45 - 90
	direction.Text = I18n.t("tutorial.distance",math.round(delta.Magnitude))
end)
refresh()
return Tutorial
