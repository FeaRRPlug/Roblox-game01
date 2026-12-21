local Players=game:GetService("Players")
local SocialService=game:GetService("SocialService")
local Ui=require(script.Parent:WaitForChild("Ui"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))

local gui=Ui.screen("IslandInvite",42)
local box=Ui.modal(gui,"islandInvite",438,282,true)
local title=Ui.label(box,16,12,240,34,"",{heading=true,size=21})
local description=Ui.label(box,16,66,240,58,"",{size=15})
description.Size=UDim2.new(1,-32,0,58)
description.TextWrapped=true
local players=Ui.label(box,16,128,240,21,"",{color=Ui.amber})
local status=Ui.label(box,16,158,240,33,"",{size=13,color=Ui.muted})
status.Size=UDim2.new(1,-32,0,33)
status.TextWrapped=true
local invite=Ui.button(box,16,214,220,38,"",{skin="orange",id="islandInvite.invite"})
invite.Size=UDim2.new(1,-32,0,38)
local statusKey
local pending=false

local function refresh()
	title.Text=I18n.t("island.title")
	description.Text=I18n.t("island.hint")
	players.Text=I18n.t("island.players",#Players:GetPlayers())
	invite.Text=I18n.t("island.send")
	status.Text=if statusKey then I18n.t(statusKey) else ""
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
