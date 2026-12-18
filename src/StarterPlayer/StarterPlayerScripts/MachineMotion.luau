local Storage=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local remote=Storage:WaitForChild("Remotes"):WaitForChild("CampaignAction")
local active={}
local function ease(t,a,b)
	local x=math.clamp((t-a)/(b-a),0,1)
	return x*x*(3-2*x)
end
local function spin(y,a)
	return CFrame.new(0,y,0)*CFrame.Angles(a,0,0)*CFrame.new(0,-y,0)
end
local function play(id,key,cycleScale)
	local area=if id=="mars" then workspace:FindFirstChild("Mars Outpost") else workspace:FindFirstChild("Other Destinations")
	if area and id~="mars" then area=area:FindFirstChild(id) end
	local model=area and area:FindFirstChild(key,true)
	if not model or not model.PrimaryPart or active[model] then return end
	active[model]=true
	local home=model:GetPivot()
	local rest={}
	for _,folder in model:GetChildren() do
		if not folder:IsA("Folder") or folder.Name=="Chassis" then continue end
		for _,p in folder:GetChildren() do
			table.insert(rest,{p,home:ToObjectSpace(p.CFrame),p.Size,p.Transparency,folder.Name})
		end
	end
	local start=os.clock()
	local duration=(if key=="Local Thaw" or key=="Local Breakdown" then 3.2 else 2.15)*(cycleScale or 1)
	while model.Parent do
		local t=(os.clock()-start)/duration
		if t>=1 then break end
		local function step(a,b) return ease(t,a,b) end
		local function pulse(a,b,c,d) return step(a,b)-step(c,d) end
		local press=pulse(.32,.54,.69,.88)
		local grip=pulse(.20,.37,.77,.89)
		local clamped=pulse(.19,.35,.74,.91)
		local scanPos=2.24-4.48*pulse(.34,.72,.76,1)
		local transforms={
			clamp1=CFrame.new(-.41*clamped,0,0),["clamp-1"]=CFrame.new(.41*clamped,0,0),
			head=CFrame.new(0,-1.23*clamped,scanPos),
			beam=CFrame.new(0,-1.23*clamped,scanPos),
			crate=CFrame.new(0,0,5.1*(1-step(0,.27))-4.8*step(.69,.94)),
			ram=CFrame.new(0,-.985*press,0), drum=spin(5.92,step(.10,.64)*math.pi*4),
			jaw1=CFrame.new(-.94*press,0,0),["jaw-1"]=CFrame.new(.94*press,0,0),
			grip1=CFrame.new(-.57*grip,0,0),["grip-1"]=CFrame.new(.57*grip,0,0),
			roll0=spin(2.15,-step(0,.82)*math.pi*6),roll1=spin(4.16,step(0,.82)*math.pi*6),
			glass=CFrame.new(0,3.12*(1-pulse(0,.22,.74,.96)),0),
			ring=CFrame.new(0,-2.68*pulse(.22,.62,.65,.79),0),
			bin=CFrame.new(-3.48+3.48*step(0,.36)+3.13*step(.48,.69),-1.38*step(.69,.94),3.28*step(.65,.94)),
		}
		for _,v in rest do
			local p,cf,size,alpha,g=table.unpack(v)
			if not p.Parent then continue end
			if g=="crate" then alpha=if t<.86 then 0 else 1
			elseif g=="beam" then alpha=if t>.34 and t<.72 then .56 else 1
			elseif g=="heat" then alpha=if t>.16 and t<.78 then 0 else 1
			elseif g=="glass" then alpha=if t>.05 and t<.93 then .68 else 1
			elseif g=="scan" then alpha=if t>.31 and t<.54 then .32 else 1
			elseif g=="ice" then
				local f=1-.8*pulse(.31,.67,.9,1)
				p.Size=size*f
				cf=CFrame.new(cf.Position*f+Vector3.new(0,1.84*(1-f),0))*cf.Rotation
				if t>.63 and t<.94 then alpha=1 end
			elseif g=="scrap" then
				local side=id=="ceres"
				local f=Vector3.new(if side then 1-.26*press else 1+.17*press,1-.37*press,1)
				local z=4.22*(1-step(.02,.29))+4*step(.75,1)
				local y=1.44*(1-f.Y)
				if id=="titan" then
					z-=4.45*step(.22,.69)
					y+=1.09*pulse(.13,.25,.7,.87)
					if t>.67 and t<.79 then alpha=1 end
				end
				p.Size=size*f
				cf=CFrame.new(cf.Position*f+Vector3.new(0,y,z))*cf.Rotation
			end
			p.CFrame=home*(transforms[g] or CFrame.identity)*cf
			p.Transparency=alpha
		end
		Run.RenderStepped:Wait()
	end
	for _,v in rest do
		local p,cf,size,alpha=table.unpack(v)
		if p.Parent then p.CFrame=home*cf; p.Size=size; p.Transparency=alpha end
	end
	active[model]=nil
end
remote.OnClientEvent:Connect(function(action,id,key,cycleScale)
	if action=="machine" then play(id,key,cycleScale) end
end)
return {}
