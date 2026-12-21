local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Ui = require(script.Parent:WaitForChild("Ui"))
local UITheme = require(script.Parent:WaitForChild("UITheme"))
local I18n = require(script.Parent:WaitForChild("I18n"))
local UiSession = require(script.Parent:WaitForChild("UiSession"))

local fonts = {UITheme.Heading, UITheme.Body, UITheme.Action, Font.fromEnum(Enum.Font.Gotham),
	Font.fromEnum(Enum.Font.GothamBold), Font.fromEnum(Enum.Font.GothamMedium)}
local fontLoadFailed = false
-- Warm the exact faces and weights before revealing the entrance.
local sample = Instance.new("GetTextBoundsParams")
sample.Text = "Магнит Magnet 0123456789"
for _, font in fonts do
	sample.Font = font
	local ok = pcall(TextService.GetTextBoundsAsync, TextService, sample)
	fontLoadFailed = fontLoadFailed or not ok
end
sample:Destroy()

local box,title,status,progress,finish=Ui.loading("Entrance",100,310)
title.Text = "MAGNET JUNKYARD"
local continue = Ui.button(box,30,99,272,46,"",{size=19,skin="orange",striped=false,id="entrance.continue",
	source=UITheme.Template("5. Главное меню", "Кнопка: Продолжить", "Поверхность")})
local settings = Ui.button(box,30,154,272,41,"",{size=17,id="entrance.settings"})
UITheme.ButtonIcon(continue, "play")
UITheme.ButtonIcon(settings, "settings")
settings.Activated:Connect(function() UiSession.show("settings") end)
Ui.languagePicker(box,30,204,272,"entrance.language",nil,true)
local group=box.Parent
local profile=UITheme.CreateWindow(group,"ProfileStatus",UDim2.fromOffset(332,190),40)
profile.Position=UDim2.fromOffset(4,64)
local profileTitle=Ui.label(profile,17,8,296,32,"",{heading=true,size=23})
local profileSource=UITheme.Template("29. Загрузка профиля","Прогресс загрузки")
local profileBody=Ui.plate(profile,14,53,304,76,profileSource)
local profileStatus=Ui.label(profileBody,9,6,286,62,"",{center=true,size=16})
local profileFill,profileTrack=Ui.bar(profile,24,142,284,9)
local dismiss=Ui.button(profile,54,138,224,40,"",{skin="orange",striped=false,id="profile.dismiss"})
local profileReady,profileFailed,profileDismissed=false,false,false
local function renderProfile()
	profile.Visible=not profileReady and not profileDismissed
	box.Visible=not profile.Visible
	profileTitle.Text=I18n.t(if profileFailed then "profile.error" else "profile.loading")
	profileStatus.Text=I18n.t(if profileFailed then "profile.retrying" else "profile.wait")
	profileBody.InnerRim.UIStroke.Color=if profileFailed then Ui.amber else UITheme.Colors.Mint
	profileTrack.Visible=not profileFailed
	profileFill.Size=UDim2.fromScale(0,1)
	dismiss.Visible=profileFailed
	dismiss.Text=I18n.t("ui.close")
end
dismiss.Activated:Connect(function()
	profileDismissed=true
	renderProfile()
end)
local profileConnection=ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("StateUpdate").OnClientEvent:Connect(function(state)
	profileReady=state.rebirthReady==true
	profileFailed=not profileReady and state.saveStatus=="unavailable"
	renderProfile()
end)
ReplicatedStorage.Remotes:WaitForChild("StateRequest"):FireServer()
local settingsChanged = UiSession.Changed:Connect(function()
	group.Visible = UiSession.modal ~= "settings"
end)
group.Destroying:Once(function() settingsChanged:Disconnect() end)
ReplicatedFirst:RemoveDefaultLoadingScreen()

local ready, incomplete = false,false
local stage = "load.server"
local done,total = 0,0
local function render()
	settings.Text = I18n.t("settings")
	status.Text = if stage=="load.content" then I18n.t(stage,done,total) else I18n.t(stage)
	continue.Text = I18n.t("continue")
	continue.Active = ready
	continue.Interactable = ready
	continue.Selectable = ready
	progress(if ready then 1 elseif total > 0 then done/total else .08)
	renderProfile()
end
local languageChanged=I18n.Changed:Connect(render)
render()

continue.Activated:Connect(function()
	if not ready or UiSession.started then
		return
	end
	I18n.save()
	UiSession.start()
	languageChanged:Disconnect()
	profileConnection:Disconnect()
	finish()
end)

-- ContentProvider reads the asset type from the instance and its content property.
-- SurfaceAppearance and MaterialVariant are streamed by Roblox and cannot be preloaded here.
local preloadProperties = {
	MeshPart={"MeshId","TextureID"}, SpecialMesh={"MeshId","TextureId"},
	Decal={"Texture"}, Texture={"Texture"}, ImageLabel={"Image"}, ImageButton={"Image"},
	Animation={"AnimationId"}, ParticleEmitter={"Texture"}, Beam={"Texture"}, Trail={"Texture"},
	Shirt={"ShirtTemplate"}, Pants={"PantsTemplate"}, ShirtGraphic={"Graphic"},
	Sky={"SkyboxBk","SkyboxDn","SkyboxFt","SkyboxLf","SkyboxRt","SkyboxUp","SunTextureId","MoonTextureId"},
}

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
	incomplete = fontLoadFailed or not yard or not yard:GetAttribute("AssetsResolved")
		or not ReplicatedStorage:FindFirstChild("WorldReady")
	if yard then
		for _, name in {"Fence","Mountain"} do
			if yard:GetAttribute("Asset_"..name) ~= "imported" then incomplete = true end
		end
	end
	local roots = {Lighting, ReplicatedStorage}
	if yard then
		for _, name in {"ImportedAssets", "Stations", "ScrapYard", "Yard Prototype Assets"} do
			local section = yard:FindFirstChild(name)
			if section then table.insert(roots, section) end
		end
	end
	local targets = collectTargets(roots)
	total = #fonts+#targets
	done = #fonts
	stage = "load.content"
	render()

	if #targets>0 then
		local finished = false
		task.spawn(function()
			local function report(loaded,failed)
				done = loaded
				incomplete = incomplete or failed
				render()
			end
			local function loading() return not ready end
			preloadBatches(targets,function(loaded,failed)
				report(#fonts+loaded,failed)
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
