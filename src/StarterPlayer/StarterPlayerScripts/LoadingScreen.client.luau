local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TextService = game:GetService("TextService")
local Ui = require(script.Parent:WaitForChild("Ui"))
local UITheme = require(script.Parent:WaitForChild("UITheme"))
local I18n = require(script.Parent:WaitForChild("I18n"))
local UiSession = require(script.Parent:WaitForChild("UiSession"))

local screen = Ui.screen("Entrance",100)
local bg = Instance.new("Frame")
bg.Size = UDim2.fromScale(1,1)
bg.BackgroundColor3 = Ui.dark
bg.BackgroundTransparency = .55
bg.BorderSizePixel = 0
bg.Parent = Ui.backdrop(screen)

local box = UITheme.CreateWindow(screen,"Loading",UDim2.fromOffset(410,313))
box.AnchorPoint = Vector2.new(.5,.5)
box.Position = UDim2.fromScale(.5,.5)
Ui.scaleWithViewport(box,410,313)
local gold = Ui.frame(box,27,28,30,3,Ui.amber)
Ui.corner(gold,2)
local title = Ui.label(box,27,45,356,42,"",{heading=true,size=36})
local zone = Ui.label(box,28,89,354,19,"",{color=Ui.muted})
local status = Ui.label(box,27,135,356,23,"")
local progress = Ui.bar(box,27,161,356,6)
local choose = Ui.label(box,27,185,356,20,"",{color=Ui.muted})
Ui.languagePicker(box,27,211,356)
local continue = Ui.button(box,27,261,356,36,"",{skin="orange"})
ReplicatedFirst:RemoveDefaultLoadingScreen()

local ready, incomplete = false,false
local stage = "load.server"
local done,total = 0,0
local function render()
	title.Text = I18n.t("game")
	zone.Text = I18n.t("biome")
	status.Text = if stage=="load.content" then I18n.t(stage,done,total) else I18n.t(stage)
	choose.Text = I18n.t("load.language")
	continue.Text = I18n.t("continue")
	continue.Active = ready
	continue.Interactable = ready
	continue.Selectable = ready
	progress.Size = UDim2.fromScale(if ready then 1 elseif total > 0 then done/total else 0, 1)
end
I18n.Changed:Connect(render)
render()

continue.Activated:Connect(function()
	if not ready or UiSession.started then
		return
	end
	I18n.save()
	UiSession.start()
	screen:Destroy()
end)

-- ContentProvider reads the asset type from the instance and its content property.
-- SurfaceAppearance and MaterialVariant are streamed by Roblox and cannot be preloaded here.
local preloadProperties = {
	MeshPart={"MeshId","TextureID"}, SpecialMesh={"MeshId","TextureId"},
	Decal={"Texture"}, Texture={"Texture"}, ImageLabel={"Image"}, ImageButton={"Image"},
	Sound={"SoundId"}, Animation={"AnimationId"}, ParticleEmitter={"Texture"}, Beam={"Texture"}, Trail={"Texture"},
	Shirt={"ShirtTemplate"}, Pants={"PantsTemplate"}, ShirtGraphic={"Graphic"},
	Sky={"SkyboxBk","SkyboxDn","SkyboxFt","SkyboxLf","SkyboxRt","SkyboxUp","SunTextureId","MoonTextureId"},
}

local fonts = {UITheme.Heading, UITheme.Body, Enum.Font.Gotham, Enum.Font.GothamBold, Enum.Font.GothamMedium}
local families = {}
for _, font in fonts do
	local family = Font.fromEnum(font).Family
	if not table.find(families,family) then table.insert(families,family) end
end

local function collectTargets(roots)
	local targets, seen = {}, {}
	for _, root in roots do
		for _, instance in root:GetDescendants() do
			local class = instance.ClassName
			local properties = preloadProperties[class]
			if not properties then
				continue
			end
			local fields = { class }
			for _, property in properties do
				local id = instance[property]
				if type(id) == "string" and id ~= "" and id ~= "rbxassetid://0" then
					table.insert(fields,property)
					table.insert(fields,id)
				end
			end
			if #fields > 1 then
				local key = table.concat(fields,"|")
				if not seen[key] then
					seen[key] = true
					table.insert(targets,instance)
				end
			end
		end
	end
	return targets
end

local function preloadBatches(targets, onBatch, canContinue)
	local batchSize = 24
	for first=1,#targets,batchSize do
		if not canContinue() then
			return
		end
		local last = math.min(first+batchSize-1,#targets)
		local batch = table.move(targets,first,last,1,{})
		local failed = false
		local ok = pcall(function()
			ContentProvider:PreloadAsync(batch,function(_,status)
				if status ~= Enum.AssetFetchStatus.Success then
					failed = true
				end
			end)
		end)
		if canContinue() then
			onBatch(last, failed or not ok)
		end
	end
end

task.spawn(function()
	local deadline = os.clock()+28
	local yard = workspace:WaitForChild("ScrapWorld",20)
	while (not yard or not yard:GetAttribute("AssetsResolved") or not ReplicatedStorage:FindFirstChild("WorldReady"))
		and os.clock()<deadline do
		task.wait(.12)
	end
	incomplete = not yard or not yard:GetAttribute("AssetsResolved") or not ReplicatedStorage:FindFirstChild("WorldReady")
	if yard then
		for _, name in {"Fence","Mountain"} do
			if yard:GetAttribute("Asset_"..name) ~= "imported" then incomplete = true end
		end
	end
	local roots = {Lighting, SoundService, ReplicatedStorage}
	if yard then
		for _, name in {"ImportedAssets", "Stations", "ScrapYard", "Yard Prototype Assets"} do
			local section = yard:FindFirstChild(name)
			if section then table.insert(roots, section) end
		end
	end
	local targets = collectTargets(roots)
	total = #families+#targets
	stage = "load.content"
	render()

	if total>0 then
		local finished = false
		task.spawn(function()
			local function report(loaded,failed)
				done = loaded
				incomplete = incomplete or failed
				render()
			end
			local function loading() return not ready end
			preloadBatches(families,report,loading)
			-- Measure both alphabets to load the actual weight of each font family.
			local sample = Instance.new("GetTextBoundsParams")
			sample.Text = "Магнит Magnet 0123456789"
			for _, font in fonts do
				if ready then break end
				sample.Font = Font.fromEnum(font)
				local ok = pcall(TextService.GetTextBoundsAsync,TextService,sample)
				if not ready and not ok then incomplete = true end
			end
			sample:Destroy()
			preloadBatches(targets,function(loaded,failed)
				report(#families+loaded,failed)
			end,loading)
			finished = true
		end)
		local expiry = os.clock()+17
		while not finished and os.clock()<expiry do
			task.wait(.12)
		end
		incomplete = incomplete or not finished
	end
	ready = true
	stage = if incomplete then "load.partial" else "load.ready"
	render()
end)
