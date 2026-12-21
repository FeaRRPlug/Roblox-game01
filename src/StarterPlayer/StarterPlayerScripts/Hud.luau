local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Ui = require(script.Parent:WaitForChild("Ui"))
local UITheme = require(script.Parent:WaitForChild("UITheme"))
local I18n = require(script.Parent:WaitForChild("I18n"))
local UiSession = require(script.Parent:WaitForChild("UiSession"))
local CollectionUI = require(script.Parent:WaitForChild("CollectionUI"))
local Tutorial = require(script.Parent:WaitForChild("TutorialUI"))
local ScrapData=require(ReplicatedStorage.Shared:WaitForChild("ScrapData"))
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
	local caption = label(cell, "Label", UDim2.new(1, 0, 0, 19), 13, colors.Muted)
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

local function shortcut(parent, name, hudName)
	local size = UDim2.fromOffset(144, 44)
	local button = if hudName then UITheme.CreateHazardButton(parent, name, size, "",
		UITheme.Template("6. Игровой HUD", "HUD: " .. hudName, "Кнопка: " .. hudName, "Поверхность"), false)
		else UITheme.CreateMetalButton(parent, name, size, "")
	if not hudName then
		local padding = Instance.new("UIPadding")
		padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 7), UDim.new(0, 7)
		padding.Parent = button
	end
	button.TextScaled = true
	button.TextWrapped = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize, limit.MaxTextSize = 10, 16
	limit.Parent = button
	UITheme.RegisterElement(name, button)
	return button
end

local utility = shortcut(root, "SettingsShortcut")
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
local upgrades = shortcut(navigation, "ResearchShortcut", "Исследования")
upgrades.LayoutOrder = 0
upgrades.Activated:Connect(TreeUI.toggle)
local shopButton = shortcut(navigation, "ProgramShortcut")
shopButton.LayoutOrder = 2
shopButton.Activated:Connect(function()
	if Hud.state and Hud.state.biome ~= "earth" then RocketUI.toggle() else ProgramUI.toggle() end
end)
local collectionButton = shortcut(navigation, "CollectionShortcut", "Коллекция")
collectionButton.LayoutOrder = 1
collectionButton.Activated:Connect(CollectionUI.toggle)
local inviteButton = shortcut(navigation, "InviteShortcut")
inviteButton.LayoutOrder = 3
inviteButton.Activated:Connect(InviteUI.toggle)
local premium=shortcut(navigation,"PremiumShortcut","Магазин")
premium.LayoutOrder=4
premium.AnchorPoint = Vector2.new(1, 1)
local bindPremium=require(script.Parent:WaitForChild("PassShopUI"))
bindPremium(premium)

local cargoBox = window("Cargo", 188, 64)
cargoBox.AnchorPoint = Vector2.new(0, 1)
local cargo = label(cargoBox, "Load", UDim2.new(1, -24, 0, 23), 17, colors.Text, true)
cargo.Position = UDim2.fromOffset(12, 5)
local cargoTrack, cargoBar = UITheme.CreateProgressBar(cargoBox, "Capacity", UDim2.new(1,-56,0,10))
cargoTrack.Position = UDim2.fromOffset(45,29)
cargoBar.BackgroundColor3 = colors.Yellow
local radius = label(cargoBox, "MagnetRadius", UDim2.new(1, -24, 0, 17), 13, colors.Muted)
radius.Position = UDim2.fromOffset(12, 42)

local pulse = shortcut(root, "PulseShortcut", "Импульс")
local cargoBadge = Ui.frame(cargoBox,7,9,32,44,colors.Yellow)
Ui.corner(cargoBadge,5)
Ui.label(cargoBadge,0,0,32,44,"▤",{heading=true,size=22,color=colors.DarkText,center=true})
cargo.Position = UDim2.fromOffset(44, 5)
cargo.Size = UDim2.new(1, -50, 0, 23)
radius.Position = UDim2.fromOffset(44,42)
radius.Size = UDim2.new(1,-50,0,17)
pulse.AnchorPoint = Vector2.new(1, 1)
local pulseTrack, pulseCharge = UITheme.CreateProgressBar(pulse, "Charge", UDim2.new(1, -24, 0, 4),
	UITheme.Template("6. Игровой HUD", "HUD: Импульс", "Заряд импульса 60%"))
