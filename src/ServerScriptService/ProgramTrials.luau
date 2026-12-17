local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local Rules=require(ReplicatedStorage.Shared:WaitForChild("ProgramTrialRules"))

local ProgramTrials={}

function ProgramTrials.new(console,remote,isEligible)
	local point=console:WaitForChild("Trial Point")
	local prompt=point:WaitForChild("TrialPrompt")
	local lamp=console:WaitForChild("Console Active Light")
	local active
	local viewers={}
	local memoryPlayer
	local openAt={}
	local inputAt=-math.huge
	local random=Random.new()

	local function availableTo(player)
		return isEligible(player,point,prompt)
	end

	local function publish()
		local data=Rules.snapshot(active,workspace:GetServerTimeNow())
		for player in viewers do
			if availableTo(player) and (active.index~=3 or memoryPlayer==player) then
				remote:FireClient(player,"update",data)
			else
				viewers[player]=nil
				if memoryPlayer==player then memoryPlayer=nil end
				if player.Parent then remote:FireClient(player,"close",active.index) end
			end
		end
	end

	local function open(player)
		if not active or active.won or not availableTo(player) then return end
		local now=workspace:GetServerTimeNow()
		if now-(openAt[player] or -math.huge)<.3 then return end
		openAt[player]=now
		if active.index==3 then
			if memoryPlayer~=player and memoryPlayer and viewers[memoryPlayer] and availableTo(memoryPlayer) then return end
			if memoryPlayer~=player then
				active=Rules.new(3,random)
				memoryPlayer=player
			end
			if not active.showUntil then Rules.reveal(active,now) end
		end
		viewers[player]=true
		remote:FireClient(player,"open",Rules.snapshot(active,now))
	end

	prompt.Triggered:Connect(open)
	remote.OnServerEvent:Connect(function(player,action,index,value)
		if action=="open" then open(player); return end
		if not active or active.index~=index or not viewers[player] or active.won then return end
		if action=="close" then
			viewers[player]=nil
			if memoryPlayer==player then memoryPlayer=nil end
			return
		end
		if (index==3 and memoryPlayer~=player) or not availableTo(player) then return end
		local now=workspace:GetServerTimeNow()
		local cooldown=if index==1 then .34 else .15
		if now-inputAt<cooldown then return end
		if Rules.input(active,action,value,now) then
			inputAt=now
			if not active.won then publish() end
		end
	end)

	game:GetService("Players").PlayerRemoving:Connect(function(player)
		viewers[player]=nil
		openAt[player]=nil
		if memoryPlayer==player then memoryPlayer=nil end
	end)

	local function run(index,onAvailable,alreadyCompleted)
		active=Rules.new(index,random)
		inputAt=-math.huge
		prompt.Enabled=true
		lamp.Color=Color3.fromRGB(102,246,170)
		onAvailable(index)
		local elapsed=0
		while not active.won and not alreadyCompleted() do
			elapsed+=RunService.Heartbeat:Wait()
			if elapsed>=.10 and not active.won then
				if next(viewers) then Rules.advance(active,math.min(elapsed,.18)) end
				if not active.won and next(viewers) then publish() end
				elapsed=0
			end
		end
		prompt.Enabled=false
		lamp.Color=Color3.fromRGB(121,85,40)
		for player in viewers do
			if player.Parent then remote:FireClient(player,"close",index) end
		end
		table.clear(viewers)
		memoryPlayer=nil
		active=nil
	end

	return {run=run}
end
return ProgramTrials
