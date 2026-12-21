local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UserInputService=game:GetService("UserInputService")
local Marketplace=game:GetService("MarketplaceService")
local player=game:GetService("Players").LocalPlayer
local Catalog=require(ReplicatedStorage.Shared:WaitForChild("PassCatalog"))
local TreeData=require(ReplicatedStorage.Shared:WaitForChild("TreeData"))
local remotes=ReplicatedStorage:WaitForChild("Remotes")
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))
local nodeSelected=Instance.new("BindableEvent")

local colors=UITheme.Colors
local gui=Ui.screen("Research",43)
local box=Ui.modal(gui,"upgrades",1160,800,true,320)
local boxScale=box:FindFirstChildOfClass("UIScale")
local title=Ui.label(box,18,9,240,32,"",{heading=true,size=24})
title.Size=UDim2.new(1,-72,0,32)
local research=UITheme.Template("21. Исследования")
local wallet=Ui.plate(box,14,46,142,28,research["Баланс 2 450"])
local balance=Ui.label(wallet,8,2,126,24,"",{size=14,color=Ui.amber})
local canvasSize=Vector2.new(1720,1720)
local centerPoint=canvasSize/2
local viewport=Ui.frame(box,14,80,100,100,colors.Track)
viewport.Name="ResearchMap"
viewport.Active=true
viewport.ClipsDescendants=true
Ui.corner(viewport,8)
Ui.outline(viewport)
local grid=Ui.frame(viewport,0,0,canvasSize.X,canvasSize.Y,colors.Track)
grid.Name="ResearchCanvas"
grid.Active=true
for x=16,canvasSize.X-10,46 do
	for y=16,canvasSize.Y-10,46 do
		Ui.frame(grid,x,y,2,2,colors.Steel).BackgroundTransparency=.6
	end
end

local center=Ui.button(box,0,39,116,24,"",{size=13})
center.Position=UDim2.new(1,-130,0,49)
UITheme.RegisterElement("upgrades.center",center)
local offset=Vector2.zero
local function setOffset(position)
	local size=viewport.AbsoluteSize/boxScale.Scale
	local overflow=canvasSize-size
	offset=Vector2.new(
		if overflow.X<0 then -overflow.X/2 else math.clamp(position.X,-overflow.X,0),
		if overflow.Y<0 then -overflow.Y/2 else math.clamp(position.Y,-overflow.Y,0))
	grid.Position=UDim2.fromOffset(offset.X,offset.Y)
end
local function centerTree()
	setOffset(viewport.AbsoluteSize/(2*boxScale.Scale)-centerPoint)
end
center.Activated:Connect(centerTree)
viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() setOffset(offset) end)

local dragInput,dragOrigin,dragOffset
local dragged=false
local inputTypes=Enum.UserInputType
local function beginDrag(input)
	local kind=input.UserInputType
	if dragInput or UiSession.modal~="upgrades" then return end
	if kind~=inputTypes.MouseButton1 and kind~=inputTypes.MouseButton2 and kind~=inputTypes.Touch then return end
	dragInput=input
	dragOrigin=Vector2.new(input.Position.X,input.Position.Y)
	dragOffset=offset
	dragged=false
end
viewport.InputBegan:Connect(beginDrag)
grid.InputBegan:Connect(beginDrag)
UserInputService.InputChanged:Connect(function(input)
	if not dragInput then return end
	if dragInput.UserInputType==inputTypes.Touch then
		if input~=dragInput then return end
	elseif input.UserInputType~=inputTypes.MouseMovement then return end
	local delta=Vector2.new(input.Position.X,input.Position.Y)-dragOrigin
	if not dragged and delta.Magnitude<5 then return end
	dragged=true
	setOffset(dragOffset+delta/boxScale.Scale)
end)
UserInputService.InputEnded:Connect(function(input)
	if not dragInput then return end
	local kind=dragInput.UserInputType
	if input==dragInput or (kind~=inputTypes.Touch and input.UserInputType==kind) then
		dragInput=nil
	end
end)

local source=research["Детали улучшения"]
local footer=Ui.plate(box,14,0,100,76,source)
footer.Name="ResearchDetails"
local selectedName=Ui.label(footer,14,9,200,25,"",{heading=true,size=19})
local detailIcon,detailBranch
local detail=Ui.label(footer,14,36,200,31,"",{size=14,color=Ui.ink})
detail.TextWrapped=true
detail.TextYAlignment=Enum.TextYAlignment.Top
local level=Ui.label(footer,14,0,200,21,"",{size=14,color=Ui.amber})
local fill,track=Ui.bar(footer,14,0,200,9)
local action=Ui.button(footer,14,0,166,37,"",{skin="orange",size=15,enabled=false,
	source=source["Кнопка: Изучить 310"]["Поверхность"],striped=false})
