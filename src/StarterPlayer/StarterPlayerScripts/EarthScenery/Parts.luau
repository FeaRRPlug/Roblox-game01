-- Local coordinates: Y is up, +Z is the facade facing the yard.
local Parts = {}
local at, angles, vec = CFrame.new, CFrame.Angles, Vector3.new
local halfPi = math.pi/2

function Parts.new(parent, base)
	local draw = {}
	function draw.box(name, x,y,z, w,h,d, color, material, rotation, class)
		local part = Instance.new(class or "Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Size = vec(w,h,d)
		local frame = base * at(x,y,z)
		part.CFrame = if rotation then frame * rotation else frame
		part.Color = color
		part.Material = material or Enum.Material.Metal
		part.Parent = parent
		return part
	end

	function draw.beam(x,y,z, u,v,t, width, color, material)
		local a,b = vec(x,y,z),vec(u,v,t)
		local mid = (a+b)/2
		local up = if x == u and z == t then Vector3.xAxis else Vector3.yAxis
		return draw.box("Brace",mid.X,mid.Y,mid.Z,width,width,(a-b).Magnitude,color,material,
			CFrame.lookAt(Vector3.zero,b-a,up))
	end

	function draw.cylinder(name, x,y,z, diameter,length, color, material, axis)
		local rotation = if axis == "Z" then angles(0,halfPi,0) elseif axis ~= "X" then angles(0,0,halfPi) else nil
		local part = draw.box(name,x,y,z,length,diameter,diameter,color,material,rotation)
		part.Shape = Enum.PartType.Cylinder
		return part
	end

	function draw.sign(x,y,z, w,h, label, background, ink, rotation)
		local plate = draw.box(label,x,y,z,w,h,.32,background,nil,rotation)
		local surface = Instance.new("SurfaceGui")
		surface.Face = Enum.NormalId.Back
		surface.CanvasSize = Vector2.new(math.round(64*w/h),64)
		surface.LightInfluence = .35
		surface.MaxDistance = if w > 26 then 460 else 215
		surface.Active = false
		surface.Parent = plate
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(.94,.88)
		text.Position = UDim2.fromScale(.03,.06)
		text.BackgroundTransparency = 1
		text.Font = Enum.Font.GothamBold
		text.Text = label
		text.TextScaled = true
		text.TextColor3 = ink
		text.Parent = surface
	end
	return draw
end

return Parts
