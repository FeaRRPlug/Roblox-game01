local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local remotes=ReplicatedStorage:WaitForChild("Remotes")
local request=remotes:WaitForChild("Refinery")
local screen=Ui.screen("Refinery",45)
local box=Ui.modal(screen,"refinery",500,410,true,410)
local title=Ui.label(box,18,8,0,32,"",{heading=true,size=24})
title.Size=UDim2.new(1,-72,0,32)
local caption=Ui.label(box,18,48,0,46,"",{size=15})
caption.Size=UDim2.new(1,-36,0,46)
caption.TextWrapped=true
local keys={"steel","machines","alloys"}
local colors=UITheme.Colors
local tints={colors.Steel,colors.Yellow,colors.Mint}
local rows={}
for i,key in keys do
	local row=Ui.plate(box,18,99+(i-1)*56,0,49,
		UITheme.Template("18. Разборочная станция", "Контейнер: " .. ({"Металл","Механизмы","Сплавы"})[i]))
	row.Size=UDim2.new(1,-36,0,49)
	Ui.corner(Ui.frame(row,10,9,4,16,tints[i]),2)
	local label=Ui.label(row,25,1,0,30,"",{size=16})
	label.Size=UDim2.new(1,-104,0,30)
	local amount=Ui.label(row,0,1,62,30,"",{size=17,right=true})
	amount.Position=UDim2.new(1,-74,0,1)
	local track,fill=UITheme.CreateProgressBar(row,"CargoShare",UDim2.new(1,-24,0,8))
	track.Position=UDim2.fromOffset(12,33)
	fill.BackgroundColor3=tints[i]
	rows[key]={label=label,amount=amount,fill=fill}
end
local summary=UITheme.Template("18. Разборочная станция","Подвал разборки")
local footer=Ui.plate(box,18,268,0,125,summary)
footer.Size=UDim2.new(1,-36,0,125)
local result=Ui.label(footer,10,7,0,25,"",{size=16,color=Ui.amber})
result.Size=UDim2.new(1,-20,0,25)
local status=Ui.label(footer,10,33,0,28,"",{size=14,color=Ui.muted})
status.Size=UDim2.new(1,-20,0,28)
local process=Ui.button(footer,10,69,0,43,"",{size=18,skin="orange",striped=false,
	source=summary["Кнопка: Разобрать груз"]["Поверхность"]})
process.Size=UDim2.new(1,-20,0,43)
UITheme.RegisterElement("refinery.process",process)
local state
local waiting=false
local sequence=0

local function refresh()
	local quote=state and state.refinery or {}
	title.Text=I18n.t("refinery.title")
	caption.Text=I18n.t("refinery.caption")
	for _,key in keys do
		local row=rows[key]
		local amount=quote[key] or 0
		row.label.Text=I18n.t("refinery."..key)
		row.amount.Text=tostring(amount)
		row.fill.Size=UDim2.fromScale(math.clamp(amount/math.max(1,state and state.capacity or 1),0,1),1)
	end
	local reward=quote.reward or 0
	result.Text=I18n.t("refinery.reward",reward)
	status.Text=if waiting then I18n.t("refinery.processing")
		elseif state and state.message=="refinery.success" then I18n.t("refinery.success",state.messageArg)
		elseif reward<1 then I18n.t("refinery.needMore") else ""
	process.Text=I18n.t("refinery.button")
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
