local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local FlightData = require(Shared:WaitForChild("FlightData"))
local Gait = require(Shared:WaitForChild("BoardingGait"))
local scenery = ReplicatedStorage:WaitForChild("FlightScenery")

local Rig = {}
local stageOffset = Vector3.new(2340, 810, -2270)
local down = Vector3.new(0, -15, 0)

local function hideLocalCharacter()
	local player = Players.LocalPlayer
	local saved = {}
	local added
	local function hide(part)
		if (part:IsA("BasePart") or part:IsA("Decal")) and saved[part]==nil then
			saved[part] = part.Transparency
			part.Transparency = 1
		end
	end
	local function watch(character)
		if added then added:Disconnect() end
		added = character.DescendantAdded:Connect(hide)
		for _,part in character:GetDescendants() do hide(part) end
	end
	local spawned = player.CharacterAdded:Connect(watch)
	if player.Character then watch(player.Character) end
	return function()
		spawned:Disconnect()
		if added then added:Disconnect() end
		for part,alpha in saved do
			if part.Parent then part.Transparency = alpha end
		end
	end
end

local hideCount=0
local revealLocalCharacter
function Rig.hideLocalCharacter()
	if hideCount==0 then revealLocalCharacter=hideLocalCharacter() end
	hideCount+=1
	local released=false
	return function()
		if released then return end
		released=true
		hideCount-=1
		if hideCount==0 then
			revealLocalCharacter()
			revealLocalCharacter=nil
		end
	end
end

function Rig.snapshot(ids)
	local manifest = {models = {}, players = {}}
	if not ids or #ids == 0 then ids = {Players.LocalPlayer.UserId} end
	for index, id in ids do
		if index > FlightData.SeatCount then break end
		local player = Players:GetPlayerByUserId(id)
		local character = player and player.Character
		if character then
			local archivable = character.Archivable
			character.Archivable = true
			local ok, copy = pcall(character.Clone, character)
			character.Archivable = archivable
			if ok and copy then
				manifest.models[index] = copy
				manifest.players[index] = character
			end
		end
	end
	return manifest
end

function Rig.clearSnapshot(manifest)
	for _, copy in manifest.models do copy:Destroy() end
end

local function halfHeight(frame, size)
	return (math.abs(frame.RightVector.Y) * size.X + math.abs(frame.UpVector.Y) * size.Y
		+ math.abs(frame.LookVector.Y) * size.Z) / 2
end

local function bulkyAccessory(part)
	local accessory = part:FindFirstAncestorWhichIsA("Accessory")
	if not accessory then return false end
	local size = part.Size
	return math.max(size.X, size.Y, size.Z) > 4.5
		and (accessory.AccessoryType == Enum.AccessoryType.Back
		or accessory.Name:lower():find("wing", 1, true) ~= nil)
end

local function limitDoorway(actor, root)
	local bottom, top, halfWidth = 0, 0, 0
	for _, part in actor:GetChildren() do
		if part:IsA("BasePart") then
			local relative = root.CFrame:ToObjectSpace(part.CFrame)
			local half = halfHeight(relative, part.Size)
			bottom = math.min(bottom, relative.Position.Y - half)
			top = math.max(top, relative.Position.Y + half)
			halfWidth = math.max(halfWidth, math.abs(relative.Position.X) + part.Size.X / 2)
		end
	end
	local scale = math.min(1, 5.38 / math.max(top - bottom, 1), 1.97 / math.max(halfWidth, 1))
	if scale < 1 then actor:ScaleTo(actor:GetScale() * scale) end
end

