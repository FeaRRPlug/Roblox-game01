local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Ui = require(script.Parent:WaitForChild("Ui"))
local UITheme = require(script.Parent:WaitForChild("UITheme"))
local I18n = require(script.Parent:WaitForChild("I18n"))
local UiSession = require(script.Parent:WaitForChild("UiSession"))
local CollectionUI = require(script.Parent:WaitForChild("CollectionUI"))
local Tutorial = require(script.Parent:WaitForChild("TutorialUI"))
local Config=require(ReplicatedStorage.Shared:WaitForChild("Config"))
local TreeData=require(ReplicatedStorage.Shared:WaitForChild("TreeData"))
local Yard = require(ReplicatedStorage.Shared:WaitForChild("YardActivities"))
local YardUI = require(script.Parent:WaitForChild("YardUI"))
local ActivityUI = require(script.Parent:WaitForChild("ActivityUI"))
local TreeUI = require(script.Parent:WaitForChild("TreeUI"))
local ProgramUI=require(script.Parent:WaitForChild("ProgramUI"))
local InviteUI=require(script.Parent:WaitForChild("InviteUI"))
local RocketProgress = require(ReplicatedStorage.Shared:WaitForChild("RocketProgress"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local RocketUI=require(script.Parent:WaitForChild("RocketUI"))
local FlightUI=require(script.Parent:WaitForChild("FlightUI"))

local CampaignUI=require(script.Parent:WaitForChild("CampaignUI"))
local Hud = {}
local gui = Ui.screen("MagnetHud", 10)
local panels = Ui.screen("MagnetPanels", 101)
local colors = UITheme.Colors
local root = Ui.frame(gui, 0, 0, 0, 0)
root.Name = "SafeArea"
root.Size = UDim2.fromScale(1, 1)
root.BackgroundTransparency = 1

local function label(parent, name, size, maxSize, color, heading)
	local text = UITheme.CloneVisual(UITheme.Template("6. Игровой HUD", "Баланс", "Баланс: 1240"))
	text.Name = name
	text.AnchorPoint = Vector2.zero
	text.Position = UDim2.fromScale(0, 0)
	text.Size = size
	text.BackgroundTransparency = 1
	text.Text = ""
	text.TextXAlignment = Enum.TextXAlignment.Center
	text.TextColor3 = color
	text.FontFace = if heading then UITheme.Heading else UITheme.Body
	text.TextScaled = true
	text.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize, limit.MaxTextSize = 9, maxSize
	limit.Parent = text
	return text
end

local function list(parent, direction, gap)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = direction
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

local function window(name, width, height, headerHeight, plate)
	local size = UDim2.fromOffset(width, height)
	local panel = if plate then UITheme.CreatePlate(root, name, size, UITheme.Template("6. Игровой HUD", plate))
		else UITheme.CreateWindow(root, name, size, headerHeight)
	UITheme.RegisterElement(name, panel)
	return panel
end

local stats = window("Resources", 224, 62, nil, "Баланс")
local resourceRow = stats.Inset
resourceRow.Name = "ResourceReadouts"
local resourceLayout = list(resourceRow, Enum.FillDirection.Horizontal, 6)
resourceLayout.HorizontalFlex = Enum.UIFlexAlignment.Fill
local function readout(name, order, color)
	local cell = Ui.frame(resourceRow, 0, 0, 0, 54)
	cell.Name = name
	cell.LayoutOrder = order
	cell.BackgroundTransparency = 1
	UITheme.CreateIcon(cell, if order == 1 then "coin" else "income", 18, UDim2.fromOffset(11, 11), color)
	local caption = label(cell, "Label", UDim2.new(1, -22, 0, 19), 13, colors.Muted)
	caption.Position = UDim2.fromOffset(22, 1)
	caption.TextWrapped = true
	local value = label(cell, "Value", UDim2.new(1, 0, 0, 30), 22, color, true)
	value.Position = UDim2.fromOffset(0, 18)
	return caption, value
end
local coinsLabel, coins = readout("Coins", 1, colors.Yellow)
local incomeLabel, income = readout("Income", 2, colors.Mint)

local topStack = Ui.frame(root, 0, 0, 0, 0)
topStack.Name = "RocketReadouts"
topStack.BackgroundTransparency = 1
topStack.AnchorPoint = Vector2.new(.5, 0)
topStack.Size = UDim2.fromOffset(280, 98)
list(topStack, Enum.FillDirection.Vertical, 6).HorizontalAlignment = Enum.HorizontalAlignment.Center
local objective = window("RocketProgress", 280, 62)
objective.Parent = topStack
local waypoint = window("RouteWaypoint", 168, 28)
waypoint.LayoutOrder = 1
waypoint.Parent = topStack
waypoint.Visible = false
CampaignUI.bindWaypointLabel(label(waypoint, "Distance", UDim2.fromScale(1, 1), 14, colors.Text, true))
local progressButton = UITheme.CreateMetalButton(objective, "RocketProgressShortcut", UDim2.new(1, -20, 0, 32), "")
progressButton.Position = UDim2.fromOffset(10, 8)
progressButton.TextScaled = true
local progressTextSize = Instance.new("UITextSizeConstraint")
progressTextSize.MinTextSize, progressTextSize.MaxTextSize = 10, 17
progressTextSize.Parent = progressButton
UITheme.RegisterElement(progressButton.Name, progressButton)
progressButton.Activated:Connect(RocketUI.toggle)
RocketUI.onLaunch(function(phase)
	if Hud.state.biome~="earth" then CampaignUI.toggle()
	elseif phase=="ready" or phase=="launched" then remotes.LaunchRequest:FireServer() end
end)
local function bar(parent, name, y, padding, height)
	local track, fill = UITheme.CreateProgressBar(parent, name, UDim2.new(1, -padding * 2, 0, height))
	track.Position = UDim2.fromOffset(padding, y)
	return fill
end
local objectiveBar = bar(objective, "BuildProgress", 44, 12, 10)

local function shortcut(parent, name, hudName, icon)
	local size = UDim2.fromOffset(144, 44)
	local button = if hudName then UITheme.CreateHazardButton(parent, name, size, "",
		UITheme.Template("6. Игровой HUD", "HUD: " .. hudName, "Кнопка: " .. hudName, "Поверхность"), false)
		else UITheme.CreateMetalButton(parent, name, size, "")
	button.TextScaled = true
	button.TextWrapped = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize, limit.MaxTextSize = 10, 16
	limit.Parent = button
	UITheme.ButtonIcon(button, icon)
	UITheme.RegisterElement(name, button)
	return button
end

local utility = shortcut(root, "SettingsShortcut", nil, "settings")
utility.AnchorPoint = Vector2.new(1, 0)
utility.Position = UDim2.new(1, -10, 0, 10)
utility.Activated:Connect(function() UiSession.toggle("settings") end)

local navigation = Ui.frame(root, 0, 0, 0, 0)
navigation.Name = "MenuShortcuts"
navigation.BackgroundTransparency = 1
local navLayout = Instance.new("UIGridLayout")
navLayout.CellPadding = UDim2.fromOffset(6, 6)
navLayout.SortOrder = Enum.SortOrder.LayoutOrder
navLayout.Parent = navigation
local upgrades = shortcut(navigation, "ResearchShortcut", "Исследования", "research")
upgrades.LayoutOrder = 0
upgrades.Activated:Connect(TreeUI.toggle)
local shopButton = shortcut(navigation, "ProgramShortcut", nil, "launch")
shopButton.LayoutOrder = 2
shopButton.Activated:Connect(function()
	if Hud.state and Hud.state.biome ~= "earth" then RocketUI.toggle() else ProgramUI.toggle() end
end)
local collectionButton = shortcut(navigation, "CollectionShortcut", "Коллекция", "collection")
collectionButton.LayoutOrder = 1
collectionButton.Activated:Connect(CollectionUI.toggle)
local inviteButton = shortcut(navigation, "InviteShortcut", nil, "invite")
inviteButton.LayoutOrder = 3
inviteButton.Activated:Connect(InviteUI.toggle)
local premium=shortcut(navigation,"PremiumShortcut","Магазин","shop")
premium.LayoutOrder=4
premium.AnchorPoint = Vector2.new(1, 1)
local bindPremium=require(script.Parent:WaitForChild("PassShopUI"))
bindPremium(premium)

local cargoBox = window("Cargo", 188, 64)
cargoBox.AnchorPoint = Vector2.new(0, 1)
local cargo = label(cargoBox, "Load", UDim2.new(1, -24, 0, 23), 17, colors.Text, true)
local cargoTrack, cargoBar = UITheme.CreateProgressBar(cargoBox, "Capacity", UDim2.new(1,-56,0,10))
cargoBar.BackgroundColor3 = colors.Yellow
local radius = label(cargoBox, "MagnetRadius", UDim2.new(1, -24, 0, 17), 13, colors.Muted)

local pulse = shortcut(root, "PulseShortcut", "Импульс", "impulse")
local cargoBadge = Ui.frame(cargoBox,7,9,32,44,colors.Yellow)
Ui.corner(cargoBadge,5)
UITheme.CreateIcon(cargoBadge,"cap",27,UDim2.fromScale(.5,.5),colors.DarkText)
local cargoButton=shortcut(cargoBox,"BackpackShortcut","Рюкзак","cap")
cargoButton:SetAttribute("Stacked",true)
cargoButton.Activated:Connect(function() UiSession.toggle("backpack") end)

local refreshCargoPanels
do
	local box=Ui.modal(panels,"backpack",420,248)
	local title=Ui.modalTitle(box,"cap",174)
	local total=Ui.label(box,249,8,119,32,"",{right=true,color=Ui.amber})
	local source=UITheme.Template("30. Рюкзак")
	local stock={}
	for i,item in {"Металл","Механизмы","Сплавы"} do
		local plate=Ui.plate(box,16+(i-1)*131,56,126,91,source["Ресурс: "..item])
		plate.InnerRim.UIStroke.Color=({Color3.fromRGB(205,105,110),Color3.fromRGB(98,157,236),Color3.fromRGB(171,120,222)})[i]
		local name=Ui.label(plate,5,8,116,29,"",{center=true})
		local value=Ui.label(plate,5,38,116,42,"",{heading=true,size=30,center=true})
		stock[i]={name=name,value=value}
	end
	local groove=Ui.plate(box,16,155,388,30,source["Заполнение рюкзака"])
	local fill=Ui.bar(groove,12,10,364,10)
	fill.BackgroundColor3=Ui.amber
	local close=Ui.button(box,16,193,388,42,"",{skin="orange",striped=false,id="backpack.dismiss"})
	close.Activated:Connect(function() UiSession.show(nil) end)

	local press=Ui.modal(panels,"press",438,248)
	local pressTitle=Ui.modalTitle(press,"press")
	local pressSource=UITheme.Template("25. Пресс")
	local input=Ui.plate(press,16,57,195,121,pressSource["Входящий груз"])
	local output=Ui.plate(press,227,57,195,121,pressSource["Выход пресса"])
	output.InnerRim.UIStroke.Color=colors.Mint
	local inputTitle=Ui.label(input,11,7,173,27,"",{heading=true})
	local loadValue=Ui.label(input,11,34,173,42,"",{heading=true,size=29})
	local loadFill=Ui.bar(input,11,94,173,10)
	loadFill.BackgroundColor3=Ui.amber
	local outputTitle=Ui.label(output,11,7,173,27,"",{heading=true})
	local blocks=Ui.label(output,11,39,173,33,"",{heading=true,size=18,color=colors.Mint})
	local coins=Ui.label(output,11,80,173,28,"",{heading=true,color=Ui.amber})
	local cancel=Ui.button(press,16,190,195,44,"",{id="press.cancel"})
	local process=Ui.button(press,227,190,195,44,"",{skin="orange",striped=false,id="press.process",
		source=pressSource["Кнопка: Переработать"]["Поверхность"]})
	local pressRemote=remotes:WaitForChild("PressRequest")
	pressRemote.OnClientEvent:Connect(function()
		if UiSession.started and UiSession.modal==nil then UiSession.show("press") end
	end)
	cancel.Activated:Connect(function() UiSession.show(nil) end)
	process.Activated:Connect(function()
		if UiSession.modal~="press" or not process.Interactable then return end
		UiSession.show(nil)
		pressRemote:FireServer()
	end)
	refreshCargoPanels=function(state,load,capacity)
		local fraction=math.clamp(load/math.max(capacity,1),0,1)
		if UiSession.modal=="backpack" then
			title.Text=I18n.t("backpack.title")
			total.Text=("%d / %d"):format(load,capacity)
			local values=state.refinery or {}
			for i,key in {"steel","machines","alloys"} do
				stock[i].name.Text=I18n.t(if i==1 then "backpack.metal" else "refinery."..key)
				stock[i].value.Text=tostring(values[key] or 0)
			end
			fill.Size=UDim2.fromScale(fraction,1)
			close.Text=I18n.t("ui.close")
		elseif UiSession.modal=="press" then
			local batch=math.floor(load/(state.unitsPerBlock or Config.Economy.UnitsPerBlock))
			pressTitle.Text=I18n.t("press.title")
			inputTitle.Text=I18n.t("press.input")
			outputTitle.Text=I18n.t("press.output")
			loadValue.Text=("%d / %d"):format(load,capacity)
			loadFill.Size=UDim2.fromScale(fraction,1)
			blocks.Text=I18n.t("press.blocks",batch)
			coins.Text=I18n.t("press.coins",batch*Config.Economy.DepositBonus)
			cancel.Text=I18n.t("ui.close")
			process.Text=I18n.t("press.process")
			process.Interactable=batch>0 and state.rebirthReady==true
			process.Selectable=process.Interactable
		end
	end
end
pulse.AnchorPoint = Vector2.new(1, 1)
local pulseTrack, pulseCharge = UITheme.CreateProgressBar(pulse, "Charge", UDim2.new(1, -24, 0, 4),
	UITheme.Template("6. Игровой HUD", "HUD: Импульс", "Заряд импульса 60%"))
pulseCharge.BackgroundColor3 = colors.Yellow
local hintStrip = window("Controls", 410, 34)
hintStrip.AnchorPoint = Vector2.new(.5, 1)
hintStrip.Position = UDim2.new(.5, 0, 1, -10)
local hint = label(hintStrip, "Hint", UDim2.new(1, -20, 1, -6), 14, colors.Muted)
hint.Position = UDim2.fromOffset(10, 3)

local tracker = window("ContractProgress", 224, 120, nil, "Контракты HUD")
tracker.AnchorPoint = Vector2.new(1, 0)
local trackerTitle = label(tracker, "Title", UDim2.new(1, -20, 0, 24), 15, colors.Text, true)
UITheme.CreateIcon(tracker, "orders", 19, UDim2.fromOffset(20, 16), colors.Yellow)
trackerTitle.Size = UDim2.new(1, -64, 0, 24)
trackerTitle.Position = UDim2.fromOffset(32, 4)
local rows = Ui.frame(tracker, 10, 30, 0, 0)
rows.Name = "Contracts"
rows.Size = UDim2.new(1, -20, 1, -30)
rows.BackgroundTransparency = 1
list(rows, Enum.FillDirection.Vertical, 2)
local trackerRows = {}
for order, job in Yard.Contracts do
	local row = Ui.frame(rows, 0, 0, 0, 27)
	row.Name = job.id
	row.Size = UDim2.new(1, 0, 0, 27)
	row.LayoutOrder = order
	row.BackgroundTransparency = 1
	local caption = label(row, "Label", UDim2.new(1, -50, 0, 18), 13, colors.Text)
	caption.TextXAlignment = Enum.TextXAlignment.Left
	local counter = label(row, "Count", UDim2.fromOffset(48, 18), 13, colors.Yellow)
	counter.Position = UDim2.new(1, -48, 0, 0)
	counter.TextXAlignment = Enum.TextXAlignment.Right
	trackerRows[job.id] = {row = row, caption = caption, counter = counter, fill = bar(row, "Progress", 20, 0, 6)}
end

local toastBox = window("Toast", 340, 42)
toastBox.AnchorPoint = Vector2.new(.5, 0)
local toast = label(toastBox, "Message", UDim2.new(1, -24, 1, -8), 15, colors.Yellow, true)
toast.Position = UDim2.fromOffset(12, 4)
toast.TextWrapped = true
toastBox.Visible = false

local serial = 0
local message
local messageArg
local activeRows = 0

local function fitHudOverlays()
	local view = root.AbsoluteSize
	local bounds = if Tutorial.isVisible() and view.X > 20 then Tutorial.cardBounds(view) else nil
	local function fits(panel)
		local size = Vector2.new(panel.Size.X.Offset,panel.Size.Y.Offset)
		local pos = panel.Position
		local topLeft = Vector2.new(pos.X.Scale*view.X+pos.X.Offset,pos.Y.Scale*view.Y+pos.Y.Offset)
			- size*panel.AnchorPoint
		local bottomRight = topLeft + size
		if bottomRight.Y > view.Y then return false end
		if not bounds then return true end
		return bottomRight.Y <= bounds.Min.Y or topLeft.Y >= bounds.Max.Y
			or bottomRight.X <= bounds.Min.X or topLeft.X >= bounds.Max.X
	end
	tracker.Visible = activeRows > 0 and fits(tracker)
	toastBox.Visible = message ~= nil and fits(toastBox)
end

local function layoutHud()
	local width, height = root.AbsoluteSize.X, root.AbsoluteSize.Y
	if width < 1 or height < 1 then return end
	local narrow = width < 760
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local short = height < 425 or (touch and not narrow and height < 500)
	local compactNav = narrow and short and width >= 460
	local portrait = narrow and not compactNav
	local dockOpen = UiSession.modal=="rocket"
	local dockWidth = if compactNav then math.min(240,width - 370) elseif portrait then math.floor(width * .48) else 300
	local compactHudWidth = if compactNav and dockOpen then width - dockWidth - 10 else width
	local settingsWidth = if narrow then 96 else 144
	utility.Size = UDim2.fromOffset(settingsWidth, 44)
	stats.AnchorPoint = Vector2.new(if narrow then 0 else 1, 0)
	stats.Position = if narrow then UDim2.fromOffset(10,10) else UDim2.new(1,-settingsWidth-18,0,10)
	stats.Size = UDim2.fromOffset(if narrow then math.min(224, width - settingsWidth - 28) else 224, 62)
	topStack.Position = UDim2.new(.5, 0, 0, if narrow then 72 else 10)
	local objectiveWidth = compactHudWidth - 20
	if compactNav and dockOpen then topStack.Position = UDim2.fromOffset(compactHudWidth / 2, 72) end
	if not narrow then
		local totalRight = settingsWidth + stats.Size.X.Offset + 26
		topStack.Position = UDim2.fromOffset(math.min(width / 2, width - totalRight - 144), 10)
	end
	local sidebar = not narrow and height >= (if touch then 640 else 540)
	for _, control in {pulse, upgrades, collectionButton, shopButton, inviteButton, premium} do
		control:SetAttribute("Stacked",sidebar)
	end
	premium.Parent = if sidebar then root else navigation
	premium.AnchorPoint = if sidebar then Vector2.one else Vector2.zero
	if sidebar then
		premium.Size = UDim2.fromOffset(112,64)
		premium.Position = UDim2.new(1,-10,1,if touch then -126 else -10)
	end
	objective.Size = UDim2.fromOffset(math.min(280, objectiveWidth), 62)
	local columns = if compactNav then 5 elseif portrait then 2 else 1
	local cellWidth = if compactNav then math.min(146,math.floor((compactHudWidth - 38) / 5))
		elseif portrait then math.min(146, math.floor((width - 32) / 3)) elseif sidebar then 112 else 146
	local cellHeight = if sidebar then 64 else 44
	navLayout.FillDirectionMaxCells = columns
	navLayout.CellSize = UDim2.fromOffset(cellWidth, cellHeight)
	navigation.Size = UDim2.fromOffset(columns * (cellWidth + 6) - 6, math.ceil((if sidebar then 4 else 5) / columns) * (cellHeight + 6) - 6)
	local startY = math.max(76, math.floor((height - 456) / 2))
	local navY = if narrow then 174 elseif sidebar then startY + 182 else 112
	navigation.Position = UDim2.fromOffset(10, navY)

	local trackerWidth = if portrait then math.min(224, width - cellWidth - 26) else 224
	tracker.AnchorPoint = Vector2.new(1,0)
	tracker.Size = UDim2.fromOffset(trackerWidth, tracker.Size.Y.Offset)
	tracker.Position = UDim2.new(1, -10, 0, if compactNav then 224 elseif portrait then 296 else 84)
	if compactNav then
		toastBox.AnchorPoint = Vector2.new(0, 0)
		toastBox.Position = UDim2.fromOffset(10, 294)
		toastBox.Size = UDim2.fromOffset(122, 42)
	elseif portrait then
		toastBox.AnchorPoint = Vector2.new(0, 0)
		toastBox.Position = UDim2.fromOffset(10, 426)
		toastBox.Size = UDim2.fromOffset(math.min(340, width - 20), 42)
	else
		local left, right = 164, width - trackerWidth - 18
		toastBox.AnchorPoint = Vector2.new(.5, 0)
		toastBox.Position = UDim2.fromOffset((left + right) / 2, 114)
		toastBox.Size = UDim2.fromOffset(math.min(340, right - left), 42)
	end

	local bottomGap = if touch then (if short then 82 else 126) else 10
	cargoBox.BackgroundTransparency = if sidebar then 1 else 0
	for _, part in {cargoBox.InnerRim, cargoBox.Inset, cargoBadge} do part.Visible = not sidebar end
	cargoBox.UIStroke.Enabled = not sidebar
	cargoButton.Surface.Visible = sidebar
	cargoButton.Bevel.Visible = sidebar
	cargoButton.Size = if sidebar then UDim2.fromOffset(112,64) else UDim2.fromScale(1,1)
	cargo.Position = if sidebar then UDim2.fromOffset(0,64) else UDim2.fromOffset(44,5)
	cargo.Size = if sidebar then UDim2.new(1,0,0,16) else UDim2.new(1,-50,0,23)
	radius.Position = if sidebar then UDim2.fromOffset(0,88) else UDim2.fromOffset(44,42)
	radius.Size = UDim2.new(1,if sidebar then 0 else -50,0,17)
	cargoTrack.Position = if sidebar then UDim2.fromOffset(16,81) else UDim2.fromOffset(45,29)
	cargoTrack.Size = if sidebar then UDim2.fromOffset(80,5) else UDim2.new(1,-56,0,10)
	pulseTrack.Position = if sidebar then UDim2.new(.5,-25,1,23) else UDim2.new(0,12,1,-6)
	pulseTrack.Size = if sidebar then UDim2.fromOffset(50,4) else UDim2.new(1,-24,0,4)
	if sidebar then
		cargoBox.AnchorPoint = Vector2.zero
		cargoBox.Position = UDim2.fromOffset(10,startY)
		cargoBox.Size = UDim2.fromOffset(112,105)
		pulse.AnchorPoint = Vector2.zero
		pulse.Position = UDim2.fromOffset(10,startY+110)
		pulse.Size = UDim2.fromOffset(112,68)
	elseif compactNav then
		cargoBox.AnchorPoint = Vector2.zero
		cargoBox.Position = UDim2.fromOffset(10, 224)
		cargoBox.Size = UDim2.fromOffset(122, 64)
		tracker.Position = UDim2.fromOffset(352, 224)
		tracker.Size = UDim2.fromOffset(212, tracker.Size.Y.Offset)
		pulse.AnchorPoint = Vector2.new(1, 0)
		pulse.Position = UDim2.new(1, -settingsWidth - 18, 0, 10)
		pulse.Size = UDim2.fromOffset(math.min(126, width - stats.Size.X.Offset - settingsWidth - 36), 46)
	elseif portrait then
		cargoBox.AnchorPoint = Vector2.new(1,0)
		cargoBox.Position = UDim2.new(1,-10,0,226)
		cargoBox.Size = UDim2.fromOffset(math.min(188,width-34-2*cellWidth),64)
		pulse.AnchorPoint = Vector2.new(1,0)
		pulse.Position = UDim2.new(1,-10,0,174)
		pulse.Size = UDim2.fromOffset(math.min(146,width-34-2*cellWidth),44)
	elseif short and touch then
		local middle = if dockOpen then 450 else (310 + width - trackerWidth) / 2
		cargoBox.AnchorPoint = Vector2.new(.5, 0)
		cargoBox.Position = UDim2.fromOffset(middle, 166)
		cargoBox.Size = UDim2.fromOffset(if dockOpen then 116 else math.min(188, width - trackerWidth - 330), 64)
		pulse.AnchorPoint = Vector2.new(.5, 0)
		pulse.Position = UDim2.fromOffset(middle, 114)
		pulse.Size = UDim2.fromOffset(if dockOpen then 116 else 126, 46)
		toastBox.Position = UDim2.fromOffset(middle, 238)
		if dockOpen then toastBox.Size = UDim2.fromOffset(116, 42) end
	else
		local pulseWidth = math.min(126, math.floor((width - 20) * .42))
		cargoBox.AnchorPoint = Vector2.new(0, 1)
		cargoBox.Position = UDim2.new(0, 10, 1, -bottomGap)
		cargoBox.Size = UDim2.fromOffset(math.min(188, width - pulseWidth - 28), 64)
		pulse.AnchorPoint = Vector2.new(1, 1)
		pulse.Position = UDim2.new(1, -10, 1, -bottomGap)
		pulse.Size = UDim2.fromOffset(pulseWidth, 46)
	end
	local dockTop = if compactNav then 72 elseif portrait then 296 else 212
	if dockOpen then
		if short and not narrow then
			dockTop = 80
			tracker.Position = UDim2.fromOffset(388, if touch then 114 else 162)
		elseif portrait then
			tracker.AnchorPoint = Vector2.zero
			tracker.Position = UDim2.fromOffset(10, 324)
			tracker.Size = UDim2.fromOffset(width - dockWidth - 26, tracker.Size.Y.Offset)
			toastBox.Position = UDim2.fromOffset(10, 454)
			toastBox.Size = UDim2.fromOffset(tracker.Size.X.Offset,42)
		end
	end
	local dockBottom = if narrow then 16 else bottomGap + 48
	RocketUI.dock(dockTop, dockWidth, height - dockTop - dockBottom)
	hintStrip.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		and (sidebar or width >= 820) and not short
	fitHudOverlays()
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutHud)
Tutorial.VisibilityChanged:Connect(fitHudOverlays)
layoutHud()

local settings = Ui.modal(panels,"settings",400,386)
UITheme.CreateIcon(settings,"settings",23,UDim2.fromOffset(28,24),colors.Yellow)
local settingsTitle = Ui.label(settings,46,6,155,36,"",{heading=true,size=22})
local balanceBadge = Ui.plate(settings,207,11,70,25)
UITheme.CreateIcon(balanceBadge,"coin",16,UDim2.fromOffset(11,12),colors.Yellow)
local balanceValue = Ui.label(balanceBadge,19,0,47,25,"",{heading=true,color=colors.Yellow,center=true,size=13})
local workshopBadge = Ui.plate(settings,283,11,70,25)
UITheme.CreateIcon(workshopBadge,"workshop",16,UDim2.fromOffset(11,12),colors.Mint)
local workshopValue = Ui.label(workshopBadge,19,0,47,25,"",{heading=true,color=colors.Mint,center=true,size=13})
local saveStatus = Ui.label(settings,17,0,196,42,"",{color=Ui.muted})
local saveButton = Ui.button(settings,218,0,165,42,"",{id="settings.save",skin="orange",striped=false})
saveStatus.Position = UDim2.new(0,17,1,-57)
saveButton.Position = UDim2.new(0,218,1,-57)
saveButton.Activated:Connect(function()
	local current=Hud.state
	if current and current.rebirthReady and current.saveStatus~="session" and current.saveStatus~="pending" then
		remotes.StateRequest:FireServer("save")
	end
	if not UiSession.started then UiSession.show(nil) end
end)

local body = Ui.frame(settings,21,54,358,266)
body.Size = UDim2.new(0,358,1,-120)
body.Name = "SettingsRows"
body.BackgroundTransparency = 1
local effectsSource = UITheme.Template("8. Настройки", "Строка: Эффекты")
local effectsRow = Ui.plate(body,0,0,358,43,effectsSource)
UITheme.CreateIcon(effectsRow,"effects",21,UDim2.fromOffset(22,21),Ui.ink)
local effectsLabel = Ui.label(effectsRow,42,0,225,43,"",{heading=true,size=16})
local effectsButton, setEffects = Ui.toggle(effectsRow,288,9,58,25,effectsSource)
UITheme.RegisterElement("settings.effects", effectsButton)
effectsButton.Activated:Connect(function() UiSession.set("effects",not UiSession.effects) end)

local sensitivityRow = Ui.plate(body,0,49,358,43)
UITheme.CreateIcon(sensitivityRow,"target",21,UDim2.fromOffset(22,21),Ui.ink)
local mouse = Ui.label(sensitivityRow,42,0,155,43,"",{heading=true,size=14})
local amount = Ui.label(sensitivityRow,195,0,40,43,"",{size=12,right=true})
local slider, setSlider = Ui.slider(sensitivityRow,245,8,102,27)
UITheme.RegisterElement("settings.sensitivity", slider)
local languageRow = Ui.plate(body,0,98,358,43)
UITheme.CreateIcon(languageRow,"language",21,UDim2.fromOffset(22,21),Ui.ink)
local language = Ui.label(languageRow,42,0,148,43,"",{heading=true,size=16})
Ui.languagePicker(body,206,100,144,"settings.language",I18n.save)

local tutorialButton = Ui.button(body,0,147,358,43,"",{size=16})
UITheme.RegisterElement("settings.tutorial", tutorialButton)
tutorialButton.Activated:Connect(function()
	UiSession.show(nil)
	Tutorial.start()
end)
local refreshRewards
local dailyReward,dailyShown
local receiveRewards
do
	local daily=Ui.modal(panels,"dailyReward",432,325)
	local dailyTitle=Ui.label(daily,17,8,355,32,"",{heading=true,size=23})
	local subtitle=Ui.label(daily,16,49,400,27,"",{color=Ui.amber})
	local source=UITheme.Template("39. Ежедневная награда")
	local days={}
	for i,amount in Config.Economy.DailyRewards do
		local last=i==7
		local skin=source[if last then "День 7 · награда" else "День "..i]
		local x,y,w=if last then 16 else 16+(i-1)%3*135, if last then 218 else 80+math.floor((i-1)/3)*69, if last then 400 else 130
		local plate=Ui.plate(daily,x,y,w,if last then 43 else 61,skin)
		local day=Ui.label(plate,8,4,112,22,"",{heading=true})
		local value=Ui.label(plate,if last then 264 else 8,if last then 4 else 26,114,29,"+"..amount,{heading=true,size=19,right=last})
		days[i]={plate=plate,day=day,value=value}
	end
	local later=Ui.button(daily,16,270,194,41,"",{id="dailyReward.later"})
	local acknowledge=Ui.button(daily,222,270,194,41,"",{skin="orange",striped=false,id="dailyReward.acknowledge",
		source=source["Кнопка: Забрать"]["Поверхность"]})
	for _,button in {later,acknowledge} do
		button.Activated:Connect(function() UiSession.show(nil) end)
	end

	local rewards=Ui.frame(body,0,196,358,70)
	rewards.BackgroundTransparency=1
	local rewardStatus=Ui.label(rewards,0,0,358,23,"",{color=Ui.muted})
	local promoButton=Ui.button(rewards,0,27,178,43,"",{id="settings.redeem"})
	local dailyButton=Ui.button(rewards,185,27,173,43,"",{id="settings.dailyReward"})
	dailyButton.Activated:Connect(function() UiSession.show("dailyReward") end)
	promoButton.Activated:Connect(function() UiSession.show("promoCode") end)
	local promoBox=Ui.modal(panels,"promoCode",408,248)
	local promoTitle=Ui.label(promoBox,16,8,338,32,"",{heading=true,size=24})
	local skin=UITheme.Template("38. Промокод")
	local field=Ui.plate(promoBox,16,56,376,47,skin["Поле ввода кода"])
	field.InnerRim.UIStroke.Color=Ui.amber
	local promo=Instance.new("TextBox")
	promo.Name="PromoCode"
	promo.Position=UDim2.fromOffset(10,4)
	promo.Size=UDim2.new(1,-20,1,-8)
	promo.BackgroundTransparency=1
	promo.TextColor3=Ui.ink
	promo.PlaceholderColor3=Ui.muted
	promo.FontFace=UITheme.Body
	promo.TextSize=17
	promo.Text=""
	promo.ClearTextOnFocus=false
	promo.Parent=field
	local promoStatus=Ui.label(Ui.plate(promoBox,16,112,376,32,skin["Статус ввода"]),10,0,356,32,"",{color=colors.Mint})
	local hint=Ui.label(promoBox,16,151,376,32,"",{color=Ui.muted})
	local back=Ui.button(promoBox,16,190,178,42,"",{id="promoCode.back"})
	local redeem=Ui.button(promoBox,204,190,188,42,"",{skin="orange",striped=false,id="promoCode.redeem",
		source=skin["Кнопка: Активировать"]["Поверхность"]})
	back.Activated:Connect(function() UiSession.show("settings") end)
	local lastPromo,promoArg
	local function submitPromo()
		if UiSession.modal=="promoCode" and redeem.Interactable and #promo.Text>0 and #promo.Text<=32 then
			remotes.YardRequest:FireServer("promo",promo.Text)
		end
	end
	redeem.Activated:Connect(submitPromo)
	promo.FocusLost:Connect(function(enterPressed)
		if enterPressed then submitPromo() end
	end)
	refreshRewards=function(state)
		rewards.Visible=UiSession.started
		rewards.Position=UDim2.fromOffset(0,if tutorialButton.Visible then 196 else 147)
		promoButton.Text=I18n.t("rewards.code")
		dailyButton.Text=I18n.t("rewards.title")
		dailyButton.Interactable=state~=nil and (state.dailyStreak or 0)>0
		dailyButton.Selectable=dailyButton.Interactable
		rewardStatus.Text=I18n.t("rewards.status",state and state.dailyStreak or 0,state and state.friendBonus or 0)
		if UiSession.modal=="promoCode" then
			promoTitle.Text=I18n.t("rewards.code")
			promo.PlaceholderText=I18n.t("rewards.code")
			hint.Text=I18n.t("rewards.codeHint")
			back.Text=I18n.t("ui.back")
			redeem.Text=I18n.t("rewards.redeem")
			redeem.Interactable=state~=nil and state.rebirthReady==true
			redeem.Selectable=redeem.Interactable
			promoStatus.Text=I18n.t(lastPromo or "rewards.codeReady",promoArg)
			promoStatus.TextColor3=if lastPromo=="rewards.invalid" or lastPromo=="rewards.used" then Ui.amber else colors.Mint
		elseif UiSession.modal=="dailyReward" and state then
			dailyTitle.Text=I18n.t("rewards.title")
			local streak=state.dailyStreak or 0
			subtitle.Text=I18n.t("rewards.day",streak).." / "..#days.."   ·   "..I18n.t("rewards.received")
			for i,cell in days do
				cell.day.Text=I18n.t("rewards.day",i)..(if i<streak then "  +" else "")
				local color=if i<streak then colors.Mint elseif i==streak then Ui.amber else colors.Muted
				cell.plate.InnerRim.UIStroke.Color=color
				cell.day.TextColor3=color
			end
			later.Text=I18n.t("rewards.later")
			acknowledge.Text=I18n.t("ui.close")
		end
	end
	receiveRewards=function(state)
		local key=state.message
		if state.dailyReward and not dailyShown then
			dailyShown=true
			dailyReward=true
		end
		if key=="rewards.invalid" or key=="rewards.used" or key=="rewards.redeemed" then
			lastPromo,promoArg=key,state.messageArg
			if key=="rewards.redeemed" then promo.Text="" end
		end
	end
end
local changing
local function slide(input)
	local size = slider.AbsoluteSize
	local alpha = math.clamp((input.Position.X-slider.AbsolutePosition.X-size.Y/2)/math.max(1,size.X-size.Y),0,1)
	UiSession.set("sensitivity",math.round((.25+alpha*1.50)*100)/100)
end
slider.InputBegan:Connect(function(input)
	if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
		changing = input
		slide(input)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if changing and (input==changing or (changing.UserInputType==Enum.UserInputType.MouseButton1
		and input.UserInputType==Enum.UserInputType.MouseMovement)) then
		slide(input)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input==changing then changing=nil end
end)

local function refreshModal()
	if UiSession.modal=="settings" then
		settingsTitle.Text = I18n.t("settings")
		local current=Hud.state
		local status=current and current.saveStatus or "loading"
		balanceBadge.Visible = current ~= nil
		workshopBadge.Visible = current ~= nil
		balanceValue.Text = tostring(math.floor(current and current.coins or 0))
		workshopValue.Text = tostring(math.floor(current and current.rebirthCoins or 0))
		saveButton.Text = I18n.t("save.action")
		saveButton.Interactable = not UiSession.started or (current ~= nil and current.rebirthReady
			and status ~= "session" and status ~= "pending")
		saveStatus.Text = I18n.t("save." .. status)
		saveStatus.TextColor3 = if status == "saved" then colors.Mint else colors.Muted
		tutorialButton.Visible=UiSession.started and current~=nil and current.biome=="earth" and current.rebirthReady==true
		settings.Size=UDim2.fromOffset(400,if tutorialButton.Visible then 386 elseif UiSession.started then 337 else 261)
		tutorialButton.Text = I18n.t("tutorial.replay")
		language.Text = I18n.t("language")
		effectsLabel.Text = I18n.t("settings.effects")
		setEffects(UiSession.effects,I18n.t(if UiSession.effects then "settings.on" else "settings.off"))
		mouse.Text = I18n.t("settings.mouse")
		amount.Text = string.format("%d%%",math.round(UiSession.sensitivity*100))
		setSlider((UiSession.sensitivity-.25)/1.50)
	end
	refreshRewards(Hud.state)
end

local pulseDuration = Config.Magnet.ImpulseCooldown
local function refreshPulse(cool)
	pulse.Text = if cool > 0 then I18n.t("impulse.time", cool)
		else I18n.t(if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then "hud.pulse" else "impulse")
	pulse.Interactable = cool <= 0
end

function Hud.setEconomy(balance, cooldown)
	local state = Hud.state
	if not state then return end
	if math.floor(state.coins or 0) ~= math.floor(balance) then coins.Text = tostring(math.floor(balance)) end
	if math.ceil(state.impulseCooldown or 0) ~= math.ceil(cooldown) then
		refreshPulse(math.ceil(cooldown))
	end
	pulseCharge.Size = UDim2.fromScale(math.clamp(1 - cooldown / pulseDuration, 0, 1), 1)
	state.coins = balance
	state.impulseCooldown = cooldown
end

local function refresh()
	local state = Hud.state or {}
	local load, capacity = state.load or 0, state.capacity or 10
	local built, total = state.rocketBlocks or 0,state.rocketTotal or RocketProgress.TotalBlocks
	local cool = math.ceil(state.impulseCooldown or 0)
	gui.Enabled = UiSession.started and (UiSession.modal==nil or UiSession.modal=="rocket")
	coinsLabel.Text = I18n.t("money")
	coins.Text = tostring(math.floor(state.coins or 0))
	incomeLabel.Text = I18n.t("income")
	income.Text = string.format("+%.1f",state.income or 0)
	local waiting=state.rocketPhase=="ready" or state.rocketPhase=="launched"
	local localJob=state.campaign and state.campaign.price and state.campaign
	if localJob then
		built,total=localJob.built,localJob.price
		waiting=built==total
		progressButton.Text=if waiting then I18n.t("route.ready") else ("%s · %d/%d"):format(I18n.t("flight."..state.biome),built,total)
	else
		progressButton.Text=string.format("%s · %d/%d",I18n.t("rocket",state.rocketTier or 1),built,total)
	end
	progressButton.TextColor3=if waiting then colors.Yellow else colors.Text
	objectiveBar.Size=UDim2.fromScale(math.clamp(built/total,0,1),1)
	utility.Text = I18n.t("settings")
	cargoButton.Text = I18n.t("backpack.title")
	upgrades.Text = I18n.t("research.title")
	shopButton.Text=I18n.t(if localJob then "route.short" else "program.shortcut")
	collectionButton.Text=I18n.t("yard.collection")
	inviteButton.Text=I18n.t("hud.invite")
	trackerTitle.Text=I18n.t("yard.contracts")
	activeRows=0
	for _,job in Yard.Contracts do
		local ui=trackerRows[job.id]
		local jobState=state.yardContracts and state.yardContracts[job.id]
		ui.row.Visible=jobState~=nil and not jobState.claimed
		if ui.row.Visible then
			ui.caption.Text=I18n.t("hud.contract."..job.id)
			ui.counter.Text=if jobState.count>=job.goal then I18n.t("hud.contractReady")
				else string.format("%d/%d",jobState.count,job.goal)
			ui.fill.Size=UDim2.fromScale(math.clamp(jobState.count/job.goal,0,1),1)
			activeRows+=1
		end
	end
	tracker.Size=UDim2.fromOffset(tracker.Size.X.Offset,36+activeRows*29)
	fitHudOverlays()
	cargo.Text = string.format("%s  %d/%d",I18n.t("cargo"),load,capacity)
	cargoBar.Size = UDim2.fromScale(math.clamp(load/capacity,0,1),1)
	refreshCargoPanels(state,load,capacity)
	radius.Text = I18n.t("radius").." "..(state.radius or 6)
	refreshPulse(cool)
	pulseCharge.Size = UDim2.fromScale(math.clamp(1 - (state.impulseCooldown or 0) / pulseDuration, 0, 1), 1)
	hint.Text = I18n.t("controls")
	if message then
		toast.Text = if type(messageArg)=="number" then I18n.t(message,messageArg) else I18n.t(message)
	end
	refreshModal()
end

function Hud.setState(state)
	Hud.state = state
	receiveRewards(state)
	local reduction = 0
	for id, bought in state.purchased or {} do
		local node = TreeData.ById[id]
		if bought and node then reduction += node.effect.impulse or 0 end
	end
	pulseDuration = Config.Magnet.ImpulseCooldown * math.max(.25, 1 - reduction)
	CampaignUI.receive(state)
	Tutorial.receive(state)
	CollectionUI.setState(state)
	YardUI.setState(state)
	ActivityUI.receive(state)
	ProgramUI.setState(state)
	RocketUI.setState(state)
	FlightUI.setState(state)
	if state.message then
		message,messageArg = state.message,state.messageArg
		serial+=1
		local token = serial
		task.delay(2.4,function()
			if token==serial then
				message = nil
				refresh()
			end
		end)
	end
	refresh()
	if dailyReward and UiSession.started and UiSession.modal==nil then
		dailyReward=false
		UiSession.show("dailyReward")
	end
	if state.programEvent and UiSession.effects then Ui.flash(progressButton) end
end

function Hud.canPulse()
	return not Hud.state or (Hud.state.impulseCooldown or 0)<=0
end

function Hud.onImpulse(activate)
	pulse.Activated:Connect(activate)
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	layoutHud()
	refreshPulse(math.ceil(Hud.state and Hud.state.impulseCooldown or 0))
end)
I18n.Changed:Connect(refresh)
UiSession.Changed:Connect(function()
	if dailyReward and UiSession.started and UiSession.modal==nil then
		dailyReward=false
		UiSession.show("dailyReward")
	end
	layoutHud()
	refresh()
end)
refresh()
return Hud