pulseTrack.Position = UDim2.new(0, 12, 1, -6)
pulseCharge.BackgroundColor3 = colors.Yellow
local hintStrip = window("Controls", 410, 34)
hintStrip.AnchorPoint = Vector2.new(.5, 1)
hintStrip.Position = UDim2.new(.5, 0, 1, -10)
local hint = label(hintStrip, "Hint", UDim2.new(1, -20, 1, -6), 14, colors.Muted)
hint.Position = UDim2.fromOffset(10, 3)

local tracker = window("ContractProgress", 224, 120, nil, "Контракты HUD")
tracker.AnchorPoint = Vector2.new(1, 0)
local trackerTitle = label(tracker, "Title", UDim2.new(1, -20, 0, 24), 15, colors.Text, true)
trackerTitle.Position = UDim2.fromOffset(10, 4)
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
		if not bounds then return true end
		local size = Vector2.new(panel.Size.X.Offset,panel.Size.Y.Offset)
		local pos = panel.Position
		local topLeft = Vector2.new(pos.X.Scale*view.X+pos.X.Offset,pos.Y.Scale*view.Y+pos.Y.Offset)
			- size*panel.AnchorPoint
		local bottomRight = topLeft + size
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
	local short = height < 425
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local compactNav = narrow and short and width >= 500
	local portrait = narrow and not compactNav
	local dockOpen = UiSession.modal=="rocket"
	local dockWidth = if compactNav then math.min(240,width - 370) elseif portrait then math.floor(width * .48) else 300
	local compactHudWidth = if compactNav and dockOpen then width - dockWidth - 10 else width
	local settingsWidth = if narrow then 96 else 124
	utility.Size = UDim2.fromOffset(settingsWidth, 44)
	stats.AnchorPoint = Vector2.new(if narrow then 0 else 1, 0)
	stats.Position = if narrow then UDim2.fromOffset(10,10) else UDim2.new(1,-settingsWidth-18,0,10)
	stats.Size = UDim2.fromOffset(if narrow then math.min(224, width - settingsWidth - 28) else 224, 62)
	topStack.Position = UDim2.new(.5, 0, 0, if narrow then 72 else 10)
	local objectiveWidth = if compactNav and dockOpen then width - 2 * (dockWidth + 18) else width - 20
	if not narrow then
		local totalRight = settingsWidth + stats.Size.X.Offset + 26
		topStack.Position = UDim2.fromOffset(math.min(width / 2, width - totalRight - 144), 10)
	end
	local sidebar = not narrow and height >= 500
	premium.Parent = if sidebar then root else navigation
	premium.AnchorPoint = if sidebar then Vector2.one else Vector2.zero
	if sidebar then
		premium.Size = UDim2.fromOffset(120,44)
		premium.Position = UDim2.new(1,-10,1,if touch then -126 else -10)
	end
	objective.Size = UDim2.fromOffset(math.min(280, objectiveWidth), 62)
	local columns = if compactNav then 5 elseif portrait then 2 else 1
	local cellWidth = if compactNav then math.min(146,math.floor((compactHudWidth - 38) / 5))
		elseif portrait then math.min(146, math.floor((width - 32) / 3)) else 146
	navLayout.FillDirectionMaxCells = columns
	navLayout.CellSize = UDim2.fromOffset(cellWidth, 44)
	navigation.Size = UDim2.fromOffset(columns * (cellWidth + 6) - 6, math.ceil((if sidebar then 4 else 5) / columns) * 50 - 6)
	local navY = if narrow then 174 elseif sidebar then 222 else 112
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
	if sidebar then
		cargoBox.AnchorPoint = Vector2.zero
		cargoBox.Position = UDim2.fromOffset(10,100)
		cargoBox.Size = UDim2.fromOffset(146,64)
		pulse.AnchorPoint = Vector2.zero
		pulse.Position = UDim2.fromOffset(10,170)
		pulse.Size = UDim2.fromOffset(146,46)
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
			dockTop = 64
			tracker.Position = UDim2.fromOffset(388, if touch then 114 else 162)
		elseif portrait then
			tracker.AnchorPoint = Vector2.zero
			tracker.Position = UDim2.fromOffset(10, 274)
			tracker.Size = UDim2.fromOffset(math.floor(width * .48), tracker.Size.Y.Offset)
			toastBox.Position = UDim2.fromOffset(10, 406)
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

