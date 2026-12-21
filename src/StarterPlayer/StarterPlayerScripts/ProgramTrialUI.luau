local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UserInputService=game:GetService("UserInputService")
local Shared=ReplicatedStorage:WaitForChild("Shared")
local Rules=require(Shared:WaitForChild("ProgramTrialRules"))
local RocketProgress=require(Shared:WaitForChild("RocketProgress"))
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local remote=ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProgramTrial")

local screen=Ui.screen("ProgramTrials",52)
local box=Ui.modal(screen,"programTrial",438,311)
local title=Ui.label(box,19,10,360,36,"",{heading=true,size=24})
local detail=Ui.label(box,20,66,398,32,"",{size=14,center=true})
detail.TextWrapped=true
local status=Ui.label(box,20,211,398,27,"",{size=16,color=Ui.amber,center=true})
local progress, progressTrack=Ui.bar(box,81,48,276,9)
local engine=Ui.plate(box,122,103,194,106)
local function dialMark(radius, angle, width, height, color)
	local radians=math.rad(angle)
	local mark=Ui.frame(engine,97+radius*math.cos(radians),93+radius*math.sin(radians),width,height,color)
	mark.AnchorPoint=Vector2.new(.5,.5)
	mark.Rotation=angle+90
	return mark
end
for step=0,36 do
	local fraction=step/36
	local angle=180+180*fraction
	local inZone=fraction>=Rules.Engine.low and fraction<=Rules.Engine.high
	dialMark(80,angle,9,3,if inZone then UITheme.Colors.Mint else Ui.line)
	if step%6==0 then dialMark(69,angle,2,9,Ui.ink) end
end
local pivot=Ui.frame(engine,97,93,0,0,Ui.dark)
local needle=Ui.frame(pivot,0,0,69,4,Ui.amber)
needle.AnchorPoint=Vector2.new(0,.5)
Ui.corner(needle,2)
local hub=Ui.frame(engine,97,93,13,13,UITheme.Colors.Metal)
hub.AnchorPoint=Vector2.new(.5,.5)
Ui.corner(hub,7)
Ui.outline(hub)
local pump=Ui.button(box,55,247,328,47,"",{size=20,skin="orange",id="programTrial.pump",
	source=UITheme.Template("9. Испытание двигателя", "Кнопка: Подкачать", "Поверхность"),striped=false})

local slots=Ui.plate(box,16,112,406,81,UITheme.Template("10. Стыковка моста","Зона выравнивания"))
local cells={}
for index=1,Rules.BridgeSlots do
	local cell=Ui.plate(slots,6+(index-1)*44,20,39,41)
	Ui.outline(cell)
	local target=Ui.frame(cell,9,10,21,21)
	target.BackgroundTransparency=1
	Ui.corner(target,11)
	Ui.outline(target,UITheme.Colors.Mint)
	local marker=Ui.frame(cell,14,15,11,11,Ui.amber)
	Ui.corner(marker,6)
	cells[index]={marker=marker,target=target}
end
local left=Ui.button(box,20,247,55,47,"<",{size=27,heading=true,id="programTrial.left"})
local right=Ui.button(box,363,247,55,47,">",{size=27,heading=true,id="programTrial.right"})
local lock=Ui.button(box,84,247,270,47,"",{size=18,skin="orange",id="programTrial.lock",striped=false,
	source=UITheme.Template("10. Стыковка моста","Кнопка: Стыковать","Поверхность")})

local order=Ui.plate(box,111,113,216,54,UITheme.Template("11. Питание кабины","Счётчик 2/4"))
local colors={
	Color3.fromRGB(216,112,102),Color3.fromRGB(234,174,75),
	Color3.fromRGB(66,196,124),Color3.fromRGB(75,151,234),
}
local sequence={}
for index=1,4 do
	sequence[index]=Ui.label(order,8+(index-1)*51,3,47,45,"",{size=24,heading=true,center=true})
end
local reveal=Ui.button(box,97,173,244,34,"",{size=16,heading=true,id="programTrial.reveal"})
local panels={}
for index=1,4 do
	panels[index]=Ui.button(box,20+(index-1)*101,245,91,49,tostring(index),{size=26,background=colors[index],id="programTrial.panel." .. index})
	panels[index].TextColor3=Ui.amberInk
end

local state
local visibleIndex
local function send(action,value)
	if state and UiSession.modal=="programTrial" then
		remote:FireServer(action,state.index,value)
	end
end

pump.Activated:Connect(function() send("pump") end)
left.Activated:Connect(function() send("left") end)
right.Activated:Connect(function() send("right") end)
lock.Activated:Connect(function() send("lock") end)
reveal.Activated:Connect(function() send("reveal") end)
for index, button in panels do
	button.Activated:Connect(function()
		if button.Active then send("panel",index) end
	end)
end

