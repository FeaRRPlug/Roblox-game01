-- Replace the default character sounds and remove audio from streamed map models.
local SoundService=game:GetService("SoundService")
local TweenService=game:GetService("TweenService")
local music=Instance.new("Sound")
music.Name="Murmurs of Inner Calm"
music.SoundId="rbxassetid://140256481202851"
music.Looped=true
music.Volume=0

local function removeAudio(object)
	if object==music then return end
	if object:IsA("Sound") then
		object.PlayOnRemove = false
	elseif not object:IsA("AudioPlayer") then
		return
	end
	object.Volume = 0
	task.defer(function() object:Destroy() end)
end

local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
for _, root in {workspace, SoundService, playerGui} do
	root.DescendantAdded:Connect(removeAudio)
	for _, object in root:GetDescendants() do removeAudio(object) end
end

local UiSession=require(script.Parent:WaitForChild("UiSession"))
local cinematics={flight=true,campaignFlight=true,marsFlight=true,signal=true}
local fade,target
local function syncMusic()
	if not UiSession.started or not music.IsLoaded then return end
	local quiet=UiSession.planetLoading or cinematics[UiSession.modal]
	local volume=if not UiSession.music then 0 elseif quiet then .025 else .10
	if volume==target then return end
	if fade then fade:Cancel() end
	local duration=if volume==0 then .35 elseif not music.Playing then 2.5 elseif quiet then .65 else 1.4
	target=volume
	if volume>0 and not music.Playing then music.Playing=true end
	fade=TweenService:Create(music,TweenInfo.new(duration,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{Volume=volume})
	if volume==0 then
		fade.Completed:Once(function(status)
			if status==Enum.PlaybackState.Completed and target==0 then music.Playing=false end
		end)
	end
	fade:Play()
end
music.Loaded:Once(syncMusic)
UiSession.Changed:Connect(syncMusic)
music.Parent=SoundService
syncMusic()
