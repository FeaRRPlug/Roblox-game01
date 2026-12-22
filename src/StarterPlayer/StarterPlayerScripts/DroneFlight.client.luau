local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Session = require(script.Parent:WaitForChild("UiSession"))
local DroneModels = require(script.Parent:WaitForChild("DroneModels"))
local Yard = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("YardActivities"))

local formations = {}
local flightScreens = {flight=true, campaignFlight=true, marsFlight=true}
local function clear(player)
	local group = formations[player]
	if not group then return end
	if group.station then group.station.model:Destroy() end
	if group.research then group.research.model:Destroy() end
	formations[player] = nil
end
Players.PlayerRemoving:Connect(clear)

local function equip(current, id, rank, frame)
	if current and current.id == id and current.rank == rank then return current end
	if current then current.model:Destroy() end
	if not id then return nil end

	local model = DroneModels.create(id,rank)
	if not model then return nil end
	local pivot = model:GetPivot()
	local rotors = {}
	for _, name in {"Rotor L","Rotor R"} do
		local rotor = model:FindFirstChild(name)
		if rotor then
			local relative = pivot:ToObjectSpace(rotor:GetPivot())
			table.insert(rotors,{
				model=rotor, hub=CFrame.new(relative.Position), rest=relative.Rotation,
				direction=if name=="Rotor L" then 1 else -1,
			})
		end
	end
	model:PivotTo(frame)
	model.Parent = workspace
	return {id=id, rank=rank, model=model, rotors=rotors}
end

local function fly(drone, frame, spin)
	if not drone then return end
	drone.model:PivotTo(frame)
	if not spin then return end
	for _, rotor in drone.rotors do
		-- Spin about aircraft up, independent of the spindle's imported axis.
		rotor.model:PivotTo(frame * rotor.hub * CFrame.Angles(0,spin*rotor.direction,0) * rotor.rest)
	end
end

local function follow(player, camera, dt, now, animate)
	local station = player:GetAttribute("YardDrone")
	local level = player:GetAttribute("ResearchDroneLevel") or 0
	if not Yard.DroneById[station] then station = nil end
	if not station and level == 0 then
		clear(player)
		return
	end

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local group = formations[player]
	local range = if group then 150 else 135
	if not root or (root.Position-camera.Position).Magnitude > range then
		clear(player)
		return
	end

	local position = root.Position
	local look = root.CFrame.LookVector
	local yaw = math.atan2(-look.X,-look.Z)
	if not group then
		group = {position=position, yaw=yaw, pitch=0, bank=0, phase=player.UserId%97}
		formations[player] = group
	end
	-- Smooth one shared frame, so neither drone cuts through the player on a U-turn.
	local delta = position-group.position
	if delta.Magnitude > 36 or dt > .3 then
		group.position, group.yaw = position, yaw
		group.pitch, group.bank = 0, 0
	else
		local turn = math.atan2(math.sin(yaw-group.yaw),math.cos(yaw-group.yaw))
		local ease = 1-math.exp(-9*dt)
		group.position += delta*ease
		group.yaw += math.clamp(turn*(1-math.exp(-6*dt)),-4*dt,4*dt)
		group.pitch += (math.clamp(-delta:Dot(look)*.055,-.15,.12)-group.pitch)*ease
		group.bank += (math.clamp(turn*.23,-.22,.22)-group.bank)*ease
	end

	local base = CFrame.new(group.position)*CFrame.Angles(0,group.yaw,0)
	local tilt = if animate then CFrame.Angles(group.pitch,0,group.bank) else CFrame.identity
	local phase = now*2.35 + group.phase
	local bob = if animate then .19*math.sin(phase) else 0
	local right = base*CFrame.new(4.45,1.95+bob,3.55)*tilt
	local left = base*CFrame.new(-4.05,2.25-bob,3.15)*tilt
	local target=player:GetAttribute("DroneTarget")
	if target and (target-position).Magnitude>500 then target=nil end
	local destination=if target then target+Vector3.yAxis*(2.5+bob) else left.Position
	local start=group.scout or left.Position
	if (start-position).Magnitude>500 then start=left.Position end
	if target~=group.target then
		group.target=target
		group.from=start
		group.duration=math.max(.6,(destination-start).Magnitude/Yard.ResearchDroneSpeed)
		group.departed=now
	end
	if group.from then
		local t=math.clamp((now-group.departed)/group.duration,0,1)
		local heading=destination-group.from
		local arc=math.min(18,heading.Magnitude*.2)*4*t*(1-t)
		local point=group.from:Lerp(destination,t*t*(3-2*t))+Vector3.yAxis*arc
		local flat=Vector3.new(heading.X,0,heading.Z)
		local rotation=if flat.Magnitude>.1 then CFrame.lookAt(Vector3.zero,flat) else left.Rotation
		left=CFrame.new(point)*rotation:Lerp(left.Rotation,if target then 0 else t*t)
		if t>=1 and not target then group.from=nil end
	end
	group.scout=left.Position
	group.station = equip(group.station,station,player:GetAttribute("YardDroneLevel") or 1,right)
	group.research = equip(group.research,if level>0 then "research" else nil,level,left)
	local spin = if animate then (now*15 + group.phase)%(2*math.pi) else nil
	fly(group.station,right,spin)
	fly(group.research,left,spin)
end

RunService.PreRender:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera or not Session.started or flightScreens[Session.modal] then
		for player in formations do clear(player) end
		return
	end
	local animate = Session.effects and not GuiService.ReducedMotionEnabled
	local now = time()
	for _, player in Players:GetPlayers() do
		follow(player,camera.CFrame,dt,now,animate)
	end
end)
