local ReplicatedStorage=game:GetService("ReplicatedStorage")
local player=game:GetService("Players").LocalPlayer
local TreeData=require(ReplicatedStorage.Shared:WaitForChild("TreeData"))
local remotes=ReplicatedStorage:WaitForChild("Remotes")
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))

local nodeSelected=Instance.new("BindableEvent")
local colors=UITheme.Colors
local cyan=Color3.fromRGB(71,208,226)
local gui=Ui.screen("Research",43)
local box=Ui.modal(gui,"upgrades",900,514,true,465)
local title=Ui.modalTitle(box,"research",150)
local source=UITheme.Template("21. Исследования")
local wallet=Ui.plate(box,0,10,102,25,source["Баланс 2 450"])
wallet.Position=UDim2.new(1,-150,0,10)
UITheme.CreateIcon(wallet,"coin",18,UDim2.fromOffset(14,12),Ui.amber)
local balance=Ui.label(wallet,24,0,74,25,"",{center=true,heading=true,color=Ui.amber})

local map=Ui.frame(box,14,53,0,0,colors.Inset)
map.Name="ResearchMap"
map.ClipsDescendants=true
Ui.corner(map,8)
Ui.outline(map)
local legend=Ui.label(map,10,4,0,22,"",{size=12})
legend.Size=UDim2.new(1,-20,0,22)
legend.RichText=true
local board=Ui.frame(map,0,0,606,418)
board.Name="BranchGraph"
board.BackgroundTransparency=1
board.AnchorPoint=Vector2.new(.5,.5)
board.Position=UDim2.new(.5,0,.5,11)
local scale=Instance.new("UIScale")
scale.Parent=board
local function fitBoard()
	local ratio=box:FindFirstChildOfClass("UIScale").Scale
	local size=map.AbsoluteSize/ratio
	scale.Scale=math.max(.01,math.min(size.X/board.Size.X.Offset,(size.Y-25)/board.Size.Y.Offset))
end
map:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitBoard)

local detailSource=source["Детали улучшения"]
local details=Ui.plate(box,0,0,0,0,detailSource)
details.Name="ResearchDetails"
details.InnerRim.UIStroke.Color=cyan
local badge=Ui.plate(details,10,12,100,23)
badge.InnerRim.UIStroke.Color=cyan
local badgeText=Ui.label(badge,4,1,92,21,"",{size=12,center=true,heading=true,color=cyan})
local name=Ui.label(details,10,88,0,45,"",{size=21,center=true,heading=true})
local effectPlate=Ui.plate(details,10,140,0,70)
effectPlate.InnerRim.UIStroke.Color=Ui.amber
local effect=Ui.label(effectPlate,8,4,0,62,"",{size=14})
effect.Size=UDim2.new(1,-16,1,-8)
effect.TextWrapped=true
local requirement=Ui.label(details,10,217,0,37,"",{size=13,color=colors.Mint,center=true})
local back=Ui.button(details,10,0,29,25,"<",{id="upgrades.previousTier"})
local nextTier=Ui.button(details,0,0,29,25,">",{id="upgrades.nextTier"})
local progress=Ui.label(details,40,0,0,25,"",{size=13,center=true})
local fill,track=Ui.bar(details,10,0,0,8)
fill.BackgroundColor3=Ui.amber
local action=Ui.button(details,10,0,0,40,"",{skin="orange",size=17,striped=false,
	source=detailSource["Кнопка: Изучить 310"]["Поверхность"],id="upgrades.buy"})

