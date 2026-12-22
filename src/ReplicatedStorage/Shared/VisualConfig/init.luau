--!strict
-- Visual settings only. All cycle lengths are in seconds.
local VisualConfig = {
	Quality = "Auto", -- Auto, Low, Medium, Ultra
	Mood = "Cycle", -- Cycle, Copper, Blue
	Hold = 480,
	Transition = 120,
	Saturation = 1,
	ShadowBrightness = 1,
	Exposure = 0,
	Bloom = true,
	BloomIntensity = .18,
	BloomThreshold = 1.43,
	BloomSize = 20,
	SunRays = true,
	Clouds = true, -- Ultra only
	CloudCover = {earth=.31, venus=.67, titan=.52},
	SunSize = {earth=10, mars=7, venus=12, ceres=5, europa=3, titan=2},
	Particles = true,
	Skyline = true, -- Gate dressing on Low, full industrial valley on Medium and Ultra.
	FreightTrain = true, -- Motion follows the particle and reduced-motion settings.
	PlanetScenery = true,
	GroundFog = true,
	-- Local mist beyond the outpost perimeter. Opacity is per layer.
	Mist = {
		mars = {color={241,137,94}, opacity=.49, height=48},
		venus = {color={255,192,60}, opacity=.72, height=70},
		ceres = {color={159,143,197}, opacity=.29, height=29},
		europa = {color={194,233,255}, opacity=.56, height=47},
		titan = {color={206,115,119}, opacity=.59, height=46},
	},
	Materials = true, -- See Surfaces.model.json for texture IDs and tile sizes.
	Sky = {
		SkyboxBk = 6444884337, SkyboxFt = 6444884337, SkyboxLf = 6444884337,
		SkyboxRt = 6444884337, SkyboxUp = 6412503613, SkyboxDn = 6444884785,
		SunTextureId = 6196665106, MoonTextureId = 6444320592,
	},
	Smoke = "rbxasset://textures/particles/smoke_main.dds",
	Spark = "rbxasset://textures/particles/sparkles_main.dds",
	-- Copper and blue-hour endpoints. Ambient is the outdoor shadow fill.
	Worlds = {
		earth = {
			air={209,220,236}, dusk={124,140,200}, decay={238,166,108}, horizon={173,101,124},
			ambient={94,112,139}, blue={77,94,142}, tint={255,248,237}, nightTint={220,232,255},
			sun={49,26,9}, bounce={12,7,5}, clock=16.48, late=18.16, latitude=32,
			brightness=2.65, evening=1.65, exposure=-.13, contrast=.105, saturation=.13,
			density=.245, haze=1.16, glare=.22, rays=.045, dust={255,208,139},
		},
		mars = {
			planet={189,95,60}, air={245,172,121}, dusk={165,127,162}, decay={170,79,49}, horizon={159,73,71},
			ambient={145,108,94}, blue={103,88,124}, tint={255,236,215}, nightTint={242,224,255},
			sun={53,22,6}, bounce={24,8,4}, clock=16.3, late=18.08, latitude=23,
			brightness=2.36, evening=1.55, exposure=-.08, contrast=.09, saturation=.08,
			density=.31, haze=1.52, glare=.17, rays=.032, dust={255,155,94},
		},
		venus = {
			planet={219,158,76}, air={248,208,120}, dusk={199,158,108}, decay={167,108,49}, horizon={152,89,65},
			ambient={155,137,100}, blue={124,103,92}, tint={255,241,199}, nightTint={255,219,192},
			sun={51,35,8}, bounce={19,11,4}, clock=14.85, late=17.65, latitude=38,
			brightness=1.95, evening=1.48, exposure=-.08, contrast=.065, saturation=.02,
			density=.414, haze=2.55, glare=.24, rays=.022, dust={255,214,106},
		},
		ceres = {
			planet={155,156,177}, air={142,154,193}, dusk={65,70,113}, decay={66,73,108}, horizon={46,49,82},
			ambient={105,110,141}, blue={87,90,122}, tint={233,239,255}, nightTint={222,227,255},
			sun={11,12,24}, bounce={6,6,14}, clock=15.9, late=18.32, latitude=12,
			brightness=2.4, evening=1.41, exposure=-.04, contrast=.14, saturation=-.18,
			density=.085, haze=.32, glare=.035, rays=0, dust={205,216,255},
		},
		europa = {
			planet={189,219,239}, air={183,226,250}, dusk={95,158,210}, decay={85,144,191}, horizon={80,97,163},
			ambient={115,150,179}, blue={80,117,166}, tint={224,248,255}, nightTint={202,229,255},
			sun={16,28,40}, bounce={6,16,24}, clock=14.5, late=17.96, latitude=43,
			brightness=2.32, evening=1.46, exposure=-.22, contrast=.085, saturation=.04,
			density=.214, haze=1.05, glare=.145, rays=.036, dust={208,247,255},
		},
		titan = {
			planet={222,159,82}, air={222,167,119}, dusk={161,120,138}, decay={128,79,56}, horizon={110,74,89},
			ambient={141,112,93}, blue={108,91,117}, tint={255,231,201}, nightTint={246,215,223},
			sun={47,19,6}, bounce={20,10,5}, clock=16.32, late=18.1, latitude=29,
			brightness=1.92, evening=1.35, exposure=.01, contrast=.08, saturation=-.035,
			density=.374, haze=2.31, glare=.085, rays=.016, dust={232,157,92},
		},
	},
}

function VisualConfig.phase(now: number): number
	if VisualConfig.Mood == "Copper" then return 0 end
	if VisualConfig.Mood == "Blue" then return 1 end
	local duration = math.max(1, VisualConfig.Transition)
	local half = VisualConfig.Hold + duration
	local t = now % (2 * half)
	local x = math.clamp((t % half - VisualConfig.Hold) / duration, 0, 1)
	local eased = x*x*(3-2*x)
	return if t < half then eased else 1-eased
end

function VisualConfig.quality(saved: number, touch: boolean): number
	if VisualConfig.Quality == "Low" then return 1 end
	if VisualConfig.Quality == "Medium" then return 2 end
	if VisualConfig.Quality == "Ultra" then return 3 end
	if saved == 0 then return if touch then 1 else 2 end
	return if saved <= 3 then 1 elseif saved <= 7 then 2 else 3
end

return table.freeze(VisualConfig)
