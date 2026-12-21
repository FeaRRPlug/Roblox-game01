local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local ScrapData=require(Shared:WaitForChild("ScrapData"))
local ScrapModel=require(Shared:WaitForChild("ScrapModel"))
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
local all=Ui.button(panel,18,56,145,35,"",{size=15,id="collection.all",
	source=UITheme.Template("24. Коллекция лома", "Кнопка: Все", "Поверхность")})
local trophies=Ui.button(panel,173,56,145,35,"",{size=15,id="collection.trophies"})
local back=Ui.button(panel,18,56,150,35,"",{size=15,id="collection.back"})
local rows={}
local selected="common"
local counts={}
local capacity=10
local trophyOnly=false
local browsing=true
local awarded,ready=false,false
local claim=Ui.button(panel,18,0,350,43,"",{size=15,skin="orange",id="collection.claim"})
claim.Activated:Connect(function()
	if claim.Active then yardRemote:FireServer("archive","claim") end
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
	local found,archiveFound,trophyCount=0,0,0
	for index,id in ScrapData.Order do
		local data=ScrapData.Types[id]
		local owned=(counts[id] or 0)>0
		if owned then found+=1; if data.unique then trophyCount+=1 end end
		if owned and index<=ScrapData.ArchiveCount then archiveFound+=1 end
		local row=rows[id]
		row.button.Visible=not trophyOnly or data.unique
		row.button.Surface.UIStroke.Color=if selected==id and owned then Ui.amber else UITheme.Colors.Steel
		row.mark.BackgroundColor3=data.color
		row.mark.BackgroundTransparency=if owned then 0 else .7
		row.check.Visible=not owned
		row.icon.Visible=owned
		if row.mounted~=owned or (owned and row.biome~=currentBiome) then
			Collection.model(row.icon,if owned then id else nil,currentBiome)
			row.mounted,row.biome=owned,currentBiome
		end
	end
	heading.Text=I18n.t("scrap.collection")
	back.Text=I18n.t("scrap.backToGrid")
	back.Visible=not browsing
	all.Visible=browsing
	trophies.Visible=browsing
	listing.Visible=browsing
	details.Visible=not browsing
	local archiveReady=archiveFound==ScrapData.ArchiveCount
	claim.Text=I18n.t(if awarded then "archive.claimed" elseif archiveReady then "archive.claim" else "archive.prize")
	claim.Active=ready and not awarded and archiveReady
	claim.Interactable=claim.Active
	claim.Selectable=claim.Active
	claim.Visible=browsing and (awarded or archiveReady)
	listing.Size=UDim2.new(1,-36,1,if claim.Visible then -156 else -114)
	progress.Text=if trophyOnly then string.format("%d / %d",trophyCount,#ScrapData.Trophies+1)
		else string.format("%d / %d",found,#ScrapData.Order)
	all.Text=I18n.t("scrap.all")
	trophies.Text=I18n.t("scrap.trophies")
	Ui.tabSelected(all,not trophyOnly)
	Ui.tabSelected(trophies,trophyOnly)
	local data=ScrapData.Types[selected]
	local count=counts[selected] or 0
	local visibleId=if count>0 then selected else nil
	if visibleId~=shown or currentBiome~=shownBiome then
		shown,shownBiome=visibleId,currentBiome
		Collection.model(view,shown,currentBiome)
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

local function filter(active)
	trophyOnly=active
	listing.CanvasPosition=Vector2.zero
	if active and not ScrapData.Types[selected].unique then selected=ScrapData.Trophies[1] end
	refresh()
end
all.Activated:Connect(function() filter(false) end)
trophies.Activated:Connect(function() filter(true) end)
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
	listing.Position=UDim2.fromOffset(18,103)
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

function Collection.setState(state)
	local nextCounts=state.scrapCollection or {}
	local nextBiome=state.biome or currentBiome
	local changed=currentBiome~=nextBiome or capacity~=(state.capacity or 10) or awarded~=(state.archiveMedal==true) or ready~=state.rebirthReady
	awarded,ready=state.archiveMedal==true,state.rebirthReady
	for _,id in ScrapData.Order do
		if counts[id]~=nextCounts[id] then changed=true; break end
	end
	currentBiome=nextBiome
	counts,capacity=nextCounts,state.capacity or 10
	if changed and UiSession.modal=="collection" then refresh() end
end

function Collection.open(id)
	browsing=not ScrapData.Types[id]
	if ScrapData.Types[id] then
		selected=id
		trophyOnly=ScrapData.Types[id].unique
		listing.CanvasPosition=Vector2.zero
	end
	UiSession.show("collection")
	refresh()
end

function Collection.toggle()
	browsing=true
	UiSession.toggle("collection")
end
UiSession.Changed:Connect(function()
	if UiSession.modal=="collection" then refresh() end
end)
I18n.Changed:Connect(refresh)
refresh()
return Collection
