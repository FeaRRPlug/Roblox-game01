local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local ScrapData=require(Shared:WaitForChild("ScrapData"))
local ScrapModel=require(Shared:WaitForChild("ScrapModel"))
local Route=require(Shared:WaitForChild("CampaignData"))
local TweenService=game:GetService("TweenService")
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))
local I18n=require(script.Parent:WaitForChild("I18n"))

local Collection={}
local yardRemote=game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("YardRequest")
local gui=Ui.screen("ScrapCollection",41)
local screenSize
local layout
local panel=Ui.modal(gui,"collection",624,510,function(_,size)
	screenSize=size
	if layout then layout() end
end)
local heading=Ui.modalTitle(panel,"collection",122)
local tally=Ui.plate(panel,0,10,74,25)
tally.Position=UDim2.new(1,-122,0,10)
local progress=Ui.label(tally,4,0,66,25,"",{heading=true,center=true,size=15})
local listing=Instance.new("ScrollingFrame")
listing.BackgroundTransparency=1
listing.BorderSizePixel=0
listing.ScrollBarThickness=6
listing.ScrollBarImageColor3=Ui.amber
listing.ScrollingDirection=Enum.ScrollingDirection.Y
listing.Parent=panel
listing.Name="ScrapGrid"
listing.CanvasSize=UDim2.new()
listing.AutomaticCanvasSize=Enum.AutomaticSize.Y
local list=Instance.new("UIGridLayout")
list.CellPadding=UDim2.fromOffset(8,8)
list.SortOrder=Enum.SortOrder.LayoutOrder
list.Parent=listing
local albums=table.clone(Route.order)
table.insert(albums,"trophies")
table.insert(albums,"all")
local tabs={}
local album="earth"
local function albumColor(id)
	local rgb=Route.ringColors[id]
	return if rgb then Color3.fromRGB(table.unpack(rgb)) else Ui.amber
end
local function planetIcon(parent,id)
	local tint=albumColor(id)
	if not Route.rank[id] then
		UITheme.CreateIcon(parent,if id=="all" then "collection" else "coin",21,UDim2.fromScale(.5,.5),tint)
		return
	end
	local disc=Ui.frame(parent,0,0,21,21,tint)
	disc.AnchorPoint=Vector2.new(.5,.5)
	disc.Position=UDim2.fromScale(.5,.5)
	Ui.corner(disc,11)
	local light=Instance.new("UIGradient")
	light.Rotation=48
	light.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.new(1,1,1)),
		ColorSequenceKeypoint.new(.5,Color3.new(.92,.9,1)),ColorSequenceKeypoint.new(1,Color3.new(.2,.2,.4))})
	light.Parent=disc
	local function mark(x,y,w,h,color,angle)
		local piece=Ui.frame(disc,x,y,w,h,color)
		piece.Rotation=angle
		Ui.corner(piece,h/2)
	end
	local dark=tint:Lerp(Ui.dark,.45)
	if id=="earth" then
		mark(2,5,10,5,Color3.fromRGB(105,239,142),-24)
		mark(9,11,7,6,Color3.fromRGB(90,202,119),37)
	elseif id=="mars" then
		mark(4,6,5,5,dark,0); mark(12,12,4,4,dark,0); mark(7,1,7,2,Ui.ink,0)
	elseif id=="venus" then
		mark(2,6,16,3,Ui.ink,16); mark(3,12,15,2,dark,16)
	elseif id=="ceres" then
		mark(3,9,7,7,dark,0); mark(12,4,4,4,dark,0); mark(12,12,4,3,Ui.ink,0)
	elseif id=="europa" then
		mark(1,9,19,2,Ui.ink,-35); mark(6,9,13,2,dark,55)
	else
		mark(-4,10,29,3,Color3.fromRGB(255,209,111),-20)
	end
end
local back=Ui.button(panel,18,56,150,35,"",{size=15,id="collection.back"})
local rows={}
local selected="common"
local counts={}
local capacity=10
local browsing=true
local awards,ready,equipped={},false,nil
local claim=Ui.button(panel,18,0,350,43,"",{size=15,skin="orange",id="collection.claim"})
claim.Activated:Connect(function()
	if claim.Interactable then yardRemote:FireServer("archive",album) end
end)

