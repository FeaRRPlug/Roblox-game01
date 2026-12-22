local Players=game:GetService("Players")
local SocialService=game:GetService("SocialService")
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))

local gui=Ui.screen("IslandInvite",42)
local box=Ui.modal(gui,"islandInvite",438,265)
local title=Ui.modalTitle(box,"invite",116)
local count=Ui.plate(box,330,10,62,27,UITheme.Template("14. Команда острова","Счётчик 2/4"))
local players=Ui.label(count,2,0,58,27,"",{center=true,heading=true})
local drawCrew=Ui.crew(box,17,58,404,103,UITheme.Template("14. Команда острова","Игрок 1"))
local status=Ui.label(box,17,164,404,36,"",{size=13,color=Ui.muted,center=true})
local invite=Ui.button(box,53,206,332,42,"",{skin="orange",striped=false,id="islandInvite.invite",
	source=UITheme.Template("14. Команда острова","Кнопка: Пригласить друзей","Поверхность")})
UITheme.ButtonIcon(invite,"invite")
local statusKey
local pending=false
local remote=game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("IslandInvite")
local notice=Ui.plate(gui,0,10,306,96)
notice.AnchorPoint=Vector2.new(.5,0)
notice.Position=UDim2.new(.5,0,0,10)
notice.Visible=false
Ui.scaleWithViewport(notice,320,125)
local text=Ui.label(notice,10,4,286,40,"",{center=true,size=15,heading=true})
text.TextWrapped=true
local join=Ui.button(notice,10,47,139,39,"",{skin="orange",id="invite.join"})
local later=Ui.button(notice,157,47,139,39,"",{id="invite.later"})
local offer
local function showNotice()
	notice.Visible=offer~=nil and UiSession.started and UiSession.modal==nil
	if not notice.Visible then return end
	text.Text=if offer.id then I18n.t("island.offer",offer.name) else I18n.t("island.expired")
	join.Visible=offer.id~=nil
	join.Text=I18n.t("island.join")
	later.Text=I18n.t(if offer.id then "rewards.later" else "ui.close")
end
remote.OnClientEvent:Connect(function(action,id,name)
	local incoming={id=id,name=name}
	offer=incoming
	showNotice()
	task.delay(if action=="offer" then 42 else 5,function()
		if offer==incoming then offer=nil; showNotice() end
	end)
end)
join.Activated:Connect(function()
	if not offer or not offer.id then return end
	remote:FireServer("accept",offer.id)
	offer=nil
	showNotice()
end)
later.Activated:Connect(function() offer=nil; showNotice() end)
UiSession.Changed:Connect(showNotice)
I18n.Changed:Connect(showNotice)

local function refresh()
	title.Text=I18n.t("island.title")
	local members=Players:GetPlayers()
	players.Text=#members.." / 4"
	drawCrew(members)
	invite.Text=I18n.t("island.send")
	status.Text=if statusKey then I18n.t(statusKey) else I18n.t("island.hint")
	invite.Active=not pending and #Players:GetPlayers()<4
	invite.Interactable=invite.Active
	invite.Selectable=invite.Active
end
SocialService.GameInvitePromptClosed:Connect(function(player,ids)
	if player~=Players.LocalPlayer then return end
	pending=false
	if type(ids)=="table" and #ids>0 then remote:FireServer("sent",ids) end
	refresh()
end)
invite.Activated:Connect(function()
	if pending or #Players:GetPlayers()>=4 then return end
	pending=true
	statusKey=nil
	refresh()
	local player=Players.LocalPlayer
	local ok,can=pcall(SocialService.CanSendGameInviteAsync,SocialService,player)
	if ok and can then
		local options=Instance.new("ExperienceInviteOptions")
		options.LaunchData="island:"..player.UserId
		statusKey=if pcall(SocialService.PromptGameInvite,SocialService,player,options) then nil else "island.unavailable"
	else
		statusKey="island.unavailable"
	end
	pending=false
	refresh()
end)
Players.PlayerAdded:Connect(refresh)
Players.PlayerRemoving:Connect(function() task.defer(refresh) end)
I18n.Changed:Connect(refresh)
UiSession.Changed:Connect(refresh)

return {
	toggle=function()
		if UiSession.started then UiSession.toggle("islandInvite") end
	end,
}
