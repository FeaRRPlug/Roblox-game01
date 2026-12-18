local TweenService = game:GetService("TweenService")

local PressAnimation = {}
PressAnimation.__index = PressAnimation

local GOLD = Color3.fromRGB(255,176,69)
local strokeDown = TweenInfo.new(.43,Enum.EasingStyle.Quart,Enum.EasingDirection.In)
local strokeUp = TweenInfo.new(.49,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
local load = TweenInfo.new(.25,Enum.EasingStyle.Quad,Enum.EasingDirection.In)
local convey = TweenInfo.new(1.47,Enum.EasingStyle.Linear)
local transfer = TweenInfo.new(.33,Enum.EasingStyle.Quad,Enum.EasingDirection.InOut)
local output = TweenInfo.new(.46,Enum.EasingStyle.Quart,Enum.EasingDirection.Out)
local fade = TweenInfo.new(.22)

local scrapShapes = {
	{-.64,.20,-.13,1.3,.52,.78,15,12},
	{.48,.24,-.12,1.16,.54,.67,-26,22},
	{-.07,.60,.28,1.50,.34,.54,32,-21},
	{.26,.91,-.16,.94,.46,.62,-29,-14},
	{-.57,.70,.24,.89,.38,.62,21,31},
	{.64,.71,.24,.71,.35,.47,-17,21},
}

function PressAnimation.new(station)
	local platen=station:WaitForChild("Ram platen")
	local billet=station:WaitForChild("Output billet")
	local lamp=station:WaitForChild("Console lamp")
	local self=setmetatable({
		platen=platen, billet=billet, lamp=lamp, lampIdle=lamp.Color, idle=platen.CFrame,
		shafts={}, pieces={},
	},PressAnimation)
	for _,part in station:GetChildren() do
		if part:IsA("BasePart") and part.Name=="Polished shaft" then
			table.insert(self.shafts,{part=part,frame=part.CFrame,size=part.Size})
		end
	end

	local floor=billet.CFrame*CFrame.new(0,-billet.Size.Y/2,-.72)
	local intake=station:WaitForChild("Feed start").CFrame
	local throat=station:WaitForChild("Feed throat").CFrame
	local edge=math.min(billet.Size.X,billet.Size.Z)*.82
	self.cubeSize=Vector3.new(edge,edge,edge)
	self.cubeFrame=floor*CFrame.new(0,edge/2,0)
	self.travel=math.max(0,platen.Position.Y-platen.Size.Y/2-self.cubeFrame.Position.Y-edge/2)
	self.exit=self.cubeFrame*CFrame.new(0,0,3.8)
	billet.Transparency=1
	billet.CanCollide=false
	billet.CanTouch=false
	billet.CanQuery=false

	local tray=Instance.new("Folder")
	tray.Name="Press Feed Animation"
	tray.Parent=station
	for i,shape in scrapShapes do
		local x,y,z,w,h,d,yaw,roll=table.unpack(shape)
		local part=Instance.new("Part")
		part.Name="Loose offcut"
		part.Anchored=true
		part.CanCollide=false
		part.CanTouch=false
		part.CanQuery=false
		part.Material=if i%3==0 then Enum.Material.Metal else Enum.Material.CorrodedMetal
		part.Color=if i%3==0 then Color3.fromRGB(133,124,111) else Color3.fromRGB(121,78,50)
		part.Transparency=1
		part.Size=Vector3.new(w,h,d)
		local offset=CFrame.new(x,y+.12,z)*CFrame.Angles(0,math.rad(yaw),math.rad(roll))
		local start=intake*offset
		part.CFrame=start
		part.Parent=tray
		self.pieces[i]={
			part=part, size=part.Size, start=start,
			above=CFrame.new(0,1.05+i*.13,0)*start,
			throat=throat*offset, pose=floor*offset,
		}
	end
	return self
end

local function animate(part,info,goal)
	local tween=TweenService:Create(part,info,goal)
	tween:Play()
	return tween
end

function PressAnimation:moveRam(distance,info)
	for _,shaft in self.shafts do
		local size=shaft.size
		animate(shaft.part,info,{
			Size=Vector3.new(size.X+distance,size.Y,size.Z),
			CFrame=shaft.frame*CFrame.new(-distance/2,0,0),
		})
	end
	return animate(self.platen,info,{CFrame=self.idle*CFrame.new(0,-distance,0)})
end

function PressAnimation:feed(target,info)
	local tween
	for _,piece in self.pieces do
		tween=animate(piece.part,info,{CFrame=piece[target]})
	end
	tween.Completed:Wait()
end

function PressAnimation:cycle(scale)
	local function scaled(info)
		return TweenInfo.new(info.Time*scale,info.EasingStyle,info.EasingDirection)
	end
	self.lamp.Color=GOLD
	self.billet.Size=self.cubeSize
	self.billet.CFrame=self.cubeFrame
	for _,piece in self.pieces do
		piece.part.CFrame=piece.above
		piece.part.Size=piece.size
		piece.part.Transparency=0
	end
	self:feed("start",scaled(load))
	self:feed("throat",scaled(convey))
	self:feed("pose",scaled(transfer))

	for _,piece in self.pieces do
		animate(piece.part,scaled(strokeDown),{
			Size=piece.size*.46,
			CFrame=self.cubeFrame:Lerp(piece.pose,.33),
		})
	end
	self:moveRam(self.travel,scaled(strokeDown)).Completed:Wait()
	local impact = self.platen:FindFirstChild("Press impact")
	if impact then impact:Play() end
	for _,piece in self.pieces do piece.part.Transparency=1 end
	self.billet.Transparency=0
	task.wait(.15*scale)
	self:moveRam(0,scaled(strokeUp)).Completed:Wait()
	animate(self.billet,scaled(output),{CFrame=self.exit}).Completed:Wait()
	self.lamp.Color=self.lampIdle
	task.wait(.33*scale)
	animate(self.billet,scaled(fade),{Transparency=1}).Completed:Wait()
end

function PressAnimation:enqueue(scale)
	self.pending=scale
	if self.running then return end
	self.running=true
	task.spawn(function()
		while self.pending do
			local nextScale=self.pending
			self.pending=nil
			self:cycle(nextScale)
		end
		self.running=false
	end)
end

return PressAnimation
