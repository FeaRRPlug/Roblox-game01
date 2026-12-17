local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Ui = require(script.Parent:WaitForChild("Ui"))
local I18n = require(script.Parent:WaitForChild("I18n"))
local UiSession = require(script.Parent:WaitForChild("UiSession"))
local CollectionUI = require(script.Parent:WaitForChild("CollectionUI"))
local Tutorial = require(script.Parent:WaitForChild("TutorialUI"))
local ScrapData=require(ReplicatedStorage.Shared:WaitForChild("ScrapData"))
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
local gui = Ui.screen("MagnetHud",10)
local panels = Ui.screen("MagnetPanels",41)
local stats = Ui.plate(gui,14,14,176,77)
local coinsLabel = Ui.label(stats,12,8,90,20,"",{size=15,color=Ui.muted})
local coins = Ui.label(stats,12,27,90,37,"",{heading=true,size=24})
local incomeLabel = Ui.label(stats,100,8,68,20,"",{size=14,color=Ui.muted})
local income = Ui.label(stats,100,27,68,37,"",{size=18})
Ui.frame(stats,91,14,1,44,Ui.line)

local objective=Ui.plate(gui,0,0,298,58)
objective.AnchorPoint=Vector2.new(.5,0)
local progressButton=Ui.button(objective,10,3,278,37,"",{skin="bare",heading=true,size=21})
progressButton.Name="RocketProgressShortcut"
progressButton.Activated:Connect(function()
	local current=Hud.state
	if current and current.biome~="earth" then CampaignUI.toggle()
	else RocketUI.toggle() end
end)
RocketUI.onLaunch(function(phase)
	if phase=="ready" then remotes.LaunchRequest:FireServer()
	end
end)
local objectiveBar=Ui.bar(objective,18,44,262,6)

local function shortcut(parent,x,y,w,h,name,glyph)
	local button=Ui.button(parent,x,y,w,h,"",{background=Ui.amber})
	button.Name=name
	local symbol=Ui.label(button,7,2,34,h-4,glyph,{size=24,heading=true,center=true,color=Ui.amberInk})
	local label=Ui.label(button,43,2,w-48,h-4,"",{size=16,heading=true,color=Ui.amberInk})
	label.TextScaled=true
	label.TextWrapped=true
	local limit=label:FindFirstChildOfClass("UITextSizeConstraint")
	limit.MinTextSize,limit.MaxTextSize=10,17
	limit.Parent=label
	return button,label,symbol
end

local utility,settingsTip=shortcut(gui,0,0,153,49,"SettingsShortcut","⚙")
utility.AnchorPoint=Vector2.new(1,0)
utility.Position=UDim2.new(1,-14,0,14)
utility.Activated:Connect(function() UiSession.toggle("settings") end)

local navigation=Ui.frame(gui,0,0,172,226)
navigation.BackgroundTransparency=1
local upgrades,upgradesTip=shortcut(navigation,0,0,172,50,"ResearchShortcut","⌬")
upgrades.Activated:Connect(TreeUI.toggle)
local shopButton,shopLabel=shortcut(navigation,0,58,172,50,"ProgramShortcut","🚀")
shopButton.Activated:Connect(function()
	if Hud.state and Hud.state.biome~="earth" then CampaignUI.toggle() else ProgramUI.toggle() end
end)
local collectionButton,collectionTip=shortcut(navigation,0,116,172,50,"CollectionShortcut","▤")
collectionButton.Activated:Connect(CollectionUI.toggle)
local inviteButton,inviteTip=shortcut(navigation,0,174,172,50,"InviteShortcut","+")
inviteButton.Activated:Connect(InviteUI.toggle)
local navButtons={upgrades,shopButton,collectionButton,inviteButton}

local cargoBox = Ui.plate(gui,0,0,187,68)
cargoBox.AnchorPoint = Vector2.new(0,1)
local cargo = Ui.label(cargoBox,12,4,162,25,"",{size=18})
local cargoBar = Ui.bar(cargoBox,12,33,163,6)
local radius = Ui.label(cargoBox,12,44,162,18,"",{size=14,color=Ui.muted})

local pulse,pulseTip,pulseIcon=shortcut(gui,0,0,150,55,"PulseShortcut","ϟ")
pulse.AnchorPoint = Vector2.new(1,1)
local hintStrip=Ui.plate(gui,0,0,426,35)
hintStrip.AnchorPoint=Vector2.new(.5,1)
local hint=Ui.label(hintStrip,10,3,406,29,"",{size=15,center=true,color=Ui.muted})

local tracker=Ui.plate(gui,0,0,233,128)
tracker.Name="ContractProgress"
tracker.AnchorPoint=Vector2.new(1,0)
local trackerTitle=Ui.label(tracker,10,4,212,25,"",{heading=true,size=16})
local trackerRows={}
for _,job in Yard.Contracts do
	local row=Ui.frame(tracker,10,31,213,30)
	row.BackgroundTransparency=1
	local caption=Ui.label(row,0,0,143,20,"",{size=14})
	local counter=Ui.label(row,144,0,69,20,"",{size=14,right=true,color=Ui.amber})
	local fill=Ui.bar(row,0,22,213,5)
	trackerRows[job.id]={row=row,caption=caption,counter=counter,fill=fill}