UITheme.RegisterElement("upgrades.buy",action)
local function layout()
	local narrow=box.Size.X.Offset<600
	footer.Position=if narrow then UDim2.new(0,14,1,-138) else UDim2.new(1,-270,0,80)
	footer.Size=if narrow then UDim2.new(1,-28,0,126) else UDim2.new(0,256,1,-92)
	viewport.Size=if narrow then UDim2.new(1,-28,1,-228) else UDim2.new(1,-296,1,-92)
	detail.Size=UDim2.new(detail.Size.X.Scale,detail.Size.X.Offset,0,if narrow then 33 else 62)
	level.Position=UDim2.fromOffset(14,if narrow then 68 else 105)
	track.Position=UDim2.fromOffset(14,if narrow then 93 else 132)
	track.Size=if narrow then UDim2.new(.5,-23,0,8) else UDim2.new(1,-28,0,9)
	action.Position=if narrow then UDim2.new(.5,0,1,-45) else UDim2.new(0,14,1,-51)
	action.Size=if narrow then UDim2.new(.5,-14,0,36) else UDim2.new(1,-28,0,37)
end
box:GetPropertyChangedSignal("Size"):Connect(layout)
layout()
local unlocked=Instance.new("UIStroke")
unlocked.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
unlocked.Color=colors.Mint
unlocked.Thickness=2
unlocked.Parent=action

local locations={root=centerPoint}
for _,node in TreeData.Nodes do
	if node.branch then
		local theta=(node.direction-1)*2*math.pi/#TreeData.Branches-math.pi/2
		locations[node.id]=centerPoint+Vector2.new(math.cos(theta),math.sin(theta))*(192+98*(node.level-1))
	end
end

local views,connections={},{}
for _,node in TreeData.Nodes do
	if node.parent then
		local from,to=locations[node.parent],locations[node.id]
		local midpoint=(from+to)/2
		local line=Ui.frame(grid,midpoint.X,midpoint.Y,(to-from).Magnitude,3,colors.Metal)
		line.AnchorPoint=Vector2.new(.5,.5)
		line.Rotation=math.deg(math.atan2(to.Y-from.Y,to.X-from.X))
		connections[node.id]=line
	end
end

-- Three rotated plates make an actual six-sided outline with native, readable text over it.
local function hex(parent,size,color)
	local plates={}
	for i=0,2 do
		local face=Ui.frame(parent,42,36,size*math.sqrt(3)/2,size/2,color)
		face.AnchorPoint=Vector2.new(.5,.5)
		face.Rotation=i*60+90
		table.insert(plates,face)
	end
	return plates
end

local locked=colors.Steel
local ownedColor=colors.Mint
local selected
local data
local function textFor(node)
	local name=if node.id=="root" then I18n.t("research.root") else I18n.t("branch."..node.branch.id)
	if node.id=="root" then return name end
	return name.." "..node.level
end

local function refresh()
	title.Text=I18n.t("research.title")
	center.Text=I18n.t("research.center")
	local coins=if data then math.floor(data.coins) else 0
	local owned=if data then data.purchased else {root=true}
	local dronePass=player:GetAttribute("ResearchDrone")==true
	local frontier=data and data.campaign and data.campaign.frontier
	if selected and not TreeData.visible(selected,owned) then selected=nil end
	balance.Text=I18n.t("money").."  "..coins
	for _,view in views do
		local node=view.node
		local bought=TreeData.owns(node.id,owned,dronePass)
		local visible=TreeData.visible(node,owned)
		view.button.Visible=visible
		if connections[node.id] then connections[node.id].Visible=visible end
		local open=node.parent and TreeData.owns(node.parent,owned,dronePass) and TreeData.available(node,frontier,owned)
		local focused=selected==node
		local edge=if focused then Ui.ink elseif bought then ownedColor elseif open then view.accent else locked
		local fill=if bought or open then colors.Metal else colors.Inset
		for _,p in view.border do p.BackgroundColor3=edge end
		for _,p in view.fill do p.BackgroundColor3=fill end
		if connections[node.id] then connections[node.id].BackgroundColor3=if bought then ownedColor elseif open then view.accent else locked end
		view.name.Text=if node.branch then tostring(node.level) else textFor(node)
		view.name.TextColor3=if bought then ownedColor else view.accent
		view.price.Text=if bought then "✓" elseif node.id=="drone1" then "R$" elseif open then tostring(node.cost) else ""
	end
	local node=selected
	selectedName.Text=if node then textFor(node) else I18n.t("research.choose")
	local branch=node and node.branch
	if branch~=detailBranch then
		detailBranch=branch
		if detailIcon then detailIcon:Destroy(); detailIcon=nil end
		if branch then
			detailIcon=UITheme.BranchIcon(footer,branch.id,views[node.id].accent)
			detailIcon.AnchorPoint=Vector2.zero
			detailIcon.Position=UDim2.fromOffset(14,12)
		end
	end
	local textInset=if branch then 64 else 14
	selectedName.Position=UDim2.fromOffset(textInset,9)
	selectedName.Size=UDim2.new(1,-textInset-14,0,25)
	detail.Position=UDim2.fromOffset(textInset,36)
	detail.Size=UDim2.new(1,-textInset-14,0,detail.Size.Y.Offset)
	level.Visible=branch~=nil
	track.Visible=level.Visible
	local canBuy=false
	if branch then
		local maxLevel=branch.levels or 6
		local purchased=0
		for i=1,maxLevel do
			if TreeData.owns(branch.id..i,owned,dronePass) then purchased+=1 end
		end
		level.Text=string.format("%d / %d",purchased,maxLevel)
		fill.Size=UDim2.fromScale(purchased/maxLevel,1)
		local effects={}
		if node.overload then
			table.insert(effects,I18n.t("effect.overload",node.overload.rate*100,node.overload.limit))
		end
		for stat,value in node.effect do
			table.insert(effects,I18n.t("research.effect."..stat,if stat=="radius" then value else value*100))
		end
		detail.Text=table.concat(effects," · ")
		local bought=TreeData.owns(node.id,owned,dronePass)
		local available=TreeData.available(node,frontier,owned)
		local parentOwned=TreeData.owns(node.parent,owned,dronePass)
		canBuy=not bought and (if node.id=="drone1" then Catalog.ResearchDroneId>0
			and workspace:GetAttribute("StoreEnabled")==true and player:GetAttribute("StoreReady")==true
			else available and parentOwned and coins>=node.cost)
		action.Text=if bought then I18n.t("upgrade.owned")
			elseif node.id=="drone1" then I18n.t(if Catalog.ResearchDroneId>0 then "research.dronePass" else "premium.off")
			elseif not available then I18n.t(TreeData.lockReason(node,owned))
			elseif not parentOwned then I18n.t("upgrade.locked")
			elseif coins<node.cost then I18n.t("upgrade.poor",node.cost)
			else I18n.t("research.study",node.cost)
	else
		detail.Text=I18n.t(if node then "research.hint" else "research.drag")
		action.Text=if node then I18n.t("upgrade.owned") else I18n.t("research.choose")
	end
	action.Visible=node~=nil
	unlocked.Enabled=node~=nil and TreeData.owns(node.id,owned,dronePass)
	action.Interactable=canBuy==true
	action.Selectable=canBuy==true