local settings = Ui.modal(panels,"settings",400,372)
Ui.label(settings,16,6,24,36,"⚙",{heading=true,size=21,color=colors.Yellow,center=true})
local settingsTitle = Ui.label(settings,46,6,155,36,"",{heading=true,size=22})
local balanceBadge = Ui.plate(settings,207,11,70,25)
local balanceValue = Ui.label(balanceBadge,4,0,62,25,"",{heading=true,color=colors.Yellow,center=true,size=13})
local workshopBadge = Ui.plate(settings,283,11,70,25)
local workshopValue = Ui.label(workshopBadge,4,0,62,25,"",{heading=true,color=colors.Mint,center=true,size=13})
local saveStatus = Ui.label(settings,17,313,196,42,"",{color=Ui.muted})
local saveButton = Ui.button(settings,218,313,165,42,"",{id="settings.save",skin="orange",striped=true})
saveButton.Activated:Connect(function()
	local current=Hud.state
	if current and current.rebirthReady and current.saveStatus~="session" and current.saveStatus~="pending" then
		remotes.StateRequest:FireServer("save")
	end
	if not UiSession.started then UiSession.show(nil) end
end)

local body = Instance.new("ScrollingFrame")
body.Name = "SettingsRows"
body.Position = UDim2.fromOffset(16,54)
body.Size = UDim2.fromOffset(368,250)
body.BackgroundTransparency = 1
body.BorderSizePixel = 0
body.ScrollBarThickness = 4
body.CanvasSize = UDim2.fromOffset(0,395)
body.Parent = settings
local toggles = {}
for i,key in {"sound","music","effects"} do
	local y = (i-1)*49
	local rowSource = UITheme.Template("8. Настройки", "Строка: " .. ({"Звук","Музыка","Эффекты"})[i])
	local row = Ui.plate(body,0,y,358,43,rowSource)
	Ui.label(row,9,0,26,43,({"◖","♫","✦"})[i],{size=18,color=Ui.ink,center=true})
	local caption = Ui.label(row,42,0,225,43,"",{heading=true,size=16})
	local button, set = Ui.toggle(row,288,9,58,25,rowSource)
	UITheme.RegisterElement("settings." .. key, button)
	button.Activated:Connect(function() UiSession.set(key,not UiSession[key]) end)
	toggles[key] = {label=caption,set=set}
end

local sensitivityRow = Ui.plate(body,0,147,358,43)
Ui.label(sensitivityRow,9,0,26,43,"⊙",{size=18,center=true})
local mouse = Ui.label(sensitivityRow,42,0,155,43,"",{heading=true,size=14})
local amount = Ui.label(sensitivityRow,195,0,40,43,"",{size=12,right=true})
local slider, setSlider = Ui.slider(sensitivityRow,245,8,102,27)
UITheme.RegisterElement("settings.sensitivity", slider)
local languageRow = Ui.plate(body,0,196,358,43)
Ui.label(languageRow,9,0,26,43,"◎",{size=19,center=true})
local language = Ui.label(languageRow,42,0,148,43,"",{heading=true,size=16})
Ui.languagePicker(body,206,198,144,"settings.language",I18n.save)

