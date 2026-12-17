local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UserInputService=game:GetService("UserInputService")
local Route=require(ReplicatedStorage.Shared:WaitForChild("CampaignData"))
local TreeData=require(ReplicatedStorage.Shared:WaitForChild("TreeData"))
local remotes=ReplicatedStorage:WaitForChild("Remotes")
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))
local nodeSelected=Instance.new("BindableEvent")

local colors=UITheme.Colors
local gui=Ui.screen("Research",43)
local box=Ui.modal(gui,"upgrades",1160,800,true)
local boxScale=box:FindFirstChildOfClass("UIScale")
local title=Ui.label(box,18,9,240,32,"",{heading=true,size=24})
title.Size=UDim2.new(1,-72,0,32)
local balance=Ui.label(box,18,48,128,20,"",{size=14,color=Ui.amber})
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

local footer=Ui.plate(box,14,0,100,76)
footer.Name="ResearchDetails"
local selectedName=Ui.label(footer,14,9,200,25,"",{heading=true,size=19})
local detail=Ui.label(footer,14,36,200,31,"",{size=14,color=Ui.ink})
detail.TextWrapped=true
detail.TextYAlignment=Enum.TextYAlignment.Top
local action=Ui.button(footer,0,0,166,35,"",{skin="orange",size=15,enabled=false})
action.AnchorPoint=Vector2.new(1,0)
UITheme.RegisterElement("upgrades.buy",action)
local function layout()
	local narrow=box.Size.X.Offset<560
	local height=if narrow then 97 else 76
	local buttonSpace=if narrow then 28 else 198
	footer.Position=UDim2.new(0,14,1,-height-12)
	footer.Size=UDim2.new(1,-28,0,height)
	viewport.Size=UDim2.new(1,-28,1,-height-104)
	selectedName.Size=UDim2.new(1,-buttonSpace,0,25)
	detail.Position=UDim2.fromOffset(14,32)
	detail.Size=UDim2.new(1,-buttonSpace,0,if narrow then 28 else 33)
	action.Position=UDim2.new(1,-12,0,if narrow then 62 else 20)
	action.Size=UDim2.fromOffset(166,if narrow then 28 else 35)
end
box:GetPropertyChangedSignal("Size"):Connect(layout)
layout()
local unlocked=Instance.new("UIStroke")
unlocked.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
unlocked.Color=colors.Mint
unlocked.Thickness=2
unlocked.Parent=action

local directions={"radius","cap","force","income","press","luck","impulse","drone"}
local branchNumber={}
for index,branch in directions do branchNumber[branch]=index end
local function rank(node)
	return tonumber(node.id:match("%d+$")) or 1
end
local locations={root=centerPoint}
for _,node in TreeData.Nodes do
	if node.id~="root" then
		local branch=node.id:gsub("%d+$","")
		local theta=(branchNumber[branch]-1)*math.pi/4-math.pi/2
		locations[node.id]=centerPoint+Vector2.new(math.cos(theta),math.sin(theta))*102*rank(node)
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

local accessible=colors.Yellow
local locked=colors.Steel
local ownedColor=colors.Mint
local selected
local data
local function textFor(node)
	local name=if node.id=="root" then I18n.t("research.root") else I18n.t("branch."..node.id:gsub("%d+$",""))
	if node.id=="root" then return name end
	return name.." "..rank(node)
end

local function refresh()
	title.Text=I18n.t("research.title")
	center.Text=I18n.t("research.center")
	local coins=if data then math.floor(data.coins) else 0
	local owned=if data then data.purchased else {root=true}
	local fraction=if data then (data.rocketBlocks or 0)/math.max(1,data.rocketTotal or 1) else 0
	local orbit=data and data.orbitCleared==true
	balance.Text=I18n.t("money").."  "..coins
	for _,view in views do
		local node=view.node
		local bought=owned[node.id]==true
		local open=node.parent and owned[node.parent]==true and TreeData.available(node,fraction,orbit,data and data.rocketTier,data and data.campaign and data.campaign.frontier)
		local focused=selected==node
		local edge=if focused then Ui.ink elseif bought then ownedColor elseif open then accessible else locked
		local fill=if bought or open then colors.Metal else colors.Inset
		for _,p in view.border do p.BackgroundColor3=edge end
		for _,p in view.fill do p.BackgroundColor3=fill end
		if connections[node.id] then connections[node.id].BackgroundColor3=if bought then ownedColor elseif open then accessible else locked end
		view.name.Text=if bought or open or node.afterOrbit then textFor(node) else "?"
		view.name.TextColor3=if bought then ownedColor elseif open then Ui.ink else Ui.muted
		view.price.Text=if bought then "✓" elseif open then tostring(node.cost) else ""
	end
	local node=selected
	selectedName.Text=if node then textFor(node) else I18n.t("research.choose")
	local canBuy=false
	if node and node.id~="root" then
		local stat,value=next(node.effect)
		if stat=="luck" then value*=100 elseif stat=="impulse" then value*=.15 end
		detail.Text=I18n.t(if node.id=="drone2" then "effect.drone.fast" else "effect."..stat,if stat=="income" then value*100 else value)
		local available=TreeData.available(node,fraction,orbit,data and data.rocketTier,data and data.campaign and data.campaign.frontier)
		canBuy=available and owned[node.parent] and not owned[node.id] and coins>=node.cost
		action.Text=if owned[node.id] then I18n.t("upgrade.owned")
			elseif not available and node.frontier then
				I18n.t("route.gate",I18n.t("flight."..Route.order[node.frontier-1]))
			elseif not available and node.afterOrbit then
				I18n.t(if orbit then "upgrade.expedition" else "upgrade.orbit",math.floor((node.expeditionAt or 0)*100+.5))
			elseif not available then I18n.t("upgrade.progress",math.floor((node.unlockAt or 0)*100+.5))
			elseif not owned[node.parent] then I18n.t("upgrade.locked")
			elseif coins<node.cost then I18n.t("upgrade.poor",node.cost)
			else I18n.t("upgrade.buy",node.cost)
	else
		detail.Text=I18n.t(if node then "research.hint" else "research.drag")
		action.Text=if node then I18n.t("upgrade.owned") else I18n.t("research.choose")
	end
	action.Visible=node~=nil
	unlocked.Enabled=node~=nil and owned[node.id]==true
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
		node=node, surface=surface, border=hex(surface,83,locked), fill=hex(surface,77,Ui.dark),
		name=Ui.label(surface,5,21,74,20,"",{center=true,heading=true,size=13}),
		price=Ui.label(surface,6,40,72,17,"",{center=true,color=Ui.amber,size=12}),
	}
	views[node.id]=view
	button.Activated:Connect(function(input)
		if dragged and input and (input.UserInputType==inputTypes.MouseButton1 or input.UserInputType==inputTypes.Touch) then return end
		selected=node
		refresh()
		if node.id~="root" then nodeSelected:Fire() end
	end)
end
action.Activated:Connect(function()
	if action.Interactable and selected then remotes.TreeRequest:FireServer(selected.id) end
end)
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
