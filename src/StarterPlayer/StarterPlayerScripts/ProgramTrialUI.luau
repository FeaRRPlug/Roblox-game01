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
local detail=Ui.label(box,20,47,399,48,"",{size=16})
detail.TextWrapped=true
local status=Ui.label(box,20,151,398,33,"",{size=17,color=Ui.amber,center=true})

local engine=Ui.frame(box,20,112,398,35,Ui.dark)
Ui.corner(engine,6)
local targetZone=Ui.frame(engine,0,0,0,0,UITheme.Colors.Mint)
targetZone.BackgroundTransparency=.6
targetZone.Position=UDim2.fromScale(Rules.Engine.low,0)
targetZone.Size=UDim2.fromScale(Rules.Engine.high-Rules.Engine.low,1)
local needle=Ui.frame(engine,0,0,5,39,Ui.ink)
needle.AnchorPoint=Vector2.new(.5,.5)
local progress, progressTrack=Ui.bar(box,20,192,398,9)
local pump=Ui.button(box,20,223,398,60,"",{size=20,skin="orange",id="programTrial.pump",
	source=UITheme.Template("9. Испытание двигателя", "Кнопка: Подкачать", "Поверхность")})

local slots=Ui.frame(box,20,109,398,43)
slots.BackgroundTransparency=1
local cells={}
for index=1,Rules.BridgeSlots do
	local cell=Ui.plate(slots,(index-1)*44,0,40,41)
	Ui.outline(cell)
	local text=Ui.label(cell,0,0,40,41,"",{size=19,heading=true,center=true})
	cells[index]=text
end
local left=Ui.button(box,20,223,79,60,"←",{size=27,heading=true,id="programTrial.left"})
local right=Ui.button(box,339,223,79,60,"→",{size=27,heading=true,id="programTrial.right"})
local lock=Ui.button(box,109,223,220,60,"",{size=18,skin="orange",id="programTrial.lock"})

local order=Ui.frame(box,20,104,398,44)
order.BackgroundTransparency=1
local colors={
	Color3.fromRGB(216,112,102),Color3.fromRGB(234,174,75),
	Color3.fromRGB(119,193,232),Color3.fromRGB(106,202,153),
}
local sequence={}
for index=1,4 do
	sequence[index]=Ui.label(order,93+(index-1)*55,0,50,43,"",{size=24,heading=true,center=true})
end
local reveal=Ui.button(box,84,184,270,39,"",{size=16,heading=true,id="programTrial.reveal"})
local panels={}
for index=1,4 do
	panels[index]=Ui.button(box,20+(index-1)*101,234,91,55,tostring(index),{size=26,heading=true,id="programTrial.panel." .. index})
	local band=Ui.frame(panels[index],37,41,17,5,colors[index])
	Ui.corner(band,2)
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
	progressTrack.Visible=index==1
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
		needle.Position=UDim2.fromScale(state.pressure,.5)
		progress.Size=UDim2.fromScale(math.clamp(state.held/Rules.Engine.hold,0,1),1)
		status.Text=I18n.t(if holding then "trial.hold" elseif state.pressure<Rules.Engine.low then "trial.low" else "trial.high",
			math.min(state.held,Rules.Engine.hold),Rules.Engine.hold)
	elseif index==2 then
		for i,label in cells do
			local current=i==state.position
			local target=i==state.target
			label.Text=if current and target then "✓" elseif current then "●" elseif target then "◎" else "·"
			label.TextColor3=if target then UITheme.Colors.Mint elseif current then Ui.amber else Ui.muted
		end
		lock.Text=I18n.t("trial.lock")
		status.Text=I18n.t(state.notice or (if state.position==state.target then "trial.aligned" else "trial.align"))
	else
		local showing=state.code~=nil
		for i,label in sequence do
			local digit=state.code and state.code[i]
			label.Text=if digit then tostring(digit) elseif i<=state.entered then "✓" else "·"
			label.TextColor3=if digit then colors[digit] elseif i<=state.entered then UITheme.Colors.Mint else Ui.muted
		end
		for _,button in panels do
			button.Active=not showing
			button.Interactable=button.Active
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
local function refreshBeacon()
	beacon.Enabled=prompt.Enabled and UiSession.started and UiSession.modal==nil
	beaconText.Text=I18n.t("trial.station")
	prompt.ActionText=I18n.t("trial.open")
	prompt.ObjectText=I18n.t("trial.station")
end
prompt:GetPropertyChangedSignal("Enabled"):Connect(refreshBeacon)
UiSession.Changed:Connect(refreshBeacon)
I18n.Changed:Connect(refreshBeacon)
refreshBeacon()

return {}
