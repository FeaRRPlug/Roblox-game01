local TweenService=game:GetService("TweenService")

local Motion={}
local function move(part,duration,properties,style,direction)
	local animation=TweenService:Create(part,TweenInfo.new(duration,style or Enum.EasingStyle.Quad,
		direction or Enum.EasingDirection.InOut),properties)
	animation:Play()
	return animation
end

function Motion.refinery(model)
	local diverter=model:WaitForChild("Moving Diverter")
	local light=model:WaitForChild("Refinery Lamp")
	local center=diverter.CFrame
	local busy=false
	local active=true
	local tween
	local function run(scale)
		if not active or busy then return false end
		busy=true
		task.defer(function()
			if not active then return end
			light.Color=Color3.fromRGB(130,238,172)
			for _,angle in {-25,0,25,0} do
				tween=move(diverter,.38*(scale or 1),{CFrame=center*CFrame.Angles(0,math.rad(angle),0)})
				tween.Completed:Wait()
				if not active then return end
			end
			tween=nil
			light.Color=Color3.fromRGB(220,154,63)
			busy=false
		end)
		return true
	end
	return run,function()
		active=false
		if tween then tween:Cancel() end
	end
end

function Motion.airlock(habitat,players)
	local folder=habitat:WaitForChild("Moving airlock doors")
	local doors={}
	local center=Vector3.zero
	for _,door in folder:GetChildren() do
		table.insert(doors,{door=door,frame=door.CFrame,slide=if door.Name:find("-") then -4.25 else 4.25})
		center+=door.Position
	end
	center/=math.max(1,#doors)
	local open=false
	local lastNear=-math.huge
	local active=true
	task.spawn(function()
		while active do
			local now=os.clock()
			for _,player in players:GetPlayers() do
				local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if root and (root.Position-center).Magnitude<10.5 then lastNear=now; break end
			end
			local nextOpen=now-lastNear<1.6
			if nextOpen~=open then
				open=nextOpen
				for _,item in doors do
					-- The pressure doorway always stays traversable during motion.
					item.door.CanCollide=false
					move(item.door,.77,{CFrame=item.frame+Vector3.new(if open then item.slide else 0,0,0)})
				end
				if not open then
					task.delay(.8,function()
						if active and not open and os.clock()-lastNear>=1.6 then
							for _,item in doors do item.door.CanCollide=true end
						end
					end)
				end
			end
			task.wait(.20)
		end
	end)
	return function() active=false end
end

function Motion.crane(model)
	local grapple = model:WaitForChild("Swaying crane grapple")
	grapple:SetAttribute("RestFrame", grapple.CFrame)
end

return Motion