local function cloneActor(template, parent, seated)
	local actor = template:Clone()
	local root = actor:FindFirstChild("HumanoidRootPart")
	if not root then
		actor:Destroy()
		return nil
	end
	actor.PrimaryPart = root
	if not seated then limitDoorway(actor, root) end
	local joints, parts, byChild = {}, {}, {}
	local chains = {[-1] = {}, [1] = {}}
	for _, part in actor:GetDescendants() do
		if part:IsA("BaseScript") or part:IsA("Animator") or part:IsA("Sound")
			or part:IsA("ParticleEmitter") or part:IsA("BillboardGui") or part:IsA("Trail") then
			part:Destroy()
		elseif part:IsA("BasePart") then
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Anchored = not seated or part == root
			part.LocalTransparencyModifier = 0
			if bulkyAccessory(part) then part.Transparency = 1 end
			table.insert(parts, part)
		elseif (part:IsA("Motor6D") and part.Part0 and part.Part1) or
			(not seated and part.ClassName=="AnimationConstraint" and part.Attachment0 and part.Attachment1) then
			local drive=part
			if part:IsA("Motor6D") then
				part.Transform=CFrame.identity
			else
				drive={Part0=part.Attachment0.Parent,Part1=part.Attachment1.Parent,C0=part.Attachment0.CFrame,C1=part.Attachment1.CFrame}
			end
			local key = (part.Name.." "..drive.Part1.Name):lower()
			local side = if key:find("left", 1, true) then -1 else 1
			local kind = if key:find("hip", 1, true) then "hip"
				elseif key:find("knee", 1, true) then "knee"
				elseif key:find("ankle", 1, true) then "ankle"
				elseif key:find("shoulder", 1, true) then "shoulder"
				elseif key:find("elbow", 1, true) then "elbow" else nil
			local joint = {motor = drive, origin = drive.C0, offset = drive.C1, side = side, kind = kind}
			byChild[drive.Part1] = joint
			if kind then
				chains[side][kind] = joint
				table.insert(joints, joint)
			end
		elseif part:IsA("Humanoid") then
			part.AutoRotate = false
			part.PlatformStand = true
			part.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end

	local cache = {[root] = CFrame.identity}
	local function neutral(part)
		if cache[part] then return cache[part] end
		local edge = byChild[part]
		local result = if edge then neutral(edge.motor.Part0) * edge.origin * edge.offset:Inverse()
			else root.CFrame:ToObjectSpace(part.CFrame)
		cache[part] = result
		return result
	end

	local legs, clearance = {}, 0
	for _, side in {-1, 1} do
		local chain = chains[side]
		if chain.hip then
			local last = chain.ankle or chain.hip
			local foot = last.motor.Part1
			chain.foot = foot
			chain.neutralFoot = neutral(foot)
			chain.neutralTorso = neutral(chain.hip.motor.Part0)
			chain.side = side
			chain.width = foot.Size.X
			chain.depth = foot.Size.Z
			if chain.knee and chain.ankle then
				chain.upperLength = (chain.hip.offset.Position - chain.knee.origin.Position).Magnitude
				chain.lowerLength = (chain.knee.offset.Position - chain.ankle.origin.Position).Magnitude
				chain.ankleJunction = chain.neutralFoot * chain.ankle.offset
			end
			clearance = math.max(clearance, halfHeight(chain.neutralFoot, foot.Size) - chain.neutralFoot.Position.Y)
			table.insert(legs, chain)
		end
	end
	local humanoid = actor:FindFirstChildOfClass("Humanoid")
	local isR6 = humanoid and humanoid.RigType == Enum.HumanoidRigType.R6
	if clearance < .5 then clearance = if humanoid then math.max(2.6, humanoid.HipHeight + root.Size.Y / 2) else 2.85 end
	local seatOffset = root.Size.Y / 2 + (if isR6 then .19 else -.12)
	-- For the cinematic, drive an anchored copy in parent-to-child order.
	-- No cached Model:PivotTo offsets or avatar animator can overwrite the gait.
	local links={}
	if not seated then
		for _,w in actor:GetDescendants() do
			if w:IsA("Weld") and w.Part0 and w.Part1 then
				local child,parentPart=w.Part0,w.Part1
				local c0,c1=w.C1,w.C0
				if child.Parent==actor then child,parentPart=parentPart,child;c0,c1=c1,c0 end
				if not byChild[child] and child~=root then byChild[child]={motor={Part0=parentPart,C0=c0,C1=c1}} end
			end
		end
		local seen={[root]=true}
		local function attach(piece)
			if seen[piece] then return end
			seen[piece]=true
			local joint=byChild[piece]
			local motor=joint and joint.motor
			if motor and motor.Part0 and motor.Part0:IsDescendantOf(actor) then
				attach(motor.Part0)
				table.insert(links,{piece,motor.Part0,motor,motor.C1:Inverse()})
			else
				table.insert(links,{piece,root,{C0=root.CFrame:ToObjectSpace(piece.CFrame)},CFrame.identity})
			end
		end
		for _,piece in parts do attach(piece) end
	end
	actor.Parent = parent
	return {root=root,links=links,model = actor, joints = joints, clearance = clearance, seatOffset = seatOffset, parts = parts, legs = legs}
end

local function angle(joint, radians)
	joint.motor.C0 = CFrame.new(joint.origin.Position) * CFrame.Angles(radians, 0, 0) * joint.origin.Rotation
