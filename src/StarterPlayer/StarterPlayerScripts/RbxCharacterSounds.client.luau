-- Replace the default character sounds and remove audio from streamed map models.
local function removeAudio(object)
	if object:IsA("Sound") then
		object.PlayOnRemove = false
	elseif not object:IsA("AudioPlayer") then
		return
	end
	object.Volume = 0
	task.defer(function() object:Destroy() end)
end

local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
for _, root in {workspace, game:GetService("SoundService"), playerGui} do
	root.DescendantAdded:Connect(removeAudio)
	for _, object in root:GetDescendants() do removeAudio(object) end
end