end

local toastBox = Ui.plate(gui,0,0,356,47)
toastBox.AnchorPoint = Vector2.new(.5,0)
local toast = Ui.label(toastBox,12,3,332,41,"",{size=16,center=true,color=Ui.amber})
toastBox.Visible = false
local scaled = {stats,objective,utility,navigation,cargoBox,pulse,hintStrip,toastBox,tracker}
for _,element in scaled do
	if not element:FindFirstChildOfClass("UIScale") then
		local scale = Instance.new("UIScale")
		scale.Parent = element
	end
end

Ui.followViewport(function(viewport)
	local width, height = viewport.X, viewport.Y
	local low = height < 490
	local narrow = width < (if low then 591 else 758)
	local touch = UserInputService.TouchEnabled
	local scale = if narrow then math.clamp((width-28)/351,.74,.98) elseif low then .82 else math.min(1.07,(width-40)/686)
	for _,element in scaled do
		local s=element:FindFirstChildOfClass("UIScale")
		s:SetAttribute("BaseScale",scale)
		s.Scale=scale
	end
	local objectiveY = if narrow then 18+77*scale else 14
	objective.Position = UDim2.new(.5,0,0,objectiveY)
	local toastWidth=if narrow then 350 else math.clamp((width-48)/scale-492,212,398)
	toastBox.Size=UDim2.fromOffset(toastWidth,47)
	toast.Size=UDim2.fromOffset(toastWidth-24,41)
	toast.TextWrapped=true
	toastBox.Position = UDim2.new(.5,0,0,objectiveY+58*scale+6)
	tracker.Position = UDim2.new(1,-12,0,if narrow then objectiveY+58*scale+55 else 78)
	hintStrip.Position = UDim2.new(.5,0,1,-17)
	hintStrip.Visible = not touch and width>=840 and not low
	local navTop = if narrow then objectiveY+58*scale+55
		elseif low then 83 else math.max(115,(height-240*scale)/2)
	for index,button in navButtons do
		button.Position=UDim2.fromOffset(0,(index-1)*(if low then 46 else 58))
	end
	if low and not narrow then
		-- Two columns leave space for the thumbsticks in landscape.
		for index,button in navButtons do
			button.Position=UDim2.fromOffset(((index-1)%2)*179,math.floor((index-1)/2)*54)
		end
	end
	if low and narrow then navTop=objectiveY+58*scale+50 end
	local trackerWidth = if narrow then math.clamp(math.floor((width-28)/scale)-178,155,201) else 246
	tracker.Size=UDim2.fromOffset(trackerWidth,tracker.Size.Y.Offset)
	tracker:SetAttribute("TrackerWidth",trackerWidth)
	trackerTitle.Size = UDim2.fromOffset(trackerWidth-20,25)
	for _,ui in trackerRows do
		local countWidth = if narrow then 46 else 69
		local usable = trackerWidth-20
		ui.caption.Size = UDim2.fromOffset(usable-countWidth,20)
		ui.counter.Position = UDim2.fromOffset(usable-countWidth,0)
		ui.counter.Size = UDim2.fromOffset(countWidth,20)
		ui.fill.Parent.Size = UDim2.fromOffset(usable,5)
	end
	navigation.Position = UDim2.fromOffset(14,navTop)
	local bottomGap = if touch then (if low then 96 else 138) else 17
	cargoBox.Position = UDim2.new(0,14,1,-bottomGap)
	pulse.Position = UDim2.new(1,-14,1,-bottomGap)
end)
local serial = 0
local message
local messageArg

local settings = Ui.modal(panels,"settings",400,425)
local settingsTitle = Ui.label(settings,21,13,300,30,"",{heading=true,size=22})
local language = Ui.label(settings,21,57,351,22,"",{color=Ui.muted})
Ui.languagePicker(settings,21,85,358,I18n.save)
Ui.frame(settings,21,136,358,1,Ui.line)
local toggles = {}
for i,key in {"sound","music","effects"} do
	local y = 149+(i-1)*44
	local row = Ui.plate(settings,21,y,358,36)
	local label = Ui.label(row,10,1,250,34,"")
	local button = Ui.button(row,280,4,69,28,"",{size=12,background=Ui.dark})
	button.Activated:Connect(function() UiSession.set(key,not UiSession[key]) end)
	toggles[key] = {label=label,button=button}
end

local mouse = Ui.label(settings,21,288,275,19,"",{size=13})
local amount = Ui.label(settings,310,288,66,19,"",{size=13,right=true})
local slider = Ui.button(settings,21,322,358,18,"",{background=Ui.dark})
local sliderFill = Ui.frame(slider,0,0,1,18,Ui.amber)
Ui.corner(sliderFill,6)
local tutorialButton = Ui.button(settings,21,366,358,43,"",{size=17})
tutorialButton.Activated:Connect(function()
	UiSession.show(nil)
	Tutorial.start()
end)
local changing
local function slide(input)
	local alpha = math.clamp((input.Position.X-slider.AbsolutePosition.X)/slider.AbsoluteSize.X,0,1)
	UiSession.set("sensitivity",math.round((.25+alpha*1.50)*100)/100)