local tutorialButton = Ui.button(body,0,245,358,43,"",{size=16})
UITheme.RegisterElement("settings.tutorial", tutorialButton)
tutorialButton.Activated:Connect(function()
	UiSession.show(nil)
	Tutorial.start()
end)
local rewardStatus = Ui.label(body,0,293,358,22,"",{color=Ui.muted})
local promo = Instance.new("TextBox")
promo.Name = "PromoCode"
promo.Position = UDim2.fromOffset(0,320)
promo.Size = UDim2.fromOffset(223,40)
promo.BackgroundColor3 = Ui.inset
promo.TextColor3 = Ui.ink
promo.PlaceholderColor3 = Ui.muted
promo.FontFace = UITheme.Body
promo.TextSize = 17
promo.Text = ""
promo.ClearTextOnFocus = false
promo.Parent = body
Ui.corner(promo,6)
local redeem = Ui.button(body,231,320,127,40,"",{id="settings.redeem"})
local promoStatus = Ui.label(body,0,367,358,22,"",{color=Ui.amber})
local function submitPromo()
	if redeem.Interactable and #promo.Text>0 and #promo.Text<=32 then
		remotes.YardRequest:FireServer("promo",promo.Text)
	end
end
redeem.Activated:Connect(submitPromo)
promo.FocusLost:Connect(function(enterPressed)
	if enterPressed then submitPromo() end
end)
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
		balanceValue.Text = "● " .. math.floor(current and current.coins or 0)
		workshopValue.Text = "◆ " .. math.floor(current and current.rebirthCoins or 0)
		saveButton.Text = I18n.t("save.action")
		saveButton.Interactable = not UiSession.started or (current ~= nil and current.rebirthReady
			and status ~= "session" and status ~= "pending")
		saveStatus.Text = (if status == "saved" then "✓  " else "") .. I18n.t("save." .. status)
		saveStatus.TextColor3 = if status == "saved" then colors.Mint else colors.Muted
		body.CanvasSize = UDim2.fromOffset(0,if UiSession.started then 395 else 239)
		tutorialButton.Visible=current~=nil and current.biome=="earth" and current.rebirthReady
		tutorialButton.Text = I18n.t("tutorial.replay")
		rewardStatus.Text = I18n.t("rewards.status",current and current.dailyStreak or 0,current and current.friendBonus or 0)
		promo.PlaceholderText = I18n.t("rewards.code")
		redeem.Text = I18n.t("rewards.redeem")
		redeem.Interactable = current~=nil and current.rebirthReady
		if current and (current.message=="rewards.invalid" or current.message=="rewards.used" or current.message=="rewards.redeemed") then
			promoStatus.Text = I18n.t(current.message,current.messageArg)
			if current.message=="rewards.redeemed" then promo.Text="" end
		end
		language.Text = I18n.t("language")
		for key, control in toggles do
			control.label.Text = I18n.t("settings."..key)
			local active = UiSession[key]
			control.set(active,I18n.t(if active then "settings.on" else "settings.off"))
		end
		mouse.Text = I18n.t("settings.mouse")
		amount.Text = string.format("%d%%",math.round(UiSession.sensitivity*100))
		setSlider((UiSession.sensitivity-.25)/1.50)
	end
end

local pulseDuration = Config.Magnet.ImpulseCooldown
local function refreshPulse(cool)
	pulse.Text = "ϟ  " .. (if cool > 0 then I18n.t("impulse.time", cool)
		else I18n.t(if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then "hud.pulse" else "impulse"))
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
	coinsLabel.Text = "●  " .. I18n.t("money")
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
	utility.Text = "⚙  " .. I18n.t("settings")
	upgrades.Text = "⚗  " .. I18n.t("research.title")
	shopButton.Text=I18n.t(if localJob then "route.short" else "program.shortcut")
	local found=0
	for _,count in state.scrapCollection or {} do
		if count>0 then found+=1 end
	end
	collectionButton.Text="▱  " .. I18n.t("scrap.button",found,#ScrapData.Order)
	inviteButton.Text=I18n.t("hud.invite")
	trackerTitle.Text="☷  " .. I18n.t("yard.contracts")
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
	layoutHud()
	refresh()
end)
refresh()
return Hud
