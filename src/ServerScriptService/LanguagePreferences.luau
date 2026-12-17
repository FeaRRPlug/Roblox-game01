local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LanguagePreferences = {}

function LanguagePreferences.Start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("LanguageRequest")
	local store = if RunService:IsStudio() then nil else DataStoreService:GetDataStore("MagnetLanguageV1")
	local pending = {}

	local function loadLanguage(player)
		if not store then
			return
		end
		local ok, code = pcall(store.GetAsync, store, tostring(player.UserId))
		if ok and (code == "ru" or code == "en") and player.Parent == Players
			and not player:GetAttribute("InterfaceLanguage") then
			player:SetAttribute("InterfaceLanguage", code)
		end
	end

	Players.PlayerAdded:Connect(function(player)
		task.spawn(loadLanguage, player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(loadLanguage, player)
	end

	local function save(player, token)
		if pending[player] ~= token then
			return
		end
		pending[player] = nil
		if store then
			pcall(store.SetAsync, store, tostring(player.UserId), token.code)
		end
	end

	remote.OnServerEvent:Connect(function(player, code)
		if (code ~= "ru" and code ~= "en") or player:GetAttribute("InterfaceLanguage") == code then
			return
		end
		player:SetAttribute("InterfaceLanguage", code)
		if store then
			local token = {code = code}
			pending[player] = token
			task.delay(3, save, player, token)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		if pending[player] then
			save(player, pending[player])
		end
	end)
end

return LanguagePreferences