end

local function poseSeated(actor)
	for _, joint in actor.joints do
		local kind = joint.kind
		angle(joint, if kind == "hip" then 1.38 elseif kind == "knee" then -1.32
			elseif kind == "elbow" then .44 elseif kind == "shoulder" then -.23 else 0)
	end
end

local function rotateLink(frame, pivot, from, to)
	local a, b = from.Unit, to.Unit
	local axis = a:Cross(b)
	local dot = math.clamp(a:Dot(b), -1, 1)
	if axis.Magnitude < .0001 then
		if dot > 0 then return frame end
		axis = a:Cross(if math.abs(a.X) < .7 then Vector3.xAxis else Vector3.zAxis)
	end
	local rotation = CFrame.fromAxisAngle(axis.Unit, math.acos(dot))
	return CFrame.new(pivot) * rotation * (frame - pivot)
end

local function solveLeg(leg, root, goal)
	local hip, knee, ankle = leg.hip, leg.knee, leg.ankle
	local torso = root * leg.neutralTorso
	local socket = torso * hip.origin
	local h = socket.Position
	local upperRest = socket * hip.offset:Inverse()
	if knee and ankle and leg.upperLength>.05 and leg.lowerLength>.05 then
		local neutralFoot = root * leg.neutralFoot
		local ankleOffset = neutralFoot:VectorToWorldSpace(ankle.offset.Position)
		local target = goal + ankleOffset + Vector3.new(0, halfHeight(neutralFoot, leg.foot.Size), 0)
		local k, a = Gait.bend(h, target, leg.upperLength, leg.lowerLength, root.LookVector)
		local kneeRest = (upperRest * knee.origin).Position
		local upper = rotateLink(upperRest, h, kneeRest - h, k - h)
		local lowerRest = upper * knee.origin * knee.offset:Inverse()
		local ankleRest = (lowerRest * ankle.origin).Position
		local lower = rotateLink(lowerRest, k, ankleRest - k, a - k)
		local foot = CFrame.new(a) * neutralFoot.Rotation * CFrame.new(-ankle.offset.Position)
		hip.motor.C0 = torso:ToObjectSpace(upper * hip.offset)
		knee.motor.C0 = upper:ToObjectSpace(lower * knee.offset)
		ankle.motor.C0 = lower:ToObjectSpace(foot * ankle.offset)
		return foot
	end

	-- R6 has no knee or ankle, so the complete leg swings about its hip.
	local sole = upperRest:PointToWorldSpace(Vector3.new(0, -leg.foot.Size.Y / 2, 0))
	local legFrame = rotateLink(upperRest, h, sole - h, goal - h)
	hip.motor.C0 = torso:ToObjectSpace(legFrame * hip.offset)
	return legFrame
end

function Rig.board(station, manifest)
	local guide = station:WaitForChild("Crew Boarding Gantry")
	local lift = guide:WaitForChild("Crew Lift")
	local deck = lift:WaitForChild("Diamond plate deck")
	local airlock = station:WaitForChild("Rocket"):WaitForChild("Upper"):WaitForChild("Crew Airlock")
	local surfaces = RaycastParams.new()
	surfaces.FilterType = Enum.RaycastFilterType.Include
	surfaces.FilterDescendantsInstances = {guide:WaitForChild("Boarding Stair Treads"),
		guide:WaitForChild("Grated access bridge"), airlock:WaitForChild("Diamond plate threshold")}
	local shot = Instance.new("Folder")
	shot.Name = "CrewBoarding"
	shot.Parent = workspace

	local actors, hidden = {}, {}
	for index = 1, FlightData.SeatCount do
		local template = manifest.models[index]
		if template then
			local actor = cloneActor(template, shot, false)
			if actor then
				actors[index] = actor
				for _, obj in manifest.players[index]:GetDescendants() do
					if obj:IsA("BasePart") then
						hidden[obj] = obj.LocalTransparencyModifier
						obj.LocalTransparencyModifier = 1
					end
				end
			end
		end
	end
	local basis=station:FindFirstChild("Site frame")
	local frame=if basis then basis.CFrame else CFrame.identity
	local function mark(k) return frame:PointToObjectSpace(guide:WaitForChild(k).Position) end
	return {
		frame=frame,shot = shot, actors = actors, hidden = hidden, sizes = deck.Size, surfaces = surfaces,
		apron = guide:WaitForChild("Boarding Apron Datum").Position.Y,
		home = mark("Lift Home"),
		dock = mark("Lift Dock"),
		merge = mark("Entry Merge"),
		entry = mark("Hatch Approach"),
		inside = mark("Inside Hatch"),
	}
