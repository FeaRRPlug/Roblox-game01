-- Build previews and in-flight companions from the same unmodified aircraft templates.
local templates = game:GetService("ReplicatedStorage"):WaitForChild("Yard Drone Models")
local Parts = require(script.Parent:WaitForChild("EarthScenery"):WaitForChild("Parts"))
local rgb = Color3.fromRGB
local graphite, steel, ivory = rgb(37,44,47), rgb(129,150,159), rgb(234,230,207)
local gold, cyan, mint = rgb(233,154,42), rgb(106,226,255), rgb(89,245,206)
local neon = Enum.Material.Neon
local payloads = {}

function payloads.hauler(draw)
	-- Suspended freight case attached to the existing cargo coupling.
	draw.box("Latch",0,-.96,.16,.85,.23,.7,steel)
	draw.box("Freight case",0,-1.62,.16,2.24,1.12,1.86,gold,Enum.Material.DiamondPlate)
	for _, y in {-1.12,-2.14} do
		draw.box("Case rim",0,y,.16,2.37,.16,1.98,graphite)
	end
	for _, side in {-1,1} do
		draw.box("Cargo strap",side*.75,-1.63,.16,.16,1.24,2.02,ivory)
		draw.box("Recessed grip",side*1.14,-1.48,.16,.08,.23,.7,graphite)
		draw.box("Clasp",0,-1.37,.16+side*.96,.42,.36,.1,graphite)
		draw.box("Clasp light",0,-1.34,.16+side*1.02,.27,.08,.04,gold,neon)
	end
end

function payloads.scanner(draw)
	-- Three colour-coded bins and a transverse reader below the existing optical forks.
	draw.box("Tray mount",0,-.77,.16,.78,.55,.72,steel)
	draw.box("Sorting deck",0,-1.16,-.23,2.44,.24,1.72,graphite)
	for i, color in {steel,gold,mint} do
		local x = (i-2)*.78
		draw.box("Material bin",x,-1.45,-.23,.7,.56,1.53,rgb(42,112,112))
		for _, z in {-1.01,.55} do
			draw.box("Grade stripe",x,-1.4,z,.53,.15,.06,color,if i==3 then neon else nil)
		end
	end
	for _, side in {-1,1} do
		draw.beam(side*.56,-.52,-1.34,side*1.13,-1.1,-.97,.13,steel)
		draw.box("Reader rail",side*1.14,-1.1,-1.51,.16,.19,1.1,graphite)
	end
	draw.box("Read head",0,-1.09,-2,2.4,.22,.24,steel)
	draw.box("Scan line",0,-1.12,-2.14,2.12,.11,.06,mint,neon)
end

function payloads.engineer(draw)
	local copper = rgb(219,132,67)
	for _, side in {-1,1} do
		local x = side*1.42
		draw.beam(side*.88,-.75,-1.09,x,-1.18,-.9,.2,copper)
		draw.cylinder("Elbow",x,-1.18,-.9,.48,.36,graphite,nil,"X")
		draw.cylinder("Hinge pin",x+side*.2,-1.18,-.9,.26,.09,steel,nil,"X")
		draw.beam(x,-1.18,-.9,x,-1.38,-1.85,.22,steel)
	end
	draw.cylinder("Torch",-1.42,-1.38,-1.94,.45,.66,copper,nil,"Z")
	draw.cylinder("Nozzle",-1.42,-1.38,-2.38,.23,.26,graphite,nil,"Z")
	draw.cylinder("Pilot light",-1.42,-1.38,-2.55,.14,.12,cyan,neon,"Z")
	draw.box("Spanner",1.42,-1.38,-1.98,.65,.24,.31,graphite)
	for _, side in {-1,1} do
		draw.box("Jaw",1.42+side*.27,-1.38,-2.3,.17,.24,.46,steel)
	end
end

local scannerOnly = {
	["Separated grading tray"]=true, ["Sorting fork"]=true, ["Optical reading line"]=true,
	["Rear stained-metal basket"]=true, ["Navigation antenna"]=true,
}

function payloads.research(draw, model, level)
	local blue = if model.Name=="wing" then rgb(72,168,113) else rgb(54,130,189)
	for _, part in model:GetChildren() do
		if scannerOnly[part.Name] then
			part:Destroy()
		elseif part:IsA("BasePart") and part.Color == rgb(66,151,145) then
			part.Color = if part.Name=="Composite fuselage" then ivory else blue
		end
	end
	draw.cylinder("Winch",0,-.71,.15,.84,.34,graphite)
	draw.cylinder("Lift piston",0,-1.05,.15,.28,.4,steel)
	draw.box("Magnet bridge",0,-1.42,.15,1.95,.4,.79,blue)
	for _, side in {-1,1} do
		draw.box("Magnet pole",side*.75,-1.86,.15,.45,.5,.79,blue)
		draw.box("Magnetic shoe",side*.75,-2.19,.15,.51,.19,.85,cyan,neon)
		draw.beam(side*.23,.29,1.69,side*.77,1.04,2.06,.12,ivory)
		draw.box("Signal tip",side*.77,1.04,2.06,.17,.19,.22,cyan,neon)
	end
	for i=1,level do
		draw.box("Charge segment",(i-3.5)*.24,-1.42,.56,.16,.15,.06,cyan,neon)
	end
end

local DroneModels = {}
function DroneModels.create(id, level)
	local research = id == "research" or id=="wing"
	local payload=if research then payloads.research else payloads[id]
	local source = templates:FindFirstChild(if research then "scanner" else id)
	if not source or not payload then return nil end
	local model = source:Clone()
	model.Name = id
	for _, rank in {2,3,5,10,15} do
		local module = model:FindFirstChild("Level "..rank)
		if module and (level<rank or (research and rank>=5)) then module:Destroy() end
	end
	payload(Parts.new(model,model:GetPivot()),model,level)
	if research then model:ScaleTo(model:GetScale()*.79) end
	return model
end

return DroneModels