end
slider.InputBegan:Connect(function(input)
	if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
		changing = input
		slide(input)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if changing and (input==changing or input.UserInputType==Enum.UserInputType.MouseMovement) then
		slide(input)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input==changing then changing=nil end
end)

local function refreshModal()
	if UiSession.modal=="settings" then
		settingsTitle.Text = I18n.t("settings")
		tutorialButton.Text = I18n.t("tutorial.replay")
		language.Text = I18n.t("language")
		for key, control in toggles do
			control.label.Text = I18n.t("settings."..key)
			local active = UiSession[key]
			control.button.Text = I18n.t(if active then "settings.on" else "settings.off")
			control.button.BackgroundColor3 = if active then Ui.amber else Ui.dark
			control.button.TextColor3 = if active then Ui.amberInk else Ui.muted
		end
		mouse.Text = I18n.t("settings.mouse")
		amount.Text = string.format("%d%%",math.round(UiSession.sensitivity*100))
		sliderFill.Size = UDim2.fromScale((UiSession.sensitivity-.25)/1.50,1)
	end
end

local function refreshPulse(cool)
	pulseTip.Text = if cool>0 then I18n.t("impulse.time",cool) else I18n.t(if UserInputService.TouchEnabled then "impulse" else "hud.pulse")
	pulse.BackgroundColor3 = if cool>0 then Ui.inset else Ui.amber
	pulseIcon.Text=if cool>0 then tostring(cool) else "ϟ"
	pulseIcon.TextColor3=if cool>0 then Ui.ink else Ui.amberInk
	pulseTip.TextColor3=pulseIcon.TextColor3
end

function Hud.setEconomy(balance, cooldown)
	local state = Hud.state
	if not state then return end
	if math.floor(state.coins) ~= math.floor(balance) then coins.Text = tostring(math.floor(balance)) end
	if math.ceil(state.impulseCooldown or 0) ~= math.ceil(cooldown) then
		refreshPulse(math.ceil(cooldown))
	end
	state.coins = balance
	state.impulseCooldown = cooldown
end

local function refresh()
	local state = Hud.state or {}
	local load, capacity = state.load or 0, state.capacity or 10
	local built, total = state.rocketBlocks or 0,state.rocketTotal or RocketProgress.TotalBlocks
	local cool = math.ceil(state.impulseCooldown or 0)
	gui.Enabled = UiSession.started and UiSession.modal==nil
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
	progressButton.Active=true
	objectiveBar.Parent.Visible=true
	progressButton.TextColor3=if waiting then Ui.amber else Ui.ink
	objectiveBar.Size=UDim2.fromScale(math.clamp(built/total,0,1),1)
	settingsTip.Text = I18n.t("settings")
	upgradesTip.Text = I18n.t("research.title")
	shopLabel.Text=I18n.t(if localJob then "route.short" else "program.shortcut")
	local found=0
	for _,count in state.scrapCollection or {} do
		if count>0 then found+=1 end
	end
	collectionTip.Text=I18n.t("scrap.button",found,#ScrapData.Order)
	inviteTip.Text=I18n.t("hud.invite")
	trackerTitle.Text=I18n.t("yard.contracts")
	local activeRows=0
	for _,job in Yard.Contracts do
		local ui=trackerRows[job.id]
		local jobState=state.yardContracts and state.yardContracts[job.id]
		ui.row.Visible=jobState~=nil and not jobState.claimed
		if ui.row.Visible then
			ui.row.Position=UDim2.fromOffset(10,31+activeRows*30)
			ui.caption.Text=I18n.t("hud.contract."..job.id)
			ui.counter.Text=if jobState.count>=job.goal then I18n.t("hud.contractReady")
				else string.format("%d/%d",jobState.count,job.goal)
			ui.fill.Size=UDim2.fromScale(math.clamp(jobState.count/job.goal,0,1),1)
			activeRows+=1
		end
	end
	tracker.Visible=activeRows>0
	tracker.Size=UDim2.fromOffset(tracker:GetAttribute("TrackerWidth") or 233,38+activeRows*30)
	cargo.Text = string.format("%s  %d/%d",I18n.t("cargo"),load,capacity)
	cargoBar.Size = UDim2.fromScale(math.clamp(load/capacity,0,1),1)
	radius.Text = I18n.t("radius").." "..(state.radius or 6)
	refreshPulse(cool)
	hint.Text = if UserInputService.TouchEnabled then "" else I18n.t("controls")
	if message then
		toast.Text = if type(messageArg)=="number" then I18n.t(message,messageArg) else I18n.t(message)
	end
	refreshModal()
end

function Hud.setState(state)
	Hud.state = state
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
		toastBox.Visible = true
		task.delay(2.4,function()
			if token==serial then
				toastBox.Visible = false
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

Hud.impulseButton = pulse
I18n.Changed:Connect(refresh)
UiSession.Changed:Connect(refresh)
refresh()
return Hud