end

local function heightAt(board, platform, x, z)
	-- The lift's analytically sampled height remains synchronized with the crew's path.
	if math.abs(x - platform.X) <= board.sizes.X / 2 + .014
		and math.abs(z - platform.Z) <= board.sizes.Z / 2 + .02 then
		return platform.Y + board.sizes.Y / 2
	end
	local above = board.frame:PointToWorldSpace(Vector3.new(x, platform.Y + 4, z))
	local hit = workspace:Raycast(above, down, board.surfaces)
	if hit then return hit.Position.Y end
	return if z < platform.Z then platform.Y + board.sizes.Y / 2 else board.apron
end

local function animateWalk(actor, distance, travel, locate, board, platform)
	local x, z = locate(distance)
	local y = heightAt(board, platform, x, z)
	local rootHeight = y + actor.clearance
	local goals, arm = {}, 0
	for _, leg in actor.legs do
		local stride = math.clamp(actor.clearance * 1.04, 1.8, 3.15)
		local t, lift, sway = Gait.step(distance, travel, stride, leg.side)
		local fx, fz = locate(t)
		fx += leg.neutralFoot.Position.X
		fz += leg.neutralFoot.Position.Z
		local half = math.min(.48, leg.depth * .42)
		local surface = math.max(heightAt(board, platform, fx, fz),
			heightAt(board, platform, fx, fz - half), heightAt(board, platform, fx, fz + half))
		goals[leg] = Vector3.new(fx, surface + lift + .024, fz)
		if leg.side == -1 then arm = sway end
	end
	-- Bent supporting knees provide room for a raised foot, with only a tiny toe clearance when standing.
	local envelope = math.clamp(math.min(distance, travel - distance) / .6, 0, 1)
	local stepPhase=distance/math.clamp(actor.clearance*1.04,1.8,3.15)*2*math.pi
	local bob=.088*math.cos(2*stepPhase)*envelope
	local root=CFrame.new(x+.082*math.sin(stepPhase)*envelope,rootHeight-.16*envelope+bob,z)
	local correction = 0
	for leg, goal in goals do
		local foot = solveLeg(leg, root, goal)
		local sole = foot.Position.Y - halfHeight(foot, leg.foot.Size)
		local surface = heightAt(board, platform, foot.Position.X, foot.Position.Z)
		correction = math.max(correction, surface + .024 - sole)
	end
	actor.root.CFrame=board.frame*(root+Vector3.new(0,correction,0))
	for _, joint in actor.joints do
		if joint.kind == "shoulder" or joint.kind == "elbow" then
			angle(joint, if joint.kind == "shoulder" then -.51 * arm * joint.side else .17 * math.abs(arm))
		end
	end
	for _,edge in actor.links do
		edge[1].CFrame=edge[2].CFrame*edge[3].C0*edge[4]
	end
end

-- Sweep a small near-plane volume. Transparent scenery and actors are
-- skipped, and alternate camera positions keep the subject in frame.
function Rig.safeView(eye,target,exclude)
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	local ignored=table.clone(exclude or {})
	if Players.LocalPlayer.Character then table.insert(ignored,Players.LocalPlayer.Character) end
	local delta=eye-target
	if delta.Magnitude<.01 then return CFrame.new(eye) end
	local best,score=eye,0
	for _,yaw in {0,.45,-.45,.95,-.95} do
		local dir=CFrame.Angles(0,yaw,0):VectorToWorldSpace(delta)
		if yaw~=0 then dir+=Vector3.new(0,delta.Magnitude*.2,0) end
		local length=dir.Magnitude
		for k=1,7 do
			params.FilterDescendantsInstances=ignored
			local hit=workspace:Spherecast(target,.65,dir,params)
			if not hit then break end
			if hit.Instance:IsA("BasePart") and (hit.Instance.Transparency>=.65 or hit.Instance.LocalTransparencyModifier>=.9) then
				table.insert(ignored,hit.Instance)
			else
				length=math.max(.15,hit.Distance-.35)
				break
			end
		end
		if length>score then best,score=target+dir.Unit*length,length end
		if length>=dir.Magnitude*.88 then break end
	end
	return CFrame.lookAt(best,target)
end