UITheme.ButtonIcon(action,"coin")
local previewIcon
local function layout()
	local narrow=box.Size.X.Offset<590
	if narrow then
		map.Size=UDim2.new(1,-28,1,-242)
		details.Position=UDim2.new(0,14,1,-180)
		details.Size=UDim2.new(1,-28,0,168)
	else
		map.Size=UDim2.new(1,-278,1,-65)
		details.Position=UDim2.new(1,-254,0,53)
		details.Size=UDim2.new(0,240,1,-65)
	end
	badge.Position=if narrow then UDim2.fromOffset(10,9) else UDim2.new(.5,-50,0,13)
	name.Position=if narrow then UDim2.fromOffset(54,34) else UDim2.fromOffset(10,88)
	name.Size=if narrow then UDim2.new(1,-64,0,31) else UDim2.new(1,-20,0,45)
	name.TextXAlignment=if narrow then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	effectPlate.Position=UDim2.fromOffset(10,if narrow then 67 else 139)
	effectPlate.Size=UDim2.new(1,-20,0,if narrow then 31 else 69)
	requirement.Position=if narrow then UDim2.new(.5,0,0,5) else UDim2.fromOffset(10,213)
	requirement.Size=if narrow then UDim2.new(.5,-10,0,29) else UDim2.new(1,-20,0,43)
	back.Position=UDim2.new(0,10,1,if narrow then -65 else -91)
	nextTier.Position=if narrow then UDim2.new(.5,-29,1,-65) else UDim2.new(1,-39,1,-91)
	progress.Position=UDim2.new(0,41,1,if narrow then -65 else -91)
	progress.Size=if narrow then UDim2.new(.5,-72,0,25) else UDim2.new(1,-82,0,25)
	track.Position=UDim2.new(0,10,1,if narrow then -32 else -60)
	track.Size=if narrow then UDim2.new(.5,-18,0,8) else UDim2.new(1,-20,0,8)
	action.Position=if narrow then UDim2.new(.5,5,1,-55) else UDim2.new(0,10,1,-48)
	action.Size=if narrow then UDim2.new(.5,-15,0,43) else UDim2.new(1,-20,0,37)
	if previewIcon then
		previewIcon.AnchorPoint=if narrow then Vector2.zero else Vector2.new(.5,0)
		previewIcon.Position=if narrow then UDim2.fromOffset(10,29) else UDim2.new(.5,0,0,44)
	end
end
box:GetPropertyChangedSignal("Size"):Connect(layout)
layout()

local points={
	quantum=Vector2.new(193,30), overload=Vector2.new(303,30),
	dismantle=Vector2.new(138,114), impulse=Vector2.new(248,114),
	radius=Vector2.new(358,114), movement=Vector2.new(468,114),
	smelting=Vector2.new(83,198), luck=Vector2.new(193,198),
	root=Vector2.new(303,198), force=Vector2.new(413,198),
	income=Vector2.new(138,282), press=Vector2.new(248,282),
	cap=Vector2.new(358,282), drone=Vector2.new(468,282),
	thermal=Vector2.new(83,366), pressEngineering=Vector2.new(193,366),
	automation=Vector2.new(303,366), navigation=Vector2.new(413,366), swarm=Vector2.new(523,366),
}
local views={}
local data
local selectedId="root"
local tier=1
local refresh

local function hex(parent,size,color)
	local plates={}
	for i=0,2 do
		local plate=Ui.frame(parent,35,27,size*math.sqrt(3)/2,size/2,color)
		plate.AnchorPoint=Vector2.new(.5,.5)
		plate.Rotation=i*60+90
		table.insert(plates,plate)
	end
	return plates
end

local function choose(id)
	selectedId=id
	tier=if id=="root" then 1 else views[id].nextTier
	refresh()
	if id~="root" then nodeSelected:Fire() end
end

