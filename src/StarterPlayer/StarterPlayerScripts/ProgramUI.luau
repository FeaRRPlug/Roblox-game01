local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RocketProgress=require(Shared:WaitForChild("RocketProgress"))
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local Workshop=require(script.Parent:WaitForChild("RebirthUI"))
local RocketUI=require(script.Parent:WaitForChild("RocketUI"))
local CampaignUI=require(script.Parent:WaitForChild("CampaignUI"))
local trialRemote=game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("ProgramTrial")

local expeditionRequest=game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("ExpeditionRequest")
local gui=Ui.screen("SpaceProgram",42)
local box=Ui.modal(gui,"spaceProgram",460,459)
local title=Ui.label(box,19,10,378,35,"",{heading=true,size=26})
local progress=Ui.label(box,20,47,418,23,"",{size=16,color=Ui.amber})
local totalBar=Ui.bar(box,20,75,420,6)
local rows={}
local rowTemplates={"Этап: Двигатель","Этап: Мост","Этап: Питание"}
for index,milestone in RocketProgress.Milestones do
	local row=Ui.plate(box,18,94+(index-1)*77,424,70,
		UITheme.Template("13. Космическая программа",rowTemplates[index]))
	local badge=UITheme.BranchIcon(row,({"press","cap","overload"})[index],Ui.amber)
	badge.AnchorPoint=Vector2.zero
	badge.Position=UDim2.fromOffset(11,14)
	local heading=Ui.label(row,63,5,222,25,"",{heading=true,size=19})
	local status=Ui.label(row,281,6,131,23,"",{right=true,size=13,color=Ui.amber})
	local fill=Ui.bar(row,63,32,349,7)
	local detail=Ui.label(row,63,42,349,24,"",{size=13,color=Ui.muted})
	detail.TextWrapped=true
	rows[index]={title=heading,status=status,detail=detail,fill=fill}
end

local trialAvailable=false
local blueprint=Ui.button(box,18,338,205,49,"",{size=16,skin="orange",id="spaceProgram.blueprint"})
blueprint.Activated:Connect(function()
	UiSession.show(nil)
	if trialAvailable then trialRemote:FireServer("open")
	else RocketUI.open() end
end)
local workshop=Ui.button(box,230,338,212,49,"",{heading=true,size=16,id="spaceProgram.workshop"})
workshop.Activated:Connect(Workshop.open)

local state
local spare=Ui.button(box,230,394,212,46,"",{heading=true,size=15,id="spaceProgram.spare"})
spare.Activated:Connect(function()
	if not spare.Visible or not state then return end
	if state.biome=="earth" then expeditionRequest:FireServer() else CampaignUI.toggle() end
end)
local reminder=Ui.label(box,19,397,419,41,"",{size=15,color=Ui.muted})
reminder.TextWrapped=true
local function refresh()
	title.Text=I18n.t("program.title")
	local earth=state and state.biome=="earth"
	local job=if state and not earth and state.campaign and state.campaign.price then state.campaign else nil
	local bonus=earth and state.rocketTier==2
	spare.Visible=job~=nil or (earth==true and not state.quickRocketTest and (bonus or state.mainRocketReady))
	spare.Text=if job then I18n.t("program.console") elseif bonus then I18n.t("route.mainRocket") else I18n.t("route.bonus",RocketProgress.ProjectPrices[2])
	reminder.Visible=not spare.Visible
	reminder.Text=I18n.t(if state and state.rocketTier==2 then "rocket.expeditionActive" else "rocket.coopRule")
	trialAvailable=earth and (state.programTrial or 0)>0
	blueprint.Text=I18n.t(if trialAvailable then "trial.go" else "rocket.progress")
	workshop.Text=I18n.t("rebirth.shop")
	local modules=state and state.rocketStagesCompleted or 0
	local total=if job then job.price else state and state.rocketTotal or RocketProgress.TotalBlocks
	local built=if job then job.built else state and state.rocketBlocks or 0
	progress.Text=if job then I18n.t("program.blocks",I18n.t("flight."..state.biome),built,total)
		else I18n.t("program.subtitle",modules,#RocketProgress.Sections)
	totalBar.Size=UDim2.fromScale(math.clamp(built/math.max(1,total),0,1),1)
	for index,milestone in RocketProgress.Milestones do
		local row=rows[index]
		local complete=if job then job.round>index else earth and (state.programCompleted or 0)>=index
		local active=earth and state.programActive==index
		local trial=if job then job.round==index and job.puzzle~=nil else earth and state.programTrial==index
		row.title.Text=if job then I18n.t("program.check",index) else I18n.t("program.event."..milestone.id)
		row.fill.Size=UDim2.fromScale(if complete then 1 else 0,1)
		row.detail.Text=I18n.t(if job then (if complete then "program.finished" else "program.checkHint")
			elseif trial then "trial.programHint" else "program.detail."..milestone.id)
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