end

for _,node in TreeData.Nodes do
	local point=locations[node.id]
	local button=Instance.new("TextButton")
	button.BackgroundTransparency=1
	button.AutoButtonColor=false
	button.Text=""
	button.Size=UDim2.fromOffset(84,74)
	button.Position=UDim2.fromOffset(point.X-42,point.Y-36)
	button.Name=node.id
	button.Selectable=true
	button.Parent=grid
	UITheme.RegisterElement("upgrades.node."..node.id,button)
	button.InputBegan:Connect(beginDrag)
	local surface=Ui.frame(button,0,0,84,74)
	surface.BackgroundTransparency=1
	Ui.press(button,surface)
	local view={
		node=node, button=button, surface=surface, border=hex(surface,83,locked), fill=hex(surface,77,Ui.dark),
		accent=if node.branch then Color3.fromHex(string.format("%06X",node.branch.accent)) else colors.Yellow,
		name=Ui.label(surface,5,if node.branch then 39 else 21,74,17,"",{center=true,heading=true,size=13}),
		price=Ui.label(surface,6,if node.branch then 54 else 40,72,15,"",{center=true,color=Ui.amber,size=12}),
	}
	if node.branch then UITheme.BranchIcon(surface,node.branch.id,view.accent) end
	views[node.id]=view
	button.Activated:Connect(function(input)
		if dragged and input and (input.UserInputType==inputTypes.MouseButton1 or input.UserInputType==inputTypes.Touch) then return end
		selected=node
		refresh()
		if node.id~="root" then nodeSelected:Fire() end
	end)
end
action.Activated:Connect(function()
	if not action.Interactable or not selected then return end
	if selected.id=="drone1" then
		Marketplace:PromptGamePassPurchase(player,Catalog.ResearchDroneId)
	else
		remotes.TreeRequest:FireServer(selected.id)
	end
end)
player:GetAttributeChangedSignal("ResearchDrone"):Connect(refresh)
player:GetAttributeChangedSignal("StoreReady"):Connect(refresh)
workspace:GetAttributeChangedSignal("StoreEnabled"):Connect(refresh)
remotes:WaitForChild("EconomyTick").OnClientEvent:Connect(function(balance)
	if not data or data.coins == balance then return end
	data.coins = balance
	if UiSession.modal == "upgrades" then refresh() end
end)
remotes.StateUpdate.OnClientEvent:Connect(function(state)
	local previous=data
	data=state
	if UiSession.modal~="upgrades" then return end
	refresh()
	if state.message=="message.bought" and previous and not previous.purchased[state.messageArg] then
		local view=views[state.messageArg]
		if view then Ui.flash(view.surface) end
		Ui.flash(action)
	end
end)
I18n.Changed:Connect(refresh)
UiSession.Changed:Connect(function()
	if UiSession.modal=="upgrades" then refresh() else
		dragInput=nil
		dragged=false
	end
end)
refresh()

local function open()
	if not UiSession.started then return end
	UiSession.show("upgrades")
	task.defer(centerTree)
	remotes.StateRequest:FireServer()
end

return {
	show=open,
	NodeSelected=nodeSelected.Event,
	toggle=function()
		if UiSession.modal=="upgrades" then UiSession.show(nil) else open() end
	end,
}
