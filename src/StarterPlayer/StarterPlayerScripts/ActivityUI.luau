local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RocketProgress = require(Shared:WaitForChild("RocketProgress"))
local ScrapData = require(Shared:WaitForChild("ScrapData"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local UITheme = require(script.Parent:WaitForChild("UITheme"))
local UiSession = require(script.Parent:WaitForChild("UiSession"))
local I18n = require(script.Parent:WaitForChild("I18n"))
local Collection = require(script.Parent:WaitForChild("CollectionUI"))
local Tutorial = require(script.Parent:WaitForChild("TutorialUI"))

local Activity={}
local gui=Ui.screen("MagnetActivity",65)
local card=UITheme.CreateWindow(gui,"Event",UDim2.fromOffset(442,168))
card.AnchorPoint=Vector2.new(.5,.5)
card.Position=UDim2.fromScale(.5,.79)
Ui.scaleWithViewport(card,456,390)
card.Visible=false

local rim=Instance.new("UIStroke")
rim.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
rim.Thickness=2
rim.Transparency=.13
rim.Parent=card

local art=Collection.viewport(card,13,16,108,109)
local badge=Ui.plate(card,20,47,83,60,UITheme.Template("12. Веха пройдена","Награда"))
local medal=UITheme.BranchIcon(badge,"income",Ui.amber)
medal.Position=UDim2.new(.5,0,0,4)
local stage=Ui.label(badge,3,43,77,16,"",{heading=true,center=true,size=13,color=Ui.amber})
local title=Ui.label(card,127,8,301,30,"",{heading=true,size=21})
local name=Ui.label(card,127,38,301,23,"",{heading=true,size=18})
local rewardPlate=Ui.plate(card,124,65,301,27,UITheme.Template("12. Веха пройдена","Награда"))
rewardPlate.InnerRim.UIStroke.Color=Ui.amber
local detail=Ui.label(card,133,66,280,24,"",{size=15})
local nextStage=Ui.label(card,127,93,298,21,"",{size=13,color=Ui.muted})
local open=Ui.button(card,126,118,296,33,"",{size=14,skin="orange",striped=true,id="activity.open",
	source=UITheme.Template("12. Веха пройдена","Кнопка: Забрать","Поверхность")})
local lifetime,lifetimeTrack=Ui.bar(card,126,156,296,3)

local chip=Ui.plate(gui,0,0,112,31)
Ui.outline(chip)
chip.AnchorPoint=Vector2.new(.5,1)
chip.Position=UDim2.new(.5,0,1,-57)
Ui.scaleWithViewport(chip,450,345)
local pickup=Ui.label(chip,4,0,104,31,"",{center=true,size=14,heading=true})
chip.Visible=false
local pickupUnits
local pickupToken=0

local discovery=Ui.modal(gui,"discoveryCard",430,249)
local discoveryTitle=Ui.label(discovery,17,7,352,34,"",{heading=true,size=23})
local exhibit=Ui.plate(discovery,16,55,398,127,UITheme.Template("32. Карточка находки","Экспонат"))
exhibit.InnerRim.UIStroke.Color=UITheme.Colors.Mint
local exhibitArt=Collection.viewport(exhibit,9,8,127,111)
local exhibitName=Ui.label(exhibit,147,32,237,50,"",{heading=true,size=20})
local exhibitRarity=Ui.label(exhibit,147,9,237,22,"",{heading=true,color=UITheme.Colors.Mint})
local exhibitSource=Ui.label(exhibit,147,85,237,27,"",{color=Ui.muted})
local back=Ui.button(discovery,16,193,192,42,"",{id="discoveryCard.back"})
local collection=Ui.button(discovery,222,193,192,42,"",{skin="orange",striped=false,id="discoveryCard.collection",
	source=UITheme.Template("32. Карточка находки","Кнопка: В коллекцию","Поверхность")})
local shownExhibit
local function refreshExhibit()
	local item=shownExhibit
	if not item then return end
	discoveryTitle.Text=I18n.t("discovery.title")
	exhibitName.Text=I18n.t("scrap.name."..item.id)
	exhibitRarity.Text=I18n.t("scrap.rarity."..ScrapData.Types[item.id].rarity)
	exhibitSource.Text=I18n.t("discovery.source",I18n.t("flight."..item.biome))
	back.Text=I18n.t("ui.back")
	collection.Text=I18n.t("scrap.view")
end
back.Activated:Connect(function() UiSession.show(nil) end)
collection.Activated:Connect(function()
	if shownExhibit then Collection.open(shownExhibit.id) end
end)

local queue={}
local current
local serial=0
local pendingTweens={}
local rotation=Instance.new("NumberValue")
local model
local base
local function place(element,x,y,width,height)
	element.Position=UDim2.fromOffset(x,y)
	element.Size=UDim2.fromOffset(width,height)
end
rotation.Changed:Connect(function(yaw)
	if model then model:PivotTo(base*CFrame.Angles(0,yaw,0)) end
end)

local function refresh()
	if not current then return end
	local id=current.id
	if id then
		title.Text=I18n.t(if ScrapData.Types[id].unique then "scrap.trophyFound" else "scrap.discovery")
		name.Text=I18n.t("scrap.name."..id)
		detail.Text=I18n.t("scrap.rarity."..ScrapData.Types[id].rarity)
		nextStage.Text=if ScrapData.Types[id].unique then I18n.t("scrap.exhibit") else I18n.t("scrap.units",ScrapData.Types[id].units)
		open.Text=I18n.t("scrap.view")
	else
		local event=current.program
		local milestone=RocketProgress.Milestones[event.index]
		title.Text=I18n.t(if event.reward>0 then "milestone.title" else "program.title")
		name.Text=I18n.t("program.event."..milestone.id)
		detail.Text=I18n.t(if event.reward>0 then "program.reward" else "program.inProgress",event.reward)
		nextStage.Text=I18n.t("program.stepNumber",event.index,#RocketProgress.Milestones)
		stage.Text=event.index.."/"..#RocketProgress.Milestones
		open.Text=I18n.t("program.shortcut")
	end
end

local function tween(object,seconds,properties,style)
	local animation=TweenService:Create(object,TweenInfo.new(seconds,style or Enum.EasingStyle.Quad,
		Enum.EasingDirection.Out),properties)
	table.insert(pendingTweens,animation)
	animation:Play()
end

local function clearCard()
	serial+=1
	for _,animation in pendingTweens do animation:Cancel() end
	table.clear(pendingTweens)
	card.Visible=false
	model=nil
	current=nil
end

local function canShow()
	return UiSession.started and UiSession.modal == nil and not Tutorial.isVisible()
end

local function nextCard()
	if current or not canShow() or #queue==0 then return end
	current=table.remove(queue,1)
	local id=current.id
	local awarded=current.program~=nil and current.program.reward>0
	card.Size=UDim2.fromOffset(if awarded then 348 else 442,if awarded then 252 else 168)
	place(title,if awarded then 18 else 127,8,if awarded then 312 else 301,30)
	place(badge,if awarded then 132 else 20,47,83,60)
	place(name,if awarded then 18 else 127,if awarded then 113 else 38,if awarded then 312 else 301,26)
	place(rewardPlate,51,148,246,33)
	place(detail,if awarded then 61 else 133,if awarded then 150 else 66,if awarded then 226 else 280,28)
	place(open,if awarded then 48 else 126,if awarded then 193 else 118,if awarded then 252 else 296,if awarded then 42 else 33)
	place(lifetimeTrack,if awarded then 48 else 126,if awarded then 241 else 156,if awarded then 252 else 296,3)
	for _,label in {title,name,detail} do
		label.TextXAlignment=if awarded then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	end
	nextStage.Visible=not awarded
	local tint=if id then ScrapData.Types[id].color else Ui.amber
	local duration=if id then 3.2 else 4.8
	rim.Color,detail.TextColor3,lifetime.BackgroundColor3=tint,tint,tint
	title.TextColor3=tint
	rim.Thickness,rim.Transparency=2,.15
	badge.Visible=id==nil
	rewardPlate.Visible=awarded
	art.Visible=id~=nil
	rotation.Value=0
	model=Collection.model(art,id,current.biome)
	base=if model then model:GetPivot() else nil
	lifetime.Size=UDim2.fromScale(1,1)
	local effects=UiSession.effects and not GuiService.ReducedMotionEnabled
	local center=if awarded then .68 else .79
	card.Position=UDim2.new(.5,0,center,if effects then 18 else 0)
	card.Visible=true
	chip.Visible=false
	refresh()
	if effects then
		if model then
			model:PivotTo(base*CFrame.Angles(0,-.7,0))
			rotation.Value=-.7
			tween(rotation,1.05,{Value=.25})
		end
		tween(card,.36,{Position=UDim2.fromScale(.5,center)},Enum.EasingStyle.Back)
		rim.Thickness,rim.Transparency=4,0
		tween(rim,.65,{Thickness=2,Transparency=.15})
	end
	tween(lifetime,duration,{Size=UDim2.fromScale(0,1)},Enum.EasingStyle.Linear)
	local token=serial
	task.delay(duration,function()
		if serial~=token then return end
		clearCard()
		nextCard()
	end)
end

open.Activated:Connect(function()
	if not current then return end
	local selected=current
	clearCard()
	if selected.id then
		shownExhibit=selected
		Collection.model(exhibitArt,selected.id,selected.biome)
		refreshExhibit()
		UiSession.show("discoveryCard")
	else UiSession.show("spaceProgram") end
	nextCard()
end)

function Activity.receive(state)
	if state.programEvent then
		if current and current.id then
			table.insert(queue,1,current)
			clearCard()
		end
		local index=1
		while queue[index] and queue[index].program do index+=1 end
		table.insert(queue,index,{program=state.programEvent})
	end
	for _,id in state.scrapFinds or {} do
		if ScrapData.Types[id] then table.insert(queue,{id=id,biome=state.biome}) end
	end
	nextCard()

	local id=state.scrapPickup
	if id and canShow() and not current then
		pickupUnits=state.pickupUnits or ScrapData.Types[id].units
		local data=ScrapData.Types[id]
		pickup.Text=I18n.t("scrap.pickup",pickupUnits)
		pickup.TextColor3=data.color
		chip.Visible=true
		if UiSession.effects then Ui.flash(chip) end
		pickupToken+=1
		local token=pickupToken
		task.delay(.8,function()
			if pickupToken==token then chip.Visible=false end
		end)
	end
end

local function syncVisibility()
	if canShow() then
		nextCard()
	else
		chip.Visible=false
		if current then
			table.insert(queue,1,current)
			clearCard()
		end
	end
end
UiSession.Changed:Connect(syncVisibility)
Tutorial.VisibilityChanged:Connect(syncVisibility)
I18n.Changed:Connect(function()
	refreshExhibit()
	refresh()
	if pickupUnits then pickup.Text=I18n.t("scrap.pickup",pickupUnits) end
end)
return Activity