local function refresh()
	if not state or UiSession.modal~="programTrial" then return end
	local index=state.index
	local id=RocketProgress.Milestones[index].id
	title.Text=I18n.t("trial.title."..id)
	detail.Text=I18n.t("trial.instructions."..id)
	engine.Visible=index==1
	progressTrack.Visible=true
	pump.Visible=index==1
	slots.Visible=index==2
	left.Visible=index==2
	right.Visible=index==2
	lock.Visible=index==2
	order.Visible=index==3
	reveal.Visible=index==3
	for _,button in panels do button.Visible=index==3 end

	if index==1 then
		local holding=state.pressure>=Rules.Engine.low and state.pressure<=Rules.Engine.high
		pump.Text=I18n.t("trial.pump")
		pivot.Rotation=180+180*math.clamp(state.pressure,0,1)
		progress.Size=UDim2.fromScale(math.clamp(state.held/Rules.Engine.hold,0,1),1)
		status.Text=I18n.t(if holding then "trial.hold" elseif state.pressure<Rules.Engine.low then "trial.low" else "trial.high",
			math.min(state.held,Rules.Engine.hold),Rules.Engine.hold)
	elseif index==2 then
		progress.Size=UDim2.fromScale(1-math.abs(state.position-state.target)/math.max(1,Rules.BridgeSlots-1),1)
		for i,cell in cells do
			cell.marker.Visible=i==state.position
			cell.target.Visible=i==state.target
		end
		lock.Text=I18n.t("trial.lock")
		status.Text=I18n.t(state.notice or (if state.position==state.target then "trial.aligned" else "trial.align"))
	else
		local showing=state.code~=nil
		progress.Size=UDim2.fromScale(state.entered/4,1)
		for i,label in sequence do
			local digit=state.code and state.code[i]
			label.Text=if digit then tostring(digit) elseif i<=state.entered then "+" else "·"
			label.TextColor3=if digit then colors[digit] elseif i<=state.entered then UITheme.Colors.Mint else Ui.muted
		end
		for _,button in panels do
			button.Active=not showing
			button.Interactable=button.Active
			if button.Active then button.TextColor3=Ui.amberInk end
		end
		reveal.Active=not showing and state.entered==0
		reveal.Interactable=reveal.Active
		reveal.Text=I18n.t("trial.reveal")
		status.Text=I18n.t(state.notice or (if showing then "trial.remember" else "trial.enter"))
	end
end

remote.OnClientEvent:Connect(function(verb,payload)
	if verb=="close" then
		if visibleIndex~=payload then return end
		visibleIndex=nil
		state=nil
		if UiSession.modal=="programTrial" then UiSession.show(nil) end
	elseif verb=="open" and UiSession.started and UiSession.modal~="flight" then
		state=payload
		visibleIndex=state.index
		UiSession.show("programTrial")
	elseif verb=="update" and visibleIndex==payload.index then
		state=payload
		refresh()
	end
end)

UiSession.Changed:Connect(function()
	if visibleIndex and UiSession.modal~="programTrial" then
		remote:FireServer("close",visibleIndex)
		state=nil
		visibleIndex=nil
	else
		refresh()
	end
end)

Players.LocalPlayer.CharacterAdded:Connect(function()
	if UiSession.modal=="programTrial" then UiSession.show(nil) end
end)
I18n.Changed:Connect(refresh)

local keys={
	[Enum.KeyCode.One]=1,[Enum.KeyCode.Two]=2,[Enum.KeyCode.Three]=3,[Enum.KeyCode.Four]=4,
}
UserInputService.InputBegan:Connect(function(input,processed)
	if processed or not state or UiSession.modal~="programTrial" then return end
	local key=input.KeyCode
	if state.index==1 and key==Enum.KeyCode.Space then
		send("pump")
	elseif state.index==2 then
		if key==Enum.KeyCode.Left then send("left")
		elseif key==Enum.KeyCode.Right then send("right")
		elseif key==Enum.KeyCode.Return then send("lock") end
	elseif state.index==3 and keys[key] and not state.code then
		send("panel",keys[key])
	end
end)

local pad=workspace:WaitForChild("ScrapWorld"):WaitForChild("Stations"):WaitForChild("LaunchStation")
local point=pad:WaitForChild("Program Console"):WaitForChild("Trial Point")
local prompt=point:WaitForChild("TrialPrompt")
local beacon=Instance.new("BillboardGui")
beacon.Name="TrialLocator"
beacon.Size=UDim2.fromOffset(168,34)
beacon.AlwaysOnTop=true
beacon.MaxDistance=145
beacon.StudsOffsetWorldSpace=Vector3.new(0,2.4,0)
beacon.Adornee=point
beacon.ResetOnSpawn=false
beacon.Parent=Players.LocalPlayer:WaitForChild("PlayerGui")
local beaconText=Ui.label(Ui.plate(beacon,0,0,168,34),4,0,160,34,"",{size=15,heading=true,center=true})
local interacting=false
local function refreshBeacon()
	beacon.Enabled=not interacting and prompt.Enabled and UiSession.started and UiSession.modal==nil
	beaconText.Text=I18n.t("trial.station")
end
prompt.PromptShown:Connect(function() interacting=true; refreshBeacon() end)
prompt.PromptHidden:Connect(function() interacting=false; refreshBeacon() end)
prompt:GetPropertyChangedSignal("Enabled"):Connect(refreshBeacon)
UiSession.Changed:Connect(refreshBeacon)
I18n.Changed:Connect(refreshBeacon)
refreshBeacon()

return {}