function Rig.boardFrame(board, t, camera)
	local lift = FlightData.boarding(t)
	local position = board.home:Lerp(board.dock, lift)
	for index, actor in board.actors do
		local approach = FlightData.approach(t, index)
		local enter = FlightData.enter(t, index)
		local row = math.floor((index - 1) / 2)
		local side = if (index - 1) % 2 == 0 then -1 else 1
		local lane = side * 1.31
		local startZ = position.Z + row * 2.45 - 1.06
		if enter > 0 then
			local travel = startZ - board.inside.Z
			local function locate(d)
				local z = startZ - d
				local gather = FlightData.ease(d, 0, math.max(1.0, startZ - board.merge.Z))
				return position.X + lane * (1 - gather), z
			end
			animateWalk(actor, enter * travel, travel, locate, board, position)
		else
			local travel = 13.31
			local function locate(d)
				return position.X + lane, startZ + travel - d
			end
			animateWalk(actor, approach * travel, travel, locate, board, position)
		end
		local fade = FlightData.ease(enter, .79, .98)
		if actor.fade ~= fade then
			actor.fade = fade
			for _, part in actor.parts do part.LocalTransparencyModifier = fade end
		end
	end

	local settle = FlightData.ease(t, 6.10, 7.93)
	local walking=1-FlightData.ease(t,1.33,3.6)
	local approach=FlightData.approach(t,1)
	local lead=walking*(12.25-13.31*approach)
	local eye=position+Vector3.new(15.8-4.1*settle-5*walking,7.9-2.25*settle-3.1*walking,16.3-3.2*settle-10.5*walking+lead)
	local targetZ = position.Z + (board.entry.Z - position.Z) * (.28 + .36 * settle)
	local target=board.frame:PointToWorldSpace(Vector3.new(position.X,position.Y+2.12+.49*settle-2.05*walking*(1-approach),targetZ*(1-walking)+(position.Z+lead)*walking))
	eye=board.frame:PointToWorldSpace(eye)
	camera.Focus = CFrame.new(target)
	camera.CFrame = Rig.safeView(eye,target,{board.shot})
end

function Rig.clearBoard(board)
	for part, transparency in board.hidden do
		if part.Parent then part.LocalTransparencyModifier = transparency end
	end
	board.shot:Destroy()
end

function Rig.cabin(manifest)
	local set = scenery:WaitForChild("Cabin"):Clone()
	set.Name = "LocalLaunchCabin"
	set:PivotTo(set:GetPivot() + stageOffset)
	set.Parent = workspace
	local mark = set:WaitForChild("Anchors")
	for index = 1, FlightData.SeatCount do
		local template = manifest.models[index]
		if template then
			local actor = cloneActor(template, set, true)
			if actor then
				local seat = mark:WaitForChild("Seat " .. index)
				actor.model:PivotTo(CFrame.new(seat.Position + Vector3.new(0, actor.seatOffset, 0)))
				poseSeated(actor)
			end
		end
	end
	return set
end

function Rig.cabinFrame(camera, elapsed, effects)
	local size = camera.ViewportSize
	local aspect = if size.Y > 0 then size.X / size.Y else 1.6
	local portrait = 1 - math.clamp((aspect - .44) / .95, 0, 1)
	local eye, target, fov
	if elapsed < 1.62 then
		local glide = FlightData.ease(elapsed, 0, 1.62)
		eye = Vector3.new(.45 - .38 * glide, 4.43, 5.65 - .53 * glide)
		target = Vector3.new(0, 2.49, -4.85 - .24 * glide)
		fov = 58
	else
		local glide = FlightData.ease(elapsed, 1.62, 5.8)
		eye = Vector3.new(-.18 + .34 * glide, 3.90 + .32 * portrait - .12 * glide, -7.14 + .14 * glide - 2.14 * portrait)
		target = Vector3.new(0, 2.56, 1.2 + .40 * glide)
		fov = 66
	end
	if effects and elapsed > FlightData.CabinHoldTime + 2.45 then
		eye += Vector3.new(.018 * math.sin(elapsed * 38), .022 * math.sin(elapsed * 57), 0)
	end
	camera.FieldOfView = math.clamp(math.deg(2 * math.atan(math.tan(math.rad(fov / 2)) * 1.49 / math.max(.4, aspect))), 43, 118)
	camera.Focus = CFrame.new(stageOffset + target)
	camera.CFrame = CFrame.lookAt(stageOffset + eye, stageOffset + target)
end

return Rig