function Collection.viewport(parent,x,y,w,h)
	local view=Instance.new("ViewportFrame")
	view.Size=UDim2.fromOffset(w,h)
	view.Position=UDim2.fromOffset(x,y)
	view.BackgroundColor3=Ui.dark
	view.BorderSizePixel=0
	view.Ambient=Color3.fromRGB(177,168,158)
	view.LightColor=Color3.fromRGB(255,235,201)
	view.LightDirection=Vector3.new(-2,-4,-1)
	view.Parent=parent
	Ui.corner(view,8)
	Ui.outline(view)
	local camera=Instance.new("Camera")
	camera.FieldOfView=33
	camera.Parent=view
	view.CurrentCamera=camera
	return view
end

function Collection.model(view,id,biome)
	local old=view:FindFirstChildOfClass("Model")
	if old then old:Destroy() end
	if not id then return nil end
	local model=ScrapModel.create(id,biome)
	model.Parent=view
	local bounds,size=model:GetBoundingBox()
	local target=bounds.Position
	local distance=size.Magnitude*1.72
	view.CurrentCamera.CFrame=CFrame.lookAt(target+Vector3.new(.72,.49,.82).Unit*distance,target)
	return model
end

local details=Ui.plate(panel,258,123,348,365,UITheme.Template("32. Карточка находки", "Экспонат"))
local view=Collection.viewport(details,14,12,316,177)
local obscured=Ui.label(details,10,26,320,119,"?",{heading=true,size=62,center=true,color=Ui.muted})
local rarity=Ui.label(details,17,192,310,24,"",{size=16})
local title=Ui.label(details,17,215,315,38,"",{heading=true,size=23})
title.TextWrapped=true
local description=Ui.label(details,17,257,312,48,"",{size=16,color=Ui.muted})
description.TextWrapped=true
local yield=Ui.label(details,17,312,312,22,"",{size=15})
local note=Ui.label(details,17,335,312,22,"",{size=14,color=Ui.amber})
local shown,shownBiome
local currentBiome="earth"

local function refresh()
	local found,total,archiveFound=0,0,0
	for index,id in ScrapData.Order do
		local data=ScrapData.Types[id]
		local owned=(counts[id] or 0)>0
		local matches=album=="all" or Route.collectionFor(id,data.unique)==album
		if matches then total+=1; if owned then found+=1 end end
		if owned and index<=ScrapData.ArchiveCount then archiveFound+=1 end
		local row=rows[id]
		row.button.Visible=matches
		if not matches then continue end
		row.button.Surface.UIStroke.Color=if selected==id and owned then Ui.amber else UITheme.Colors.Steel
		row.mark.BackgroundColor3=data.color
		row.mark.BackgroundTransparency=if owned then 0 else .7
		row.check.Visible=not owned
		row.icon.Visible=owned
		local biome=Route.collectionFor(id,data.unique)
		if row.mounted~=owned or (owned and row.biome~=biome) then
			Collection.model(row.icon,if owned then id else nil,if data.unique then currentBiome else biome)
			row.mounted,row.biome=owned,biome
		end
	end
	heading.Text=I18n.t("scrap.collection")
	back.Text=I18n.t("scrap.backToGrid")
	back.Visible=not browsing
	for id,tab in tabs do
		tab.button.Visible=browsing
		tab.label.Text=I18n.t(if Route.rank[id] then "flight."..id else "scrap."..id)
		tab.label.TextColor3=if album==id then UITheme.Colors.DarkText else Ui.ink
		Ui.tabSelected(tab.button,album==id)
	end
	listing.Visible=browsing
	details.Visible=not browsing
	local archiveReady=if album=="all" then archiveFound==ScrapData.ArchiveCount else found==total
	local awarded=awards[album]
	local worn=equipped==album
	claim.Text=if awarded then I18n.t(if worn then "archive.equipped" else "archive.equip")
		elseif Route.rank[album] then I18n.t("archive.planetPrize",Route.archiveRewards[album])
		else I18n.t(if archiveReady then "archive.claim" else "archive.prize")
	claim.Active=ready and not worn and (awarded or archiveReady)
	claim.Interactable=claim.Active
	claim.Selectable=claim.Active
	claim.Visible=browsing and album~="trophies"
	progress.Text=string.format("%d / %d",found,total)
	local data=ScrapData.Types[selected]
	local count=counts[selected] or 0
	local visibleId=if count>0 then selected else nil
	local biome=if data.unique then currentBiome else Route.collectionFor(selected,false)
	if visibleId~=shown or biome~=shownBiome then
		shown,shownBiome=visibleId,biome
		Collection.model(view,shown,biome)
	end
	obscured.Visible=count==0
	rarity.TextColor3=data.color
	rarity.Text=I18n.t("scrap.rarity."..data.rarity)
	title.Text=I18n.t(if count>0 or not data.unique then "scrap.name."..selected else "scrap.unknownRelic")
	description.Text=I18n.t(if count>0 then "scrap.desc."..selected elseif data.unique then "scrap.relicLocked" else "scrap.locked")
	yield.Text=if data.unique then I18n.t("scrap.exhibit") else I18n.t("scrap.units",data.units)
	note.Text=if count>0 then (if data.unique then I18n.t("scrap.displayed") else I18n.t("scrap.count",count))
		elseif capacity<data.units then I18n.t("scrap.capacity",data.units) else ""
