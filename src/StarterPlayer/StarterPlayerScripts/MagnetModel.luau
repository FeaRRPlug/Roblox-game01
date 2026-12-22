local Skins=require(game:GetService("ReplicatedStorage").Shared:WaitForChild("MagnetSkins"))
local Magnet={}
local colors={}
for id,style in Skins.styles do
	local palette={}
	for key,value in style do palette[key]=Color3.fromHex(("%06X"):format(value)) end
	colors[id]=palette
end

function Magnet.field(id)
	local c=colors[id]
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0,c.light),
		ColorSequenceKeypoint.new(.5,c.accent),
		ColorSequenceKeypoint.new(1,c.light),
	})
end

-- A preview has no torso. Equipped magnets are client-only, massless and follow the rig.
function Magnet.create(id,torso)
	local c=colors[id]
	local model=Instance.new("Model")
	model.Name="BackMagnet"
	model.Archivable=false
	local matte=id=="matte"
	local scale=if torso then math.clamp(torso.Size.X/2,.65,1.3) else 1
	local function block(key,x,y,z,w,h,d,angle,round)
		local part=Instance.new("Part")
		part.Name=key
		part.Color=c[key]
		part.CastShadow=false
		part.CanCollide=false
		part.CanQuery=false
		part.CanTouch=false
		part.Massless=true
		part.Anchored=not torso
		part.Material=if matte then Enum.Material.SmoothPlastic
			elseif key=="light" or key=="accent" then Enum.Material.Neon else Enum.Material.Metal
		local offset=CFrame.new(Vector3.new(x,y,z)*scale)*CFrame.Angles(0,0,math.rad(angle or 0))
		if round then
			part.Shape=Enum.PartType.Cylinder
			part.Size=Vector3.new(d,h,w)*scale
			offset*=CFrame.Angles(0,math.pi*.5,0)
		else
			part.Size=Vector3.new(w,h,d)*scale
		end
		if torso then
			offset=CFrame.new(0,-.12*scale,torso.Size.Z*.5+.22*scale)*offset
			part.CFrame=torso.CFrame*offset
			local weld=Instance.new("Weld")
			weld.Part0=torso
			weld.Part1=part
			weld.C0=offset
			weld.Parent=part
		else
			part.CFrame=offset
		end
		part.Parent=model
	end
	block("body",0,.53,0,.72,.35,.33)
	for _,s in {-1,1} do
		block("body",s*.43,.4,0,.38,.35,.33,-45*s)
		block("body",s*.56,-.075,0,.34,.82,.33)
		block("trim",s*.56,-.46,0,.42,.49,.42)
		block("light",s*.56,-.44,0,.43,.105,.43)
		block("accent",s*.56,.03,.175,.08,.54,.035)
		if id=="crown" then
			block("trim",s*.38,.67,0,.22,.52,.24,-28*s)
		elseif id=="polar" then
			block("accent",s*.72,.33,0,.14,.67,.2,21*s)
			block("light",s*.53,.55,0,.105,.56,.24,27*s)
		elseif id=="cosmic" then
			block("light",s*.34,.56,.215,.085,.085,.05,45)
			block("accent",s*.75,-.26,.21,.068,.068,.05,45)
		end
	end
	if id=="cosmic" then
		block("trim",0,.53,.2,.56,.56,.23,0,true)
		block("accent",0,.53,.34,.81,.065,.06,22)
		block("light",0,.53,.385,.31,.31,.04,0,true)
	elseif id=="crown" then
		block("trim",0,.68,.1,.38,.38,.26,45)
		block("light",0,.68,.25,.21,.21,.08,45)
	elseif id=="polar" then
		block("light",0,.52,.21,.42,.42,.12,45)
		block("accent",0,.52,.29,.26,.26,.06,45)
	else
		block("trim",0,.53,.2,.44,.44,.15,0,true)
		block("light",0,.53,.29,.28,.28,.08,0,true)
	end
	return model
end

function Magnet.watch(player)
	local function equip()
		local character=player.Character
		local torso=character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
		if not torso or not torso:IsA("BasePart") then return end
		local id=player:GetAttribute("MagnetSkin")
		local old=torso:FindFirstChild("BackMagnet")
		if old then old:Destroy() end
		if colors[id] then Magnet.create(id,torso).Parent=torso end
	end
	local function bind(character)
		character.ChildAdded:Connect(function(child)
			if child.Name=="Torso" or child.Name=="UpperTorso" then equip() end
		end)
		equip()
	end
	player:GetAttributeChangedSignal("MagnetSkin"):Connect(equip)
	player.CharacterAdded:Connect(bind)
	if player.Character then bind(player.Character) end
end

return Magnet
