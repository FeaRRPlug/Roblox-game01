local Players = game:GetService("Players")
local AssetLoader = require(script.Parent:WaitForChild("AssetLoader"))
local world = workspace:WaitForChild("ScrapWorld")
local spawn = world:WaitForChild("PlayerRoute"):WaitForChild("Start")

local function assignSpawn(player)
	player.RespawnLocation = spawn
end

Players.PlayerAdded:Connect(assignSpawn)
for _, player in Players:GetPlayers() do
	assignSpawn(player)
end
AssetLoader.Run(world)
