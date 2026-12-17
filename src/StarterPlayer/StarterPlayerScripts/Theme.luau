local AssetService=game:GetService("AssetService")
local EncodingService=game:GetService("EncodingService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local specification=require(script.Parent:WaitForChild("SkinRegions"))

local Theme={
	ink=Color3.fromRGB(248,232,206),
	muted=Color3.fromRGB(213,190,154),
	dark=Color3.fromRGB(33,28,25),
	paper=Color3.fromRGB(57,47,38),
	inset=Color3.fromRGB(78,55,41),
	line=Color3.fromRGB(142,92,55),
	amber=Color3.fromRGB(250,163,58),
	amberInk=Color3.fromRGB(35,21,12),
	green=Color3.fromRGB(222,207,146),
	shop=specification.shop,
}

local atlasContent
local imageHandle
local uploaded
local started=false
local ready=false
local atlasReady=Instance.new("BindableEvent")

local function prepare()
	if ready then return end
	if started then
		atlasReady.Event:Wait()
		return
	end
	started=true
	local image
	local ok,result=pcall(function()
		local staged=ReplicatedStorage:WaitForChild("HudSkinData",4)
		if not staged then return nil end
		local custom=staged:WaitForChild("UploadedAtlasId",2)
		if custom and custom.Value>0 then
			uploaded="rbxassetid://"..custom.Value
			return nil
		end
		local parts={}
		local expires=os.clock()+4
		for i=0,specification.chunks-1 do
			local key=string.format("%03d",i)
			local chunk=staged:FindFirstChild(key) or staged:WaitForChild(key,math.max(0,expires-os.clock()))
			if not chunk or not chunk:IsA("StringValue") then return nil end
			parts[#parts+1]=chunk.Value
		end
		local pixels=EncodingService:DecompressBuffer(
			EncodingService:Base64Decode(buffer.fromstring(table.concat(parts))),
			Enum.CompressionAlgorithm.Zstd)
		local size=Vector2.new(specification.width,specification.height)
		if buffer.len(pixels)~=size.X*size.Y*4 then return nil end
		image=AssetService:CreateEditableImage({Size=size})
		if not image then return nil end
		image:WritePixelsBuffer(Vector2.zero,size,pixels)
		return Content.fromObject(image)
	end)
	if ok and result then
		imageHandle=image
		atlasContent=result
	elseif image then
		image:Destroy()
	end
	ready=true
	atlasReady:Fire()
end

function Theme.available()
	prepare()
	return atlasContent~=nil or uploaded~=nil
end

local function degradeToGeometry()
	atlasContent=nil
	imageHandle=nil
	uploaded=nil
end

function Theme.gradient(frame,a,b,angle)
	local gradient=Instance.new("UIGradient")
	gradient.Color=ColorSequence.new(a,b)
	gradient.Rotation=angle or 35
	gradient.Parent=frame
	return gradient
end

local function decoration(parent,name,tint,pos,size)
	local frame=Instance.new("Frame")
	frame.Name=name
	frame.BackgroundColor3=tint
	frame.BorderSizePixel=0
	frame.Position=pos
	frame.Size=size
	frame.ZIndex=parent.ZIndex
	frame.Parent=parent
	return frame
end

local function fallback(parent,style,pad)
	local outer=decoration(parent,"MetalSkin",Color3.fromRGB(40,23,15),UDim2.fromScale(0,0),UDim2.fromScale(1,1))
	local outline=Instance.new("UIStroke")
	outline.Color=if style=="orange" then Color3.fromRGB(214,126,56) else Color3.fromRGB(115,72,48)
	outline.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
	outline.Thickness=1
	outline.Parent=outer
	local p=math.min(pad,8)
	local curve=Instance.new("UICorner")
	curve.CornerRadius=UDim.new(0,p)
	curve.Parent=outer
	local inside=decoration(outer,"MetalFace",Color3.new(1,1,1),
		UDim2.fromOffset(3,3),UDim2.new(1,-6,1,-6))
	local corner=curve:Clone()
	corner.CornerRadius=UDim.new(0,math.max(1,p-2))
	corner.Parent=inside
	if style=="orange" then
		Theme.gradient(inside,Color3.fromRGB(255,172,49),Color3.fromRGB(178,77,24),29)
	else
		Theme.gradient(inside,Color3.fromRGB(75,54,40),Color3.fromRGB(34,30,27),35)
	end
	for _,sides in {{0,0},{1,0},{0,1},{1,1}} do
		local x,y=sides[1],sides[2]
		local bolt=decoration(outer,"Bolt",Color3.fromRGB(50,32,21),
			UDim2.new(x,if x==0 then 5 else -12,y,if y==0 then 5 else -12),UDim2.fromOffset(7,7))
		local round=Instance.new("UICorner")
		round.CornerRadius=UDim.new(1,0)
		round.Parent=bolt
		Theme.gradient(bolt,Color3.fromRGB(157,122,93),Color3.fromRGB(60,40,28),58)
	end
	parent.BackgroundTransparency=1
	return outer
end

local function sprite(holder,x,y,w,h,placement,size)
	local image=Instance.new("ImageLabel")
	image.Name="Texture"
	image.Position=placement
	image.Size=size
	image.BackgroundTransparency=1
	image.ZIndex=holder.ZIndex
	image.ImageRectOffset=Vector2.new(x,y)
	image.ImageRectSize=Vector2.new(w,h)
	if uploaded then image.Image=uploaded else image.ImageContent=atlasContent end
	image.Parent=holder
end

function Theme.mount(parent,style,pad,atlasRegion)
	local region=specification.regions[atlasRegion or style]
	if not Theme.available() or not region then return fallback(parent,style,pad or 8) end
	local ok,holder=pcall(function()
		local face=decoration(parent,"MetalSkin",Color3.new(),UDim2.fromScale(0,0),UDim2.fromScale(1,1))
		face.BackgroundTransparency=1
		return face
	end)
	if not ok then return fallback(parent,style,pad or 8) end
	local x,y,w,h=table.unpack(region)
	local drawn=pcall(function()
		if not pad or pad==0 then
			sprite(holder,x,y,w,h,UDim2.fromScale(0,0),UDim2.fromScale(1,1))
			return
		end
		local edge=math.max(2,math.floor(math.min(w,h)*.22))
		local posScale={0,0,1}
		local posOffset={0,pad,-pad}
		local sizeScale={0,1,0}
		local sizeOffset={pad,-pad*2,pad}
		local cutsX={0,edge,w-edge,w}
		local cutsY={0,edge,h-edge,h}
		for iy=1,3 do
			for ix=1,3 do
				sprite(holder,x+cutsX[ix],y+cutsY[iy],
					cutsX[ix+1]-cutsX[ix],cutsY[iy+1]-cutsY[iy],
					UDim2.new(posScale[ix],posOffset[ix],posScale[iy],posOffset[iy]),
					UDim2.new(sizeScale[ix],sizeOffset[ix],sizeScale[iy],sizeOffset[iy]))
			end
		end
	end)
	if not drawn then
		holder:Destroy()
		degradeToGeometry()
		return fallback(parent,style,pad or 8)
	end
	holder:SetAttribute("Atlas",true)
	parent.BackgroundTransparency=1
	return holder
end

return Theme
