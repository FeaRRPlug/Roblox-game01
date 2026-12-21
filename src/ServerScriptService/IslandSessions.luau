local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local IslandSessions = {}
local studio = RunService:IsStudio()
local privateId = game.PrivateServerId
local reserved = not studio and privateId ~= "" and game.PrivateServerOwnerId == 0
IslandSessions.public = not studio and privateId == ""
local capacity = 4
local ttl = 120
local members, redirects, checking = {}, {}, {}
local accessCode
local revision = 0
local presence, founders
if reserved or IslandSessions.public then
	local memory = game:GetService("MemoryStoreService")
	presence = memory:GetHashMap("MagnetIslandPlayersV1")
	founders = memory:GetHashMap("MagnetIslandFoundersV1")
end

local function hasFriend(player, userIds)
	for _,userId in userIds do
		local ok, friend = pcall(player.IsFriendsWithAsync, player, userId)
		if ok and friend then return true end
	end
	return false
end

local function roster()
	local ids = {}
	for player in members do table.insert(ids, player.UserId) end
	return ids
end

local dirty, publishing = false, false
local removed = {}
local function publish()
	dirty = true
	if publishing then return end
	publishing = true
	task.defer(function()
		while dirty do
			dirty = false
			local departed = removed
			removed = {}
			local ids = roster()
			local record = {accessCode=accessCode, count=#ids, userIds=ids, jobId=game.JobId}
			for player,joinedAt in table.clone(members) do
				local ok = pcall(presence.UpdateAsync, presence, tostring(player.UserId), function(old)
					if old and old.joinedAt>joinedAt then return nil end
					local entry = table.clone(record)
					entry.joinedAt = joinedAt
					return entry
				end, ttl)
				if not ok then warn("[Island] Could not publish player presence") end
			end
			for userId in departed do
				local ok = pcall(presence.UpdateAsync, presence, tostring(userId), function(old)
					if old and old.jobId==game.JobId then
						return {count=0, jobId=game.JobId, joinedAt=old.joinedAt}
					end
					return nil
				end, ttl)
				if not ok then warn("[Island] Could not clear player presence") end
			end
		end
		publishing = false
	end)
end

local function send(player, entry, friendCode)
	if redirects[player]~=entry or player.Parent~=Players then return end
	local ok = pcall(function()
		local code = friendCode
		if not code then
			if not entry.code then
				entry.code, entry.privateId = TeleportService:ReserveServer(game.PlaceId)
			end
			founders:SetAsync(entry.privateId, {userId=player.UserId, accessCode=entry.code}, ttl)
			code = entry.code
		end
		if player.Parent==Players then
			TeleportService:TeleportToPrivateServer(game.PlaceId, code, {player})
		end
	end)
	if not ok and redirects[player]==entry then entry.failed() end
end

local function redirect(player, friendCode)
	if redirects[player] or player.Parent~=Players then return end
	local entry = {attempts=0}
	redirects[player] = entry
	local function attempt(code)
		if redirects[player]~=entry or player.Parent~=Players then return end
		entry.attempts += 1
		entry.waiting = true
		send(player, entry, code)
	end
	entry.failed = function()
		if not entry.waiting then return end
		entry.waiting = false
		if entry.attempts>=3 then
			player:Kick("Не удалось открыть остров. Зайди ещё раз. / Could not open your island. Please rejoin.")
		else
			-- Retry a friend teleport once before opening a personal island.
			task.delay(2, attempt, if entry.attempts==1 then friendCode else nil)
		end
	end
	attempt(friendCode)
end

if reserved or IslandSessions.public then
	TeleportService.TeleportInitFailed:Connect(function(player, _, _, placeId)
		local entry = redirects[player]
		if entry and placeId==game.PlaceId then entry.failed() end
	end)
	Players.PlayerRemoving:Connect(function(player)
		redirects[player], checking[player] = nil, nil
		if not members[player] then return end
		members[player] = nil
		removed[player.UserId] = true
		revision += 1
		publish()
	end)
end

function IslandSessions.startPublic()
	if not IslandSessions.public then return end
	local function route(player)
		if checking[player] or redirects[player] then return end
		checking[player] = true
		local launchData = player:GetJoinData().LaunchData
		local inviter = if type(launchData)=="string" then tonumber(launchData:match("^island:(%d+)$")) else nil
		local code
		for _,friendId in {inviter or 0, player.FollowUserId} do
			if friendId<=0 or friendId>=math.huge or friendId==player.UserId then continue end
			local ok, entry = pcall(presence.GetAsync, presence, tostring(friendId))
			if ok and entry and entry.accessCode and entry.count>0 and entry.count<capacity
				and hasFriend(player, {friendId}) then
				code = entry.accessCode
				break
			end
		end
		redirect(player, code)
		checking[player] = nil
	end
	Players.PlayerAdded:Connect(route)
	for _,player in Players:GetPlayers() do task.spawn(route, player) end
end

function IslandSessions.admit(player)
	if not reserved then return true end
	if checking[player] or redirects[player] then return false end
	checking[player] = true
	while player.Parent==Players do
		local before = revision
		local ids = roster()
		local allowed, founder
		if #ids==0 then
			local ok
			for attempt=1,3 do
				ok, founder = pcall(founders.GetAsync, founders, privateId)
				if ok then break end
				if attempt<3 then task.wait(2) end
			end
			if not ok then
				player:Kick("Остров временно недоступен. / Island temporarily unavailable.")
				break
			end
			allowed = founder and founder.userId==player.UserId
		elseif #ids<capacity then
			allowed = hasFriend(player, ids)
		end
		if player.Parent~=Players then break end
		if before~=revision then continue end
		if allowed then
			if #ids==0 then accessCode = founder.accessCode end
			members[player] = DateTime.now().UnixTimestampMillis
			removed[player.UserId] = nil
			revision += 1
			checking[player] = nil
			publish()
			return true
		end
		redirect(player)
		break
	end
	checking[player] = nil
	return false
end

if reserved then
	game:BindToClose(function()
		for player in members do removed[player.UserId] = true end
		table.clear(members)
		revision += 1
		publish()
		local deadline = os.clock()+5
		while publishing and os.clock()<deadline do task.wait(.1) end
	end)
	task.spawn(function()
		while true do
			task.wait(50)
			if next(members) then publish() end
		end
	end)
end

return IslandSessions
