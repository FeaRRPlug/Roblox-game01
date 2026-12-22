-- Client-only art. Build offscreen in stages and swap only when a complete set is ready.
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage").Shared.VisualConfig)
local Session = require(script.Parent:WaitForChild("UiSession"))
local gates = require(script:WaitForChild("Gates"))
local plants = require(script:WaitForChild("Plants"))
local valley = require(script:WaitForChild("Valley"))
local railway = require(script:WaitForChild("Railway"))
local Earth = {}
local original = {}
local oldTrees = {["Dead trunk"]=true, ["Dry limb"]=true, ["Broken tip"]=true}
local scene, pending, trainConnection
local active, moving = false, false

local function replacing()
	return active and scene and scene.quality >= 2
end

function Earth.register(item)
	local parent = item.Parent
	if not parent or (scene and parent == scene.root) or not item:IsA("BasePart") or original[item] then return end
	local old = parent.Name == "Perimeter" and oldTrees[item.Name]
		or parent.Name == "MountainFallback"
		or (item:FindFirstAncestor("Mountain") and item:FindFirstAncestor("ImportedAssets"))
	if not old or not item:FindFirstAncestor("ScrapWorld") then return end
	original[item] = item.LocalTransparencyModifier
	if replacing() then item.LocalTransparencyModifier = 1 end
end

function Earth.remove(item)
	if original[item] then
		item.LocalTransparencyModifier = original[item]
		original[item] = nil
	end
end

local function show()
	if not scene then return end
	scene.root.Parent = if active then workspace else nil
	local hide = replacing()
	for part, alpha in original do part.LocalTransparencyModifier = if hide then 1 else alpha end
	for _, fx in scene.stacks do
		fx.Enabled = moving and active
		if not fx.Enabled then fx:Clear() end
	end
	if trainConnection then
		trainConnection:Disconnect()
		trainConnection = nil
	end
	if active and moving and scene.advance and Config.FreightTrain then
		local elapsed = 0
		trainConnection = RunService.Heartbeat:Connect(function(dt)
			if not Session.started or Session.modal then return end
			elapsed += dt
			if elapsed >= 1/30 then
				scene.advance(elapsed)
				elapsed = 0
			end
		end)
	end
end

local function build(nextScene, steam)
	if pending ~= nextScene then return end
	local root, origin = nextScene.root, nextScene.origin
	local ultra = nextScene.quality == 3
	gates(root,origin,nextScene.quality >= 2)
	if nextScene.quality >= 2 then
		task.wait()
		if pending ~= nextScene then return end
		plants(root,origin,function(rim, color)
			-- Cylinders have a rotated local X axis. Emit vertically in world space.
			local outlet = Instance.new("Attachment")
			outlet.CFrame = rim.CFrame:ToObjectSpace(CFrame.new(rim.Position + Vector3.yAxis))
			outlet.Parent = rim
			table.insert(nextScene.stacks,steam(outlet,color,true))
		end,ultra)
		task.wait()
		if pending ~= nextScene then return end
		valley(root,origin,ultra)
		task.wait()
		if pending ~= nextScene then return end
		nextScene.advance = railway(root,origin,ultra)
	end
	if scene then scene.root:Destroy() end
	scene, pending = nextScene, nil
	show()
end

function Earth.update(origin, quality, particles, steam)
	active = Config.Skyline and origin ~= nil
	moving = particles
	if pending and (not active or pending.quality ~= quality or pending.origin ~= origin) then
		pending.root:Destroy()
		pending = nil
	end
	if active and not pending and (not scene or scene.quality ~= quality or scene.origin ~= origin) then
		pending = {root=Instance.new("Folder"),quality=quality,origin=origin,stacks={}}
		pending.root.Name = "Earth scenery"
		task.defer(build,pending,steam)
	end
	show()
end

return Earth
