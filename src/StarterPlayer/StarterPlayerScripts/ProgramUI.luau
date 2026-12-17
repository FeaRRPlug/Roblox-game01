local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RocketProgress=require(Shared:WaitForChild("RocketProgress"))
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local Workshop=require(script.Parent:WaitForChild("RebirthUI"))
local RocketUI=require(script.Parent:WaitForChild("RocketUI"))
local trialRemote=game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("ProgramTrial")

local expeditionRequest=game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("ExpeditionRequest")
local gui=Ui.screen("SpaceProgram",42)
local box=Ui.modal(gui,"spaceProgram",460,459)
local title=Ui.label(box,19,10,378,35,"",{heading=true,size=26})
local progress=Ui.label(box,20,47,418,23,"",{size=16,color=Ui.amber})
local totalBar=Ui.bar(box,20,75,420,6)
local rows={}
for index,milestone in RocketProgress.Milestones do
	local row=Ui.plate(box,18,94+(index-1)*77,424,70)
	local badge=Ui.frame(row,8,11,45,46,UITheme.Colors.Header)
	Ui.corner(badge,8)
	Ui.label(badge,0,0,45,46,("%02d"):format(index),{center=true,heading=true,size=19,color=Ui.amber})
	local heading=Ui.label(row,63,5,222,25,"",{heading=true,size=19})
	local status=Ui.label(row,281,6,131,23,"",{right=true,size=13,color=Ui.amber})
	local detail=Ui.label(row,63,31,348,34,"",{size=15})
	detail.TextWrapped=true
	rows[index]={title=heading,status=status,detail=detail}
end

local trialAvailable=false
local blueprint=Ui.button(box,18,338,205,49,"",{size=16,skin="orange"})
blueprint.Activated:Connect(function()
		UiSession.show(nil)
	if trialAvailable then trialRemote:FireServer("open")
	else RocketUI.open() end
end)
local workshop=Ui.button(box,230,338,212,49,"",{heading=true,size=16})
workshop.Activated:Connect(Workshop.open)

local spare=Ui.button(box,230,394,212,46,"",{heading=true,size=15})
spare.Activated:Connect(function()
	if spare.Visible then expeditionRequest:FireServer() end
end)
local resume=Ui.button(box,18,394,424,46,"",{heading=true,size=16})
local travel=game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("MarsTravel")
resume.Activated:Connect(function()
	if resume.Visible then UiSession.show(nil);travel:FireServer("resume") end
end)
local reminder=Ui.label(box,19,397,419,41,"",{size=15,color=Ui.muted})
reminder.TextWrapped=true
local state
local function refresh()
	title.Text=I18n.t("program.title")
	local ready=state and state.biome=="earth" and state.orbitCleared
	spare.Visible=ready==true and not state.quickRocketTest and state.rocketTier==1 and state.rocketPhase=="launched"
	spare.Text=I18n.t("route.bonus",RocketProgress.ProjectPrices[2])
	resume.Visible=ready==true and not state.quickRocketTest and state.rocketPhase=="building"
	resume.Text=I18n.t("route.resume")
	reminder.Visible=not spare.Visible and not resume.Visible
	reminder.Text=I18n.t(if state and state.rocketTier==2 then "rocket.expeditionActive" else "rocket.coopRule")
	trialAvailable=state~=nil and (state.programTrial or 0)>0
	blueprint.Text=I18n.t(if trialAvailable then "trial.go" else "rocket.progress")
	workshop.Text=I18n.t("rebirth.shop")
	local modules=state and state.rocketStagesCompleted or 0
	progress.Text=I18n.t("program.subtitle",modules,#RocketProgress.Sections)
	local total=state and state.rocketTotal or RocketProgress.TotalBlocks
	totalBar.Size=UDim2.fromScale(math.clamp((state and state.rocketBlocks or 0)/math.max(1,total),0,1),1)
	for index,milestone in RocketProgress.Milestones do
		local row=rows[index]
		local complete=state and (state.programCompleted or 0)>=index
		local active=state and state.programActive==index
		local trial=state and state.programTrial==index
		row.title.Text=I18n.t("program.event."..milestone.id)
		row.detail.Text=I18n.t(if trial then "trial.programHint" else "program.detail."..milestone.id)
		row.status.Text=I18n.t(if complete then "program.finished" elseif trial then "trial.pending" elseif active then "program.running" else "program.waiting")
		row.status.TextColor3=if complete then UITheme.Colors.Mint elseif trial or active then Ui.amber else Ui.muted
	end
end

I18n.Changed:Connect(refresh)
UiSession.Changed:Connect(function()
	if UiSession.modal=="spaceProgram" then refresh() end
end)
refresh()

return {
	toggle=function() UiSession.toggle("spaceProgram") end,
	setState=function(snapshot)
		state=snapshot
		if UiSession.modal=="spaceProgram" then refresh() end
	end,
}