local function addView(id,branch)
	local point=points[id]
	local button=Instance.new("TextButton")
	button.Name=id
	button.Size=UDim2.fromOffset(70,76)
	button.Position=UDim2.fromOffset(point.X-35,point.Y-27)
	button.BackgroundTransparency=1
	button.AutoButtonColor=false
	button.Text=""
	button.Parent=board
	UITheme.RegisterElement("upgrades.node."..(if branch then id.."1" else id),button)
	button.ZIndex=2
	local surface=Ui.frame(button,0,0,70,76)
	surface.BackgroundTransparency=1
	Ui.press(button,surface)
	local accent=if branch then Color3.fromHex(string.format("%06X",branch.accent)) else Ui.amber
	local view={branch=branch,button=button,surface=surface,accent=accent,lines={},
		border=hex(surface,54,Ui.line),face=hex(surface,50,colors.Track)}
	local icon=UITheme.BranchIcon(surface,if branch then id else "magnet",accent)
	icon.ZIndex=view.face[1].ZIndex+5
	icon.Position=UDim2.new(.5,0,0,7)
	icon.BackgroundTransparency=1
	icon:FindFirstChildOfClass("UIStroke"):Destroy()
	view.label=Ui.label(surface,-14,49,98,25,"",{heading=true,size=13,center=true})
	view.label.TextWrapped=true
	view.rank=Ui.label(surface,48,0,34,14,"",{heading=true,size=11,center=true,color=Ui.amber})
	view.label.ZIndex=icon.ZIndex
	view.rank.ZIndex=icon.ZIndex
	views[id]=view
	button.Activated:Connect(function() choose(id) end)
	local needed=TreeData.Requirements[id]
	if not branch then return end
	for _,parentId in needed or {"root"} do
		local from=points[parentId]
		local midpoint=(from+point)/2
		local delta=point-from
		local line=Ui.frame(board,midpoint.X,midpoint.Y,delta.Magnitude,2,Ui.line)
		line.AnchorPoint=Vector2.new(.5,.5)
		line.Rotation=math.deg(math.atan2(delta.Y,delta.X))
		table.insert(view.lines,line)
	end
end

addView("root")
for _,branch in TreeData.Branches do addView(branch.id,branch) end

local function selectedNode()
	return TreeData.ById[if selectedId=="root" then "root" else selectedId..tier]
end

refresh=function()
	title.Text=I18n.t("research.title")
	legend.Text=I18n.t("research.legend")
	local owned=if data then data.purchased else {root=true}
	local coins=if data then math.floor(data.coins) else 0
	local pass=player:GetAttribute("ResearchDrone")==true
	local frontier=data and data.campaign and data.campaign.frontier
	balance.Text=tostring(coins)
	for id,view in views do
		local branch=view.branch
		local maxRank=if branch then branch.levels or 6 else 0
		local count=0
		local nextRank
		local previouslyPurchased=false
		for rank=1,maxRank do
			local nodeId=id..rank
			previouslyPurchased=previouslyPurchased or owned[nodeId]==true
			if TreeData.owns(nodeId,owned,pass) then count+=1
			elseif not nextRank then nextRank=rank end
		end
		view.nextTier=nextRank or math.max(1,maxRank)
		view.count=count
		local node=if branch then TreeData.ById[id..view.nextTier] else TreeData.ById.root
		local visible=TreeData.visible(node,frontier,owned,pass) or previouslyPurchased
		view.button.Visible=visible
		if not visible and selectedId==id then selectedId,tier="root",1 end
		local available=TreeData.available(node,frontier,owned,pass)
		local stateColor=if id=="root" or count>0 then Ui.amber elseif available then colors.Mint else colors.Steel
		local edge=if selectedId==id then cyan else stateColor
		for _,part in view.border do part.BackgroundColor3=edge end
		for _,part in view.face do part.BackgroundColor3=colors.Track:Lerp(edge,.09) end
		for _,line in view.lines do
			line.Visible=visible
			line.BackgroundColor3=stateColor
			line.BackgroundTransparency=if available or count>0 then .2 else .65
		end
		view.label.Text=I18n.t(if branch then "branch."..id else "research.root")
		view.rank.Text=if branch then string.format("%d/%d",count,maxRank) else ""
	end

	local node=selectedNode()
	local view=views[selectedId]
	local branch=node.branch
	name.Text=view.label.Text
	if not previewIcon or previewIcon:GetAttribute("Branch")~=selectedId then
		if previewIcon then previewIcon:Destroy() end
		previewIcon=UITheme.BranchIcon(details,if branch then selectedId else "magnet",view.accent)
		previewIcon:SetAttribute("Branch",selectedId)
		layout()
	end
	badge.Visible=branch~=nil
	back.Visible=badge.Visible
	nextTier.Visible=badge.Visible
	track.Visible=badge.Visible
	progress.Visible=badge.Visible
	action.Visible=badge.Visible
	requirement.Text=""
	if not branch then
		effect.Text=I18n.t("research.hint")
		return
	end

	local maxRank=branch.levels or 6
	badgeText.Text=I18n.t("research.rank",tier)
	progress.Text=string.format("%d / %d",view.count,maxRank)
	fill.Size=UDim2.fromScale(view.count/maxRank,1)
	back.Interactable=tier>1
	back.Selectable=back.Interactable
	nextTier.Interactable=tier<maxRank
	nextTier.Selectable=nextTier.Interactable

	local effects={}
	if node.overload then table.insert(effects,I18n.t("effect.overload",node.overload.rate*100,node.overload.limit)) end
	for stat,value in node.effect do
		table.insert(effects,I18n.t("research.effect."..stat,if stat=="radius" then value else value*100))
	end
	effect.Text=table.concat(effects," · ")
	local needed=TreeData.Requirements[selectedId]
	if needed then
		local labels={}
		for _,id in needed do
			local count=(if TreeData.owns(id.."1",owned,pass) then 1 else 0)+(if owned[id.."2"] then 1 else 0)
			table.insert(labels,I18n.t("branch."..id).." "..count.."/2")
		end
		requirement.Text=table.concat(labels,"   ")
	end
	local bought=TreeData.owns(node.id,owned,pass)
	local available=TreeData.available(node,frontier,owned,pass)
	local parentOwned=TreeData.owns(node.parent,owned,pass)
	local canBuy=not bought and available and parentOwned and coins>=node.cost
	action.Text=if bought then I18n.t("upgrade.owned")
		elseif not available then I18n.t(TreeData.lockReason(node,frontier,owned,pass))
		elseif not parentOwned then I18n.t("upgrade.locked")
		elseif coins<node.cost then I18n.t("upgrade.poor",node.cost)
		else I18n.t("research.study",node.cost)
	action.Interactable=canBuy
	action.Selectable=canBuy