end

local slot=UITheme.Template("24. Коллекция лома","Слот 1","Rectangle 59")
for index,id in ScrapData.Order do
	local row=Ui.button(listing,0,0,100,96,"",{id="collection.item." .. id,source=slot})
	row.LayoutOrder=index
	local icon=Collection.viewport(row,5,5,0,0)
	icon.Size=UDim2.new(1,-10,1,-17)
	icon.BackgroundTransparency=1
	icon:FindFirstChildOfClass("UIStroke"):Destroy()
	local mark=Ui.frame(row,5,0,0,4)
	mark.Position=UDim2.new(0,5,1,-7)
	mark.Size=UDim2.new(1,-10,0,4)
	local check=Ui.label(row,4,5,0,0,"?",{heading=true,size=22,center=true,color=Ui.muted})
	check.Size=UDim2.new(1,-8,1,-17)
	rows[id]={button=row,check=check,mark=mark,icon=icon}
	row.Activated:Connect(function()
		selected=id
		browsing=false
		refresh()
	end)
end

for _,id in albums do
	local button=Ui.button(panel,0,0,76,51,"",{id="collection."..id})
	local face=button.Surface.Foreground
	local art=Ui.frame(face,0,2,0,24)
	art.BackgroundTransparency=1
	art.Size=UDim2.new(1,0,0,24)
	planetIcon(art,id)
	local label=Ui.label(face,2,26,0,19,"",{heading=true,size=12,center=true})
	label.Size=UDim2.new(1,-4,0,19)
	label.TextScaled=true
	tabs[id]={button=button,label=label}
	button.Activated:Connect(function()
		album=id
		listing.CanvasPosition=Vector2.zero
		refresh()
	end)
end
back.Activated:Connect(function() browsing=true; refresh() end)

local scale=Instance.new("UIScale")
scale.Parent=panel
local function place(element,x,y,width,height)
	element.Position=UDim2.fromOffset(x,y)
	element.Size=UDim2.fromOffset(width,height)
