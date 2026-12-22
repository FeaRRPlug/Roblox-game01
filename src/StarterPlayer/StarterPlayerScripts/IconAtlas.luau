local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EncodingService = game:GetService("EncodingService")
local AssetService = game:GetService("AssetService")

-- assets/UIIcons.png, six columns of 80px cells including transparent gutters.
local cells = {
	"magnet", "radius", "cap", "force", "income", "press",
	"luck", "impulse", "drone", "dismantle", "automation", "overload",
	"pressEngineering", "movement", "launch", "growth", "settings", "research",
	"collection", "shop", "orders", "target", "effects", "play",
	"square", "triangle", "circle", "full", "low", "snow",
	"ice", "coin", "workshop", "language", "invite", "close",
}

local function loadAtlas()
	local data = ReplicatedStorage:WaitForChild("IconAtlasData")
	-- A published copy of assets/UIIcons.png works without EditableImage permission.
	local uploaded = data:WaitForChild("UploadedAtlasId", 2)
	if uploaded and uploaded.Value > 0 then
		return Content.fromUri("rbxassetid://" .. uploaded.Value)
	end
	local parts = {}
	for index = 0, 10 do
		parts[index + 1] = data:WaitForChild(string.format("%03d", index)).Value
	end
	local compressed = EncodingService:Base64Decode(buffer.fromstring(table.concat(parts)))
	local pixels = EncodingService:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
	local size = Vector2.new(480, 480)
	local image
	-- The previous server's textures can still be releasing during a teleport.
	for attempt=1,3 do
		image=AssetService:CreateEditableImage({Size=size})
		if image then break end
		if attempt<3 then task.wait(.35*attempt) end
	end
	if not image then return nil end
	image:WritePixelsBuffer(Vector2.zero, size, pixels)
	return Content.fromObject(image)
end

-- ModuleScript shares one image across screens. Keep the geometric glyphs on restricted clients.
local ok, content = pcall(loadAtlas)
if not ok or not content then warn("[Magnet] HUD icon fallback",content or "image allocation failed") end
return function(parent, kind, size, position)
	if not ok or not content then return nil end
	local index = table.find(cells, kind)
	if not index then return nil end
	local cell = index - 1
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.AnchorPoint = Vector2.new(.5, .5)
	icon.Position = position
	icon.Size = UDim2.fromOffset(size, size)
	icon.ImageContent = content
	icon.ImageRectSize = Vector2.new(80, 80)
	icon.ImageRectOffset = Vector2.new(cell % 6, math.floor(cell / 6)) * 80
	icon.Parent = parent
	return icon
end