end

back.Activated:Connect(function() tier-=1; refresh() end)
nextTier.Activated:Connect(function() tier+=1; refresh() end)
action.Activated:Connect(function()
	if not action.Visible or not action.Interactable then return end
	remotes.TreeRequest:FireServer(selectedNode().id)
end)
player:GetAttributeChangedSignal("ResearchDrone"):Connect(refresh)
remotes:WaitForChild("EconomyTick").OnClientEvent:Connect(function(coins)
	if not data or data.coins==coins then return end
	data.coins=coins
	if UiSession.modal=="upgrades" then refresh() end
end)
remotes.StateUpdate.OnClientEvent:Connect(function(state)
	local previous=data
	data=state
	if UiSession.modal~="upgrades" then return end
	if previous and selectedId~="root" then
		local node=selectedNode()
		if state.purchased[node.id] and not previous.purchased[node.id] then
			tier=math.min(tier+1,node.branch.levels or 6)
		end
	end
	refresh()
	if state.message=="message.bought" and previous and not previous.purchased[state.messageArg] then
		local node=TreeData.ById[state.messageArg]
		if node and node.branch then Ui.flash(views[node.branch.id].surface) end
		Ui.flash(action)
	end
end)
I18n.Changed:Connect(refresh)
UiSession.Changed:Connect(function() if UiSession.modal=="upgrades" then refresh() end end)
refresh()

local function open()
	if not UiSession.started then return end
	if data and not data.researchBought then selectedId,tier="cap",1
	elseif selectedId~="root" then
		refresh()
		tier=views[selectedId].nextTier
	end
	UiSession.show("upgrades")
	remotes.StateRequest:FireServer()
end

return {
	show=open,
	NodeSelected=nodeSelected.Event,
	toggle=function()
		if UiSession.modal=="upgrades" then UiSession.show(nil) else open() end
	end,
}
