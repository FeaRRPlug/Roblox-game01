local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local SurfaceLayout = require(script.Parent:WaitForChild("SurfaceLayout"))
local SurfaceStations = require(script.Parent:WaitForChild("SurfaceStations"))

local Outposts = {}

function Outposts.create(region, id)
	for _,child in region:GetChildren() do
		if child.Name == "Loose Expedition Salvage" then child:Destroy() end
	end
	local stock = Instance.new("Folder")
	stock.Name = "Loose Expedition Salvage"
	stock.Parent = region
	local spawn = region:WaitForChild("Habitat Spawn")
	SurfaceLayout.fitRoads(region, id)
	return {
		root=region,
		contractPrompt=SurfaceStations.outpost(region, id),
		spawns=region:WaitForChild("Scrap Spawns"):GetChildren(),
		spawn=spawn,
		fallY=SurfaceLayout.protect(region, id, spawn),
		exit=region:WaitForChild("Exterior Exit"),
		stock=stock,
	}
end

function Outposts.bind(id, region, actions)
	local function connect(name,callback)
		local point=region:WaitForChild(name)
		local prompt=point:WaitForChild(name.." Prompt")
		prompt.Triggered:Connect(function(player)
			local state=actions.state(player)
			if not prompt.Enabled or not state or state.biome~=id or state.travelling or not actions.near(player,point,prompt) then return end
			callback(player,state,point)
		end)
		return prompt
	end
	connect("Outer Press",actions.press)

	local function tick(update)
		local elapsed=0
		local connection=RunService.Heartbeat:Connect(function(dt)
			elapsed+=dt
			if elapsed<.075 then return end
			local step=elapsed
			elapsed=0
			update(os.clock(),step)
		end)
		return function() connection:Disconnect() end
	end

	if id=="venus" then
		local venus=region
		local capsule=venus:WaitForChild("Aerostat drop capsule")
		local capsuleHome=capsule:GetPivot()
		local available=true
		local nextDrop=0
		local loweringAt
		local dropPrompt=connect("Cargo Drop",function(player,state)
			if not available then return end
			if not actions.reward(player,state,id) then return end
			available=false
			nextDrop=os.clock()+62
			capsule:PivotTo(capsuleHome-Vector3.new(0,30,0))
			actions.notify(player,"world.venus.opened")
		end)
		return tick(function(now)
			if not available and not loweringAt and now>=nextDrop then loweringAt=now end
			if loweringAt then
				local progress=math.clamp((now-loweringAt)/2.3,0,1)
				capsule:PivotTo(capsuleHome+Vector3.new(0,18*(1-progress)^2,0))
				if progress>=1 then available=true; loweringAt=nil end
			end
			dropPrompt.Enabled=available
		end)
	elseif id=="ceres" then
		local ceres=region
		local container=ceres:WaitForChild("Live Tow Container")
		local containerHome=container:GetPivot()
		local towOwner,towBeam,towHook,towEnd
		local lockedUntil=0
		local towPrompt
		local collision={}
		for _,part in container:GetDescendants() do
			if part:IsA("BasePart") then collision[part]=part.CanCollide end
		end
		local function releaseTow()
			local state=towOwner and actions.state(towOwner)
			if state then
				state.towing=false
				actions.towSpeed(towOwner,state,1)
			end
			if towBeam then towBeam:Destroy() end
			if towHook then towHook:Destroy() end
			if towEnd then towEnd:Destroy() end
			towOwner,towBeam,towHook,towEnd=nil,nil,nil,nil
			container:PivotTo(containerHome)
			for part,solid in collision do part.CanCollide=solid end
		end
		local function helper(position)
			for _,member in Players:GetPlayers() do
				if member==towOwner then continue end
				local state=actions.state(member)
				local root=state and state.biome==id and not state.travelling and actions.root(member)
				if root and (root.Position-position).Magnitude<=10 then return member,state end
			end
		end
		towPrompt=connect("Tow Coupling",function(player)
			if towOwner or os.clock()<lockedUntil then return end
			local root=actions.root(player)
			if not root then return end
			towOwner=player
			actions.state(player).towing=true
			towHook=Instance.new("Attachment")
			towHook.Parent=root
			towEnd=Instance.new("Attachment")
			towEnd.Position=Vector3.new(0,1.98,-3.94)
			towEnd.Parent=container.PrimaryPart
			towBeam=Instance.new("Beam")
			towBeam.Attachment0=towHook
			towBeam.Attachment1=towEnd
			towBeam.Width0=.105
			towBeam.Width1=.105
			towBeam.Color=ColorSequence.new(Color3.fromRGB(246,192,87))
			towBeam.LightEmission=.45
			towBeam.Parent=container.PrimaryPart
			for part in collision do part.CanCollide=false end
			actions.notify(player,"world.ceres.tow")
		end)
		connect("Tow Terminal",function(player,state,point)
			if player~=towOwner then actions.notify(player,"world.ceres.empty"); return end
			if (container:GetPivot().Position-point.Position).Magnitude>14 then return end
			if not actions.reward(player,state,id) then return end
			local member,other=helper(container:GetPivot().Position)
			if member and actions.reward(member,other,id) then actions.notify(member,"world.ceres.delivered") end
			lockedUntil=os.clock()+28
			releaseTow()
			actions.fx("ceres","Local Breakdown")
			actions.notify(player,"world.ceres.delivered")
		end)
		local stop=tick(function(now,step)
			towPrompt.Enabled=not towOwner and now>=lockedUntil
			if towOwner then
				local state=actions.state(towOwner)
				local root=actions.root(towOwner)
				local pivot=container:GetPivot()
				local offset=root and root.Position-pivot.Position
				if not state or state.biome~="ceres" or state.travelling or not root or offset.Magnitude>22 then
					local owner=towOwner
					releaseTow()
					if state and state.biome=="ceres" and not state.travelling and root then
						actions.notify(owner,"world.ceres.reconnect")
					end
				else
					local assisted=helper(pivot.Position)~=nil
					actions.towSpeed(towOwner,state,if assisted then .95 else .6)
					local horizontal=Vector3.new(offset.X,0,offset.Z)
					if horizontal.Magnitude>5.8 then
						-- Match ordinary walking speed as the cable stretches, then catch up
						-- gradually. Keep slack at rest and the original disconnect distance.
						local slack=horizontal.Magnitude-5.8
						local speed=if assisted then 19 else 12
						local move=math.min(speed*step,slack)
						local position=pivot.Position+horizontal.Unit*move
						container:PivotTo(CFrame.lookAt(position, position+horizontal.Unit))
					end
				end
			end
		end)
		return function()
			stop()
			releaseTow()
		end
	elseif id=="europa" then
		local iceReady={}
		local caches={}
		for i=1,4 do
			local key="Frozen Gather "..i
			local point=region:WaitForChild(key)
			local prompt=connect(key,function(player,state)
				if os.clock()<(iceReady[i] or 0) then actions.notify(player,"world.europa.cooldown"); return end
				actions.remote:FireClient(player,"ice","europa",i)
			end)
			caches[i]={point,prompt}
		end
		local connection=actions.remote.OnServerEvent:Connect(function(player,command,i,choice)
			if command~="ice" or type(i)~="number" or i%1~=0 or i<1 or i>4 then return end
			local state=actions.state(player)
			if not state or state.biome~="europa" or state.travelling then return end
			local point,prompt=table.unpack(caches[i])
			if not actions.near(player,point,prompt) then return end
			if os.clock()<(iceReady[i] or 0) then actions.notify(player,"world.europa.cooldown"); return end
			if choice=="take" then
				if state.frozenSample then actions.notify(player,"world.europa.held"); return end
				state.frozenSample=true
				iceReady[i]=os.clock()+25
				actions.notify(player,"world.europa.picked")
			elseif choice=="chip" and actions.chip(player,point) then
				iceReady[i]=os.clock()+18
			end
		end)
		connect("Thaw Terminal",function(player,state)
			if state.thawing then actions.notify(player,"world.europa.processing"); return end
			if not state.frozenSample then actions.notify(player,"world.europa.empty"); return end
			state.frozenSample=false
			state.thawing=true
			actions.fx("europa","Local Thaw")
			actions.notify(player,"world.europa.processing")
			task.delay(18,function()
				state.thawing=nil
				if actions.reward(player,state,id) then actions.notify(player,"world.europa.thawed") end
			end)
		end)
		return function() connection:Disconnect() end
	else
		local titan=region
		local boat=titan:WaitForChild("Dispatch Pontoon")
		local stations={titan:WaitForChild("Pontoon Station 1"),titan:WaitForChild("Pontoon Station 2")}
		local signals={titan:WaitForChild("Dock Signal 1"),titan:WaitForChild("Dock Signal 2")}
		local prompts={}
		local indicators={{},{}}
		for i=1,2 do
			local signal=signals[i]
			for number=1,3 do
			indicators[i][number]=signal:FindFirstChild("Cargo "..number)
			end
		end
		local dock=1
		local depart=os.clock()+42
		local voyage
		local freight={}
		for j=1,3 do
			local pallet=boat:FindFirstChild("Freight "..j)
			if pallet then freight[j]=pallet:GetChildren() end
		end
		local function displayFreight(count)
			for j,parts in freight do
				local visible=j<=count
				for _,part in parts do
					part.Transparency=if visible then 0 else 1
					part.CanCollide=visible and part.Name=="Case"
					part.CanQuery=visible
				end
			end
		end
		local boxes=3
		local lastBoxCount={-1,-1}
		local function showAvailable(i,num)
			if lastBoxCount[i]==num then return end
			lastBoxCount[i]=num
			prompts[i].Enabled=num>0
			signals[i].Color=if num>0 then Color3.fromRGB(255,172,78) else Color3.fromRGB(67,82,80)
			for n,lens in indicators[i] do
				lens.Color=if n<=num then Color3.fromRGB(255,172,78) else Color3.fromRGB(44,59,61)
				lens.Material=if n<=num then Enum.Material.Neon else Enum.Material.Metal
			end
		end
		for i=1,2 do
			prompts[i]=connect("Dock Unload "..i,function(player,state,point)
				if voyage or i~=dock or boxes<=0 then actions.notify(player,"world.titan.wait"); return end
				if not actions.reward(player,state,id) then return end
				boxes-=1
				displayFreight(boxes)
				showAvailable(i,boxes)
				actions.notify(player,"world.titan.unloaded",boxes)
			end)
		end

		showAvailable(1,boxes)
		showAvailable(2,0)
		return tick(function(now)
			if now>=depart and not voyage then
				voyage=now
				boxes=0
			end
			if voyage then
				local fraction=math.clamp((now-voyage)/13,0,1)
				local easing=fraction*fraction*(3-2*fraction)
				boat:PivotTo(stations[dock].CFrame:Lerp(stations[3-dock].CFrame,easing))
				if fraction>=1 then
					dock=3-dock
					voyage=nil
					depart=now+42
					boxes=3
					displayFreight(boxes)
				end
			end
			for i=1,2 do
				showAvailable(i,if not voyage and i==dock then boxes else 0)
			end
		end)
	end
end

return Outposts