end
layout=function()
	local compact=screenSize.X<640
	local width,height=if compact then 356 else 738,if compact then 460 else 434
	panel.Size=UDim2.fromOffset(width,height)
	scale.Scale=math.clamp(math.min((screenSize.X-18)/width,(screenSize.Y-16)/height),.01,1)
	place(claim,18,height-49,width-36,37)
	local perRow=if compact then 4 else 8
	local tabWidth=math.floor((width-36-5*(perRow-1))/perRow)
	for i,id in albums do
		place(tabs[id].button,18+((i-1)%perRow)*(tabWidth+5),52+math.floor((i-1)/perRow)*55,tabWidth,51)
	end
	local top=if compact then 165 else 110
	listing.Position=UDim2.fromOffset(18,top)
	listing.Size=UDim2.new(1,-36,1,-top-56)
	local columns=if compact then 4 else 7
	local cell=math.floor((width-36-8-(columns-1)*8)/columns)
	list.FillDirectionMaxCells=columns
	list.CellSize=UDim2.fromOffset(cell,cell)
	if compact then
		place(details,18,103,320,333)
		place(view,10,10,300,146)
		place(obscured,10,10,300,146)
		place(rarity,12,160,296,22)
		place(title,12,183,296,40)
		place(description,12,225,296,48)
		place(yield,12,273,296,22)
		place(note,12,298,296,22)
	else
		place(details,18,103,702,314)
		place(view,12,12,296,290)
		place(obscured,12,12,296,290)
		place(rarity,328,40,354,24)
		place(title,328,69,354,57)
		place(description,328,132,354,62)
		place(yield,328,205,354,28)
		place(note,328,236,354,27)
	end
end
if screenSize then layout() end

local function celebrate(id,amount)
	local tint=albumColor(id)
	local toast=Ui.plate(panel,0,0,308,70)
	toast.AnchorPoint=Vector2.new(.5,.5)
	toast.Position=UDim2.fromScale(.5,.5)
	toast.ZIndex=35
	toast.InnerRim.UIStroke.Color=tint
	local text=Ui.label(toast,9,8,290,54,I18n.t("archive.planetAward",amount),{heading=true,size=17,center=true,color=tint})
	text.TextWrapped=true
	if UiSession.effects and not game:GetService("GuiService").ReducedMotionEnabled then
		local zoom=Instance.new("UIScale")
		zoom.Scale=.5
		zoom.Parent=toast
		TweenService:Create(zoom,TweenInfo.new(.4,Enum.EasingStyle.Back),{Scale=1}):Play()
		for i=1,20 do
			local a=i*math.pi/10
			local spark=Ui.frame(toast,154,35,5,11,({tint,Ui.amber,Ui.ink,UITheme.Colors.Mint})[i%4+1])
			spark.Rotation=i*18
			TweenService:Create(spark,TweenInfo.new(.85,Enum.EasingStyle.Quart),{
				Position=UDim2.fromOffset(154+math.cos(a)*150,35+math.sin(a)*106),
				Rotation=i*18+160,BackgroundTransparency=1}):Play()
		end
	end
	game:GetService("Debris"):AddItem(toast,2.1)
end

function Collection.setState(state)
	local nextCounts=state.scrapCollection or {}
	local nextBiome=state.biome or currentBiome
	local changed=currentBiome~=nextBiome or capacity~=(state.capacity or 10) or equipped~=state.ringWorld or ready~=state.rebirthReady
	awards=table.clone(state.archives or {})
	awards.all=state.archiveMedal==true
	equipped,ready=state.ringWorld,state.rebirthReady
	if UiSession.modal=="collection" and (state.message=="archive.planetAward" or state.message=="archive.awarded") then
		celebrate(equipped,state.messageArg or 650)
	end
	for _,id in ScrapData.Order do
		if counts[id]~=nextCounts[id] then changed=true; break end
	end
	currentBiome=nextBiome
	counts,capacity=nextCounts,state.capacity or 10
	if changed and UiSession.modal=="collection" then refresh() end
end

function Collection.open(id)
	browsing=not ScrapData.Types[id]
	album=currentBiome
	if ScrapData.Types[id] then
		selected=id
		album=Route.collectionFor(id,ScrapData.Types[id].unique)
	end
	listing.CanvasPosition=Vector2.zero
	UiSession.show("collection")
	refresh()
end

function Collection.toggle()
	browsing=true
	album=currentBiome
	listing.CanvasPosition=Vector2.zero
	UiSession.toggle("collection")
end
UiSession.Changed:Connect(function()
	if UiSession.modal=="collection" then refresh() end
end)
I18n.Changed:Connect(refresh)
refresh()
return Collection
