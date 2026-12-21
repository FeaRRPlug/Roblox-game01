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
local heading=Ui.label(panel,18,8,425,36,"",{heading=true,size=24})
local progress=Ui.label(panel,19,45,343,24,"",{color=Ui.amber,size=15})
local listing=Instance.new("ScrollingFrame")
listing.BackgroundTransparency=1
listing.BorderSizePixel=0
listing.ScrollBarThickness=6
listing.ScrollBarImageColor3=Ui.amber
listing.ScrollingDirection=Enum.ScrollingDirection.Y
listing.Parent=panel
local list=Instance.new("UIListLayout")
list.Padding=UDim.new(0,5)
list.SortOrder=Enum.SortOrder.LayoutOrder
list.Parent=listing
list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	listing.CanvasSize=UDim2.fromOffset(0,list.AbsoluteContentSize.Y+4)
end)
local all=Ui.button(panel,18,76,104,39,"",{size=15,id="collection.all",
	source=UITheme.Template("24. Коллекция лома", "Кнопка: Все", "Поверхность")})
local trophies=Ui.button(panel,127,76,114,39,"",{size=15,id="collection.trophies"})
local rows={}
local selected="common"
local counts={}
local capacity=10
local trophyOnly=false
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
	local found,trophyCount=0,0
	for _,id in ScrapData.Order do
		local data=ScrapData.Types[id]
		local owned=(counts[id] or 0)>0
		if owned then found+=1; if data.unique then trophyCount+=1 end end
		local row=rows[id]
		row.button.Visible=not trophyOnly or data.unique
		row.caption.Text=I18n.t(if data.unique and not owned then "scrap.unknownRelic" else "scrap.name."..id)
		row.caption.TextColor3=if owned then Ui.ink else Ui.muted
		row.tag.Text=I18n.t("scrap.rarity."..data.rarity)
		row.tag.TextColor3=data.color
		row.mark.BackgroundColor3=if selected==id then Ui.amber else data.color
		row.check.Text=if owned then "✓" else "·"
	end
	heading.Text=I18n.t("scrap.collection")
	claim.Text=I18n.t(if awarded then "archive.claimed" elseif found==#ScrapData.Order then "archive.claim" else "archive.prize")
	claim.Active=ready and not awarded and found==#ScrapData.Order
	claim.Interactable=claim.Active
	progress.Text=if trophyOnly then I18n.t("scrap.trophyCounter",trophyCount,#ScrapData.Trophies)
		else I18n.t("scrap.progress",found,#ScrapData.Order)
	all.Text=I18n.t("scrap.all")
	trophies.Text=I18n.t("scrap.trophies")
	all.BackgroundColor3=if trophyOnly then Ui.inset else Ui.amber
	trophies.BackgroundColor3=if trophyOnly then Ui.amber else Ui.inset
	all.TextColor3=if trophyOnly then Ui.ink else Ui.amberInk
	trophies.TextColor3=if trophyOnly then Ui.amberInk else Ui.ink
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

for index,id in ScrapData.Order do
	local row=Ui.button(listing,0,0,100,49,"",{id="collection.item." .. id})
	row.Size=UDim2.new(1,-10,0,49)
	row.LayoutOrder=index
	local mark=Ui.frame(row,7,9,3,33)
	local label=Ui.label(row,16,2,172,26,"",{heading=true,size=15})
	label.Size=UDim2.new(1,-44,0,26)
	local tag=Ui.label(row,16,26,172,17,"",{size=13})
	tag.Size=UDim2.new(1,-44,0,17)
	local check=Ui.label(row,0,8,26,31,"",{size=20,center=true,color=Ui.amber})
	check.Position=UDim2.new(1,-28,0,8)
	rows[id]={button=row,caption=label,tag=tag,check=check,mark=mark}
	row.Activated:Connect(function()
		selected=id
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

local scale=Instance.new("UIScale")
scale.Parent=panel
local function place(element,x,y,width,height)
	element.Position=UDim2.fromOffset(x,y)
	element.Size=UDim2.fromOffset(width,height)
end
layout=function()
	local compact=screenSize.X<535 and screenSize.Y>=400
	local width,height=if compact then 344 else 624,if compact then 618 else 552
	panel.Size=UDim2.fromOffset(width,height)
	scale.Scale=math.clamp(math.min((screenSize.X-18)/width,(screenSize.Y-16)/height),.01,1)
	heading.Size=UDim2.fromOffset(width-74,36)
	place(claim,18,height-51,width-36,42)
	if compact then
		place(listing,17,124,310,181)
		place(details,16,316,312,237)
		place(view,9,11,126,126)
		place(obscured,9,19,126,105)
		place(rarity,141,12,163,23)
		place(title,141,39,161,53)
		place(description,13,157,285,67)
		place(yield,141,97,163,20)
		place(note,141,119,163,23)
	else
		place(listing,18,124,222,364)
		place(details,251,123,355,365)
		place(view,14,12,326,177)
		place(obscured,10,26,326,119)
		place(rarity,17,192,321,24)
		place(title,17,215,321,38)
		place(description,17,257,321,48)
		place(yield,17,312,321,22)
		place(note,17,335,321,22)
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
	if ScrapData.Types[id] then
		selected=id
		trophyOnly=ScrapData.Types[id].unique
		listing.CanvasPosition=Vector2.zero
	end
	UiSession.show("collection")
end

function Collection.toggle()
	UiSession.toggle("collection")
end
UiSession.Changed:Connect(function()
	if UiSession.modal=="collection" then refresh() end
end)
I18n.Changed:Connect(refresh)
refresh()
return Collection
