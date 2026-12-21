local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local remotes=ReplicatedStorage:WaitForChild("Remotes")
local request=remotes:WaitForChild("Refinery")
local screen=Ui.screen("Refinery",45)
local box=Ui.modal(screen,"refinery",454,354)
local title=Ui.label(box,18,8,368,32,"",{heading=true,size=24})
local caption=Ui.label(box,19,51,403,48,"",{size=15})
caption.TextWrapped=true
local keys={"steel","machines","alloys"}
local colors=UITheme.Colors
local tints={colors.Steel,colors.Yellow,colors.Mint}
local rows={}
for i,key in keys do
	local row=Ui.plate(box,18,101+(i-1)*39,418,34,
		UITheme.Template("18. Разборочная станция", "Контейнер: " .. ({"Металл","Механизмы","Сплавы"})[i]))
	Ui.corner(Ui.frame(row,10,9,4,16,tints[i]),2)
	local label=Ui.label(row,25,1,285,32,"",{size=16})
	local amount=Ui.label(row,316,1,90,32,"",{size=17,right=true})
	rows[key]={label=label,amount=amount}
end
local result=Ui.label(box,19,227,416,26,"",{size=16,color=Ui.amber})
local status=Ui.label(box,19,254,416,21,"",{size=14,color=Ui.muted})
local process=Ui.button(box,18,284,418,50,"",{size=18,skin="orange"})
UITheme.RegisterElement("refinery.process",process)
local state
local waiting=false
local sequence=0

local function refresh()
	local quote=state and state.refinery or {}
	title.Text=I18n.t("refinery.title")
	caption.Text=I18n.t("refinery.caption")
	for _,key in keys do
		rows[key].label.Text=I18n.t("refinery."..key)
		rows[key].amount.Text=tostring(quote[key] or 0)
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
