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
		local opened=pcall(SocialService.PromptGameInvite,SocialService,player,options)
		if not opened then statusKey="island.unavailable" end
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
