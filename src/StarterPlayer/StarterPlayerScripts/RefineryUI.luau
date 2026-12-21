local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local remotes=ReplicatedStorage:WaitForChild("Remotes")
local request=remotes:WaitForChild("Refinery")
local screen=Ui.screen("Refinery",45)
local box=Ui.modal(screen,"refinery",618,303,true,303)
local title=Ui.modalTitle(box,"dismantle")
local keys={"steel","machines","alloys"}
local colors=UITheme.Colors
local tints={Color3.fromRGB(228,75,77),Color3.fromRGB(73,143,249),Color3.fromRGB(168,101,239)}
local materialIcons={"press","radius","cap"}
local rows={}
for i,key in keys do
	local row=Ui.plate(box,0,0,0,144,
		UITheme.Template("18. Разборочная станция", "Контейнер: " .. ({"Металл","Механизмы","Сплавы"})[i]))
	row.Position=UDim2.new((i-1)/3,16-7*(i-1),0,59)
	row.Size=UDim2.new(1/3,-18,0,144)
	row.InnerRim.UIStroke.Color=tints[i]
	local icon=UITheme.BranchIcon(row,materialIcons[i],if i==1 then colors.Steel else Ui.amber)
	icon.Position=UDim2.new(.5,0,0,11)
	icon.BackgroundTransparency=1
	icon:FindFirstChildOfClass("UIStroke"):Destroy()
	local band=Ui.frame(row,5,96,0,42,tints[i]:Lerp(colors.Track,.24))
	band.Size=UDim2.new(1,-10,0,42)
	Ui.corner(band,4)
	local label=Ui.label(band,4,0,0,42,"",{heading=true,center=true,size=15})
	label.Size=UDim2.new(1,-8,0,42)
	local amount=Ui.label(row,6,54,0,26,"",{heading=true,center=true,size=18})
	amount.Size=UDim2.new(1,-12,0,26)
	local track,fill=UITheme.CreateProgressBar(row,"CargoShare",UDim2.new(1,-24,0,8))
	track.Position=UDim2.fromOffset(12,83)
	fill.BackgroundColor3=tints[i]
	rows[key]={label=label,amount=amount,fill=fill}
end
local summary=UITheme.Template("18. Разборочная станция","Подвал разборки")
local footer=Ui.plate(box,16,215,0,55,summary)
footer.Size=UDim2.new(1,-32,0,55)
local result=Ui.label(footer,10,5,0,44,"",{heading=true,size=18,color=Ui.amber})
result.Size=UDim2.new(.46,-12,0,44)
local status=Ui.label(box,16,272,0,23,"",{size=13,color=Ui.muted})
status.Size=UDim2.new(1,-32,0,23)
local process=Ui.button(footer,0,7,0,41,"",{size=18,skin="orange",striped=false,
	source=summary["Кнопка: Разобрать груз"]["Поверхность"]})
process.Position=UDim2.new(.46,0,0,7)
process.Size=UDim2.new(.54,-8,0,41)
UITheme.RegisterElement("refinery.process",process)
local state
local waiting=false
local sequence=0

local function refresh()
	local quote=state and state.refinery or {}
	title.Text=I18n.t("refinery.title")
	for _,key in keys do
		local row=rows[key]
		local amount=quote[key] or 0
		row.label.Text=I18n.t("refinery."..key)
		row.amount.Text=tostring(amount)
		row.fill.Size=UDim2.fromScale(math.clamp(amount/math.max(1,state and state.capacity or 1),0,1),1)
	end
	local reward=quote.reward or 0
	result.Text=I18n.t("refinery.payout",reward)
	status.Text=if waiting then I18n.t("refinery.processing")
		elseif state and state.message=="refinery.success" then I18n.t("refinery.success",state.messageArg)
		elseif reward<1 then I18n.t("refinery.needMore") else ""
	process.Text=I18n.t("refinery.run")
	local canProcess=not waiting and reward>0 and state.rebirthReady==true
	process.Interactable=canProcess
	process.Selectable=canProcess
end
process.Activated:Connect(function()
	if not process.Interactable then return end
	waiting=true
	sequence+=1
	local stamp=sequence
	refresh()
	request:FireServer("process")
	task.delay(1.7,function()
		if stamp==sequence then waiting=false; refresh() end
	end)
end)
request.OnClientEvent:Connect(function(verb)
	if verb=="open" and UiSession.started and UiSession.modal==nil then
		waiting=false
		UiSession.show("refinery")
	end
end)
remotes.StateUpdate.OnClientEvent:Connect(function(snapshot)
	state=snapshot
	if UiSession.modal=="refinery" then refresh() end
end)
I18n.Changed:Connect(refresh)
UiSession.Changed:Connect(refresh)
refresh()
return {}
