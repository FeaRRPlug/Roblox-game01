local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Collection = require(script.Parent:WaitForChild("CollectionUI"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local UITheme = require(script.Parent:WaitForChild("UITheme"))
local UiSession = require(script.Parent:WaitForChild("UiSession"))
local I18n = require(script.Parent:WaitForChild("I18n"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Yard = require(Shared:WaitForChild("YardActivities"))
local ScrapData = require(Shared:WaitForChild("ScrapData"))
local ScrapModel = require(Shared:WaitForChild("ScrapModel"))
local request = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("YardRequest")
local drones = ReplicatedStorage:WaitForChild("Yard Drone Models")
local world = workspace:WaitForChild("ScrapWorld")
local area = world:WaitForChild("Yard Activities")

local gui = Ui.screen("YardStations", 42)
local contracts = Ui.modal(gui, "yardContracts", 484, 409)
local dronePanel = Ui.modal(gui, "yardDrones", 484, 477)
local contractTitle = Ui.label(contracts, 18, 8, 412, 32, "", {heading=true, size=24})
local contractInfo = Ui.label(contracts, 21, 50, 440, 26, "", {size=13, color=Ui.muted})
local contractMessage = Ui.label(contracts, 22, 378, 440, 21, "", {size=13, color=Ui.amber})
local droneTitle = Ui.label(dronePanel, 18, 8, 412, 32, "", {heading=true, size=24})
local droneInfo = Ui.label(dronePanel, 22, 51, 440, 27, "", {size=14, color=Ui.muted})
local droneMessage = Ui.label(dronePanel, 22, 444, 440, 22, "", {size=13, color=Ui.amber})

local function droneModel(id, level)
	local model = drones:WaitForChild(id):Clone()
	for _,rank in {2,3,5,10,15} do
		local module = model:FindFirstChild("Level "..rank)
		if module and level < rank then module:Destroy() end
	end
	return model
end

local function mountDrone(view, id, level)
	local old = view:FindFirstChildOfClass("Model")
	if old then old:Destroy() end
	local model = droneModel(id, level)
	model.Parent = view
	view.CurrentCamera.FieldOfView = 35
	view.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(3.1, 3.8, -9.8), Vector3.new(0, .22, 0))
	return model
end

local state = {}
local contractRows, droneRows = {}, {}
local function fetch(verb, id)
	request:FireServer(verb, id)
end
for i, job in Yard.Contracts do
	local row = Ui.plate(contracts, 18, 83 + (i-1)*96, 448, 89,
		UITheme.Template("17. Контракты", "Контракт: Сбор"))
	local name = Ui.label(row, 13, 7, 269, 26, "", {heading=true, size=18})
	local hint = Ui.label(row, 13, 34, 278, 22, "", {size=13, color=Ui.muted})
	local progress = Ui.label(row, 13, 56, 277, 19, "", {size=13, color=Ui.amber})
	local action = Ui.button(row, 302, 26, 132, 37, "", {size=14, skin="orange"})
	UITheme.RegisterElement("yardContracts.action."..job.id, action)
	contractRows[job.id] = {name=name, hint=hint, progress=progress, action=action}
	action.Activated:Connect(function()
		local existing = state.yardContracts and state.yardContracts[job.id]
		if not existing then
			fetch("accept", job.id)
		elseif not existing.claimed and existing.count >= job.goal then
			fetch("claim", job.id)
		end
	end)
end
for i, d in Yard.Drones do
	local row = Ui.plate(dronePanel, 18, 83 + (i-1)*119, 448, 112)
	local view = Collection.viewport(row, 6, 9, 126, 94)
	local name = Ui.label(row, 137, 13, 157, 26, "", {heading=true, size=20})
	local level = Ui.label(row, 137, 40, 154, 22, "", {size=15, color=Ui.amber})
	local bonus = Ui.label(row, 137, 66, 154, 35, "", {size=15})
	bonus.TextWrapped = true
	local action = Ui.button(row, 296, 11, 140, 40, "", {size=15, skin="orange", enabled=false})
	local upgrade = Ui.button(row, 296, 59, 140, 40, "", {size=15, skin="orange", enabled=false})
	UITheme.RegisterElement("yardDrones.action."..d.id, action)
	UITheme.RegisterElement("yardDrones.upgrade."..d.id, upgrade)
	droneRows[d.id] = {view=view, name=name, level=level, bonus=bonus, action=action, upgrade=upgrade}
	action.Activated:Connect(function()
		if action.Interactable then fetch("drone", d.id) end
	end)
	upgrade.Activated:Connect(function()
		if upgrade.Interactable then fetch("droneUpgrade", d.id) end
	end)
end

local flashKey, flashArg
local flashSerial = 0

local function refresh()
	if UiSession.modal ~= "yardContracts" and UiSession.modal ~= "yardDrones" then return end
	contractTitle.Text = I18n.t("yard.contracts")
	contractInfo.Text = I18n.t("yard.daily")
	droneTitle.Text = I18n.t("tutorial.drones")
	local coins = state.rebirthCoins or 0
	droneInfo.Text = I18n.t("yard.wallet", coins)
	local feedback = flashKey and (if flashArg then I18n.t(flashKey,flashArg) else I18n.t(flashKey)) or ""
	contractMessage.Text, droneMessage.Text = feedback, feedback
	for _, job in Yard.Contracts do
		local data = state.yardContracts and state.yardContracts[job.id]
		local row = contractRows[job.id]
		row.name.Text = I18n.t("yard.contract."..job.id)
		row.hint.Text = I18n.t("yard.hint."..job.id, job.goal)
		row.progress.Text = I18n.t("yard.contractProgress", data and data.count or 0, job.goal, job.reward)
		local ready = data and data.count >= job.goal
		row.action.Text = I18n.t(if not data then "yard.accept" elseif data.claimed then "yard.claimed"
			elseif ready then "yard.claim" else "yard.inProgress")
		local canAct = state.rebirthReady == true and (not data or (ready and not data.claimed))
		row.action.Interactable = canAct
		row.action.Selectable = canAct
	end
	for _, d in Yard.Drones do
		local row = droneRows[d.id]
		local owned = state.rebirthOwned or {}
		local level = Yard.droneLevel(d, owned)
		local cost = d.upgradeCosts[level]
		local active = state.yardDrone == d.id
		local locked=level>=Yard.PreOrbitDroneLevel and not state.orbitCleared
		local rank = math.max(1,level)
		local value = d.values[rank] * (if d.stat == "income" or d.stat == "sort" then 100 else 1)
		row.name.Text = I18n.t("yard.drone."..d.id)
		row.level.Text = I18n.t("yard.droneLevel",rank,#d.values)
		row.bonus.Text = I18n.t("yard.bonus."..d.id,value)
		row.action.Text = if active then I18n.t("yard.active") elseif level>0
			then I18n.t("yard.equip") else I18n.t("yard.hatch", d.cost)
		local canAct = state.rebirthReady == true and not active and (level > 0 or coins >= d.cost)
		row.action.Interactable = canAct
		row.action.Selectable = canAct
		row.upgrade.Visible = level > 0
		local canUpgrade = state.rebirthReady == true and cost ~= nil and not locked and coins >= cost
		row.upgrade.Interactable = canUpgrade
		row.upgrade.Selectable = canUpgrade
		row.upgrade.Text = if locked then I18n.t("yard.orbitFirst") elseif cost then I18n.t("yard.droneUpgrade",cost) else I18n.t("yard.droneMax")
		if UiSession.modal == "yardDrones" and row.mounted ~= rank then
			mountDrone(row.view,d.id,rank)
			row.mounted = rank
		end
	end
end

local caseArea = area:WaitForChild("Collection")
local exhibits = {}
local function display()
	local occupied={}
	for _, id in ScrapData.Order do
		local data=ScrapData.Types[id]
		local slot=if data.unique then id else data.rarity
		local count=state.scrapCollection and state.scrapCollection[id] or 0
		if count>0 and not occupied[slot] then
			occupied[slot]=true
			local root=caseArea:FindFirstChild("Display "..slot)
			if root and not exhibits[slot] then
				local specimen=ScrapModel.create(id)
				local bounds,size=specimen:GetBoundingBox()
				specimen:ScaleTo(specimen:GetScale()*(2.65/math.max(size.X,size.Y,size.Z)))
				bounds,size=specimen:GetBoundingBox()
				local height=specimen:GetPivot().Position.Y-bounds.Position.Y+size.Y/2
				specimen:PivotTo(CFrame.new(root.Position+Vector3.new(0,height+.02,0))*CFrame.Angles(0,.58,0))
				specimen.Parent=caseArea
				exhibits[slot]=specimen
			end
		end
	end
end

local renamePrompts
local YardUI = {}
function YardUI.setState(nextState)
	local prior, priorLevel = state.yardDrone, state.yardDroneLevel
	state = nextState
	if state.message and (state.message:match("^yard%.") or
		((UiSession.modal == "yardContracts" or UiSession.modal == "yardDrones") and state.message:match("^rebirth%."))) then
		flashSerial += 1
		local serial = flashSerial
		flashKey, flashArg = state.message, state.messageArg
		task.delay(3, function()
			if flashSerial == serial then flashKey, flashArg = nil, nil; refresh() end
		end)
		if state.yardDrone and UiSession.effects then
			if prior ~= state.yardDrone then Ui.flash(droneRows[state.yardDrone].action)
			elseif priorLevel ~= state.yardDroneLevel then Ui.flash(droneRows[state.yardDrone].upgrade) end
		end
	end
	display()
	
	if UiSession.modal == "yardContracts" or UiSession.modal == "yardDrones" then refresh() end
end

local localizedPrompts = {
	["Contract Desk Prompt"] = {"yard.open", "yard.contracts"},
	["Drone Terminal Prompt"] = {"yard.open", "tutorial.drones"},
	["Collection Terminal Prompt"] = {"yard.open", "yard.collection"},
	["Sorting Terminal Prompt"] = {"refinery.open", "refinery.title"},
}
renamePrompts = function()
	for _, prompt in area:GetDescendants() do
		local keys = prompt:IsA("ProximityPrompt") and localizedPrompts[prompt.Name]
		if keys then
			prompt.ActionText=I18n.t(keys[1])
			prompt.ObjectText = I18n.t(keys[2])
		end
	end
end
local prompts = game:GetService("ProximityPromptService")
local function isDock(prompt)
	if prompt.Name~="Outpost Drones Prompt" then return false end
	local pad=prompt:FindFirstAncestor("Drone service pad")
	local region=pad and pad.Parent
	return region and region.Parent==workspace:FindFirstChild("Other Destinations")
		and state.biome==region.Name
end
local function translateDock(prompt)
	if prompt.Name=="Contract Desk Prompt" or prompt.Name=="Collection Terminal Prompt" then
		local keys = localizedPrompts[prompt.Name]
		prompt.ActionText=I18n.t("yard.open")
		prompt.ObjectText=I18n.t(keys[2])
	elseif isDock(prompt) or prompt.Name=="Mars Drones Prompt" or prompt.Name=="Drone Terminal Prompt" then
		prompt.ActionText=I18n.t("yard.open")
		prompt.ObjectText=I18n.t("tutorial.drones")
	end
end
prompts.PromptShown:Connect(translateDock)
I18n.Changed:Connect(function()
	local maps=workspace:FindFirstChild("Other Destinations")
	local here=maps and state.biome and maps:FindFirstChild(state.biome)
	local dock=here and here:FindFirstChild("Drone service pad")
	local prompt=dock and dock:FindFirstChild("Outpost Drones Prompt",true)
	if prompt then translateDock(prompt) end
end)
prompts.PromptTriggered:Connect(function(prompt, player)
	if player ~= Players.LocalPlayer or not UiSession.started or UiSession.modal then return end
	if isDock(prompt) then
		UiSession.show("yardDrones")
		return
	end
	if prompt.Name=="Contract Desk Prompt" and (prompt:GetAttribute("ContractWorld")==state.biome
		or (state.biome=="earth" and prompt:IsDescendantOf(area))) then
		UiSession.show("yardContracts")
		return
	end
	if prompt.Name=="Collection Terminal Prompt" and state.biome and (prompt:GetAttribute("CollectionWorld")==state.biome
		or (state.biome=="earth" and prompt:IsDescendantOf(area))) then
		Collection.open()
		return
	end
	if not prompt:IsDescendantOf(area) then return end
	if prompt.Name == "Drone Terminal Prompt" then
		UiSession.show("yardDrones")
	end
end)

local companions = {}
local timer = 0
RunService.RenderStepped:Connect(function(dt)
	timer += dt
	if timer < 1/30 then return end
	local step = timer
	timer = 0
	local camera = workspace.CurrentCamera
	if not camera then return end
	for _, p in Players:GetPlayers() do
		local id = p:GetAttribute("YardDrone")
		local rank = p:GetAttribute("YardDroneLevel") or 1
		local rootPart = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local visible = rootPart and Yard.DroneById[id] and UiSession.started and UiSession.modal ~= "flight"
			and (rootPart.Position - camera.CFrame.Position).Magnitude < 135
		local old = companions[p]
		if old and (not visible or old.id ~= id or old.rank ~= rank) then
			old.model:Destroy()
			old = nil
			companions[p] = nil
		end
		if visible then
			local target = rootPart.CFrame * CFrame.new(4.0, 1.65 + .22*math.sin(time()*3 + p.UserId), 3.55)
			if not old then
				local model = droneModel(id,rank)
				model:PivotTo(target)
				model.Parent = world
				old = {model=model,id=id,rank=rank,left=model:FindFirstChild("Rotor L"),right=model:FindFirstChild("Rotor R")}
				companions[p] = old
			else
				old.model:PivotTo(old.model:GetPivot():Lerp(target, 1 - math.exp(-7*step)))
			end
			if UiSession.effects then
				old.left:PivotTo(old.left:GetPivot()*CFrame.Angles(0, step*20, 0))
				old.right:PivotTo(old.right:GetPivot()*CFrame.Angles(0, -step*20, 0))
			end
		end
	end
end)
Players.PlayerRemoving:Connect(function(player)
	local old = companions[player]
	if old then old.model:Destroy(); companions[player] = nil end
end)
UiSession.Changed:Connect(refresh)
I18n.Changed:Connect(function() renamePrompts(); refresh() end)
renamePrompts()
refresh()

return YardUI
