local ScrapData = require(script.Parent:WaitForChild("ScrapData"))
local ScrapModel = {}

local steel = Color3.fromRGB(75,77,80)
local copper = Color3.fromRGB(160,94,57)
local plating = Color3.fromRGB(150,145,130)
local brass = Color3.fromRGB(196,128,40)
local blue = Color3.fromRGB(49,106,158)
local rock = Color3.fromRGB(42,35,54)
local violet = Color3.fromRGB(168,105,250)
local ice = Color3.fromRGB(97,219,229)
local metal, neon = Enum.Material.Metal, Enum.Material.Neon

local function piece(model, name, size, offset, tint, material, rotation, kind)
	local part = Instance.new(if kind=="wedge" then "WedgePart" else "Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = math.max(size[1],size[2],size[3]) >= .75 and math.min(size[1],size[2],size[3]) >= .1
	part.Material = material or metal
	part.Color = tint
	part.Size = Vector3.new(table.unpack(size))
	part.CFrame = CFrame.new(table.unpack(offset)) * (rotation or CFrame.identity)
	if kind=="cylinder" then part.Shape=Enum.PartType.Cylinder end
	part.Parent = model
	return part
end

local function turn(x,y,z)
	return CFrame.Angles(math.rad(x),math.rad(y),math.rad(z))
end

local designs = {}

function designs.common(model)
	piece(model,"Bent base",{2.15,.2,1.08},{0,.13,.04},plating,metal,turn(0,-6,0))
	piece(model,"Fold",{1.95,.19,.64},{.06,.32,-.54},steel,metal,turn(-33,-6,2))
	piece(model,"Oxidized edge",{1.42,.15,.23},{-.29,.17,.48},copper,Enum.Material.CorrodedMetal)
	for _,x in {-.7,.45} do
		piece(model,"Rivet",{.09,.24,.24},{x,.29,.2},steel,metal,turn(0,0,90),"cylinder")
	end
end

function designs.rare(model)
	piece(model,"Motor casing",{1.36,1.04,1.04},{-.16,.57,0},blue,metal,nil,"cylinder")
	piece(model,"Flange",{.23,1.22,1.22},{.57,.57,0},steel,metal,nil,"cylinder")
	piece(model,"Copper shaft",{.56,.31,.31},{.87,.57,0},copper,metal,nil,"cylinder")
	piece(model,"Foot",{1.58,.2,1},{-.18,.11,.08},steel)
	for _,x in {-.57,-.25,.04} do
		piece(model,"Cooling fin",{.15,1.16,.9},{x,.57,0},blue,metal,turn(16,0,0))
	end
	piece(model,"Broken lead",{.48,.15,.14},{-.4,1.12,-.1},copper,metal,turn(0,5,29))
end

function designs.gold(model)
	piece(model,"Relay housing",{1.7,.76,1.04},{-.26,.41,.02},brass)
	piece(model,"Scored gold cover",{1.56,.18,.94},{-.26,.87,.02},Color3.fromRGB(240,170,59))
	piece(model,"Mounting strap",{.32,.93,1.1},{-.57,.48,.02},steel,metal,turn(-4,0,0))
	for _,z in {-.29,.31} do
		piece(model,"Connector pin",{.83,.24,.22},{.72,.39,z},plating,metal,turn(0,8,2))
	end
	piece(model,"Relay strip",{.67,.04,.22},{.11,.98,0},Color3.fromRGB(255,207,99),neon)
end

function designs.obsidian(model)
	piece(model,"Cracked casing",{1.86,.24,1.25},{0,.15,0},steel,metal,turn(0,-5,0))
	piece(model,"Main shard",{.98,1.24,.81},{.06,.73,0},rock,Enum.Material.Slate,turn(13,25,-20),"wedge")
	piece(model,"Broken shard",{.78,.75,.7},{-.46,.48,.19},rock,Enum.Material.Slate,turn(-5,135,12),"wedge")
	piece(model,"Violet fracture",{.11,.85,.1},{.29,.62,.34},violet,neon,turn(14,0,-31))
	piece(model,"Exposed conduit",{.81,.1,.13},{-.36,.28,.42},violet,neon,turn(0,-12,0))
end

function designs.diamond(model)
	piece(model,"Broken clamp",{1.6,.24,1.23},{0,.12,0},steel)
	piece(model,"Clamp jaw",{.25,.77,1.01},{-.67,.38,0},steel,metal,turn(0,0,-16))
	local tilt = turn(13,28,-27)
	piece(model,"Crystal facet",{.96,1.43,.93},{.1,.81,-.03},ice,Enum.Material.Glass,tilt,"wedge")
	piece(model,"Crystal back",{.81,1.09,.95},{.27,.64,.04},Color3.fromRGB(32,138,178),Enum.Material.Glass,turn(-14,203,32),"wedge")
	piece(model,"Crystal core",{.36,1,.34},{.07,.72,0},Color3.fromRGB(146,255,255),neon,tilt)
	piece(model,"Crystal splinter",{.45,.64,.48},{.55,.37,.31},ice,Enum.Material.Glass,turn(-14,-22,35),"wedge")
end


local red=Color3.fromRGB(164,69,55)
local white=Color3.fromRGB(219,219,196)
local mint=Color3.fromRGB(98,209,196)
local pink=Color3.fromRGB(243,104,181)
local dark=Color3.fromRGB(31,35,43)
local alpha=math.pi*2

local function cylinder(model, title, x,y,z, width,diameter,tint, vertical, surface)
	return piece(model,title,{width,diameter,diameter},{x,y,z},tint,surface,if vertical then turn(0,0,90) else nil,"cylinder")
end

local function disc(model, title, y, d, tint, material)
	return cylinder(model,title,0,y,0,.13,d,tint,true,material)
end

local function ring(model,title, radius,y, count,tint,material,midX)
	for n=1,count do
		local a=n*alpha/count
		piece(model,title,{.135,.19,radius*6.28/count*1.12},
			{(midX or 0)+math.cos(a)*radius,y,math.sin(a)*radius},tint,material,turn(0,-math.deg(a),0))
	end
end

local function pedestal(model,tint)
	disc(model,"Armored footing",.12,1.52,dark)
	disc(model,"Upper flange",.29,1.35,tint)
end

function designs.pipe(m)
	cylinder(m,"Severed tube",0,.45,0,2.08,.67,steel)
	cylinder(m,"Flange",.9,.45,0,.24,.99,copper)
	cylinder(m,"Dark bore",1.025,.45,0,.021,.55,dark)
	for _,y in {.18,.72} do piece(m,"Flange bolt",{.07,.14,.12},{1.07,y,.29},plating) end
end

function designs.gear(m)
	disc(m,"Gear body",.23,1.53,copper)
	disc(m,"Hub",.39,.76,steel)
	ring(m,"Gear tooth",.82,.23,13,plating)
end

function designs.pulley(m)
	piece(m,"Mounting yoke",{1.62,.24,.55},{0,.13,0},copper)
	for _,x in {-.57,.57} do cylinder(m,"Sheave cheek",x,.68,0,.18,1.19,steel) end
	cylinder(m,"Grooved drum",0,.68,0,1.02,.93,plating)
end

function designs.grate(m)
	for x=-3,3 do piece(m,"Grid rail",{.10,.13,1.34},{x*.28,.14,0},steel,metal,turn(0,-8,0)) end
	for _,z in {-.59,-.13,.37} do piece(m,"Cross brace",{1.91,.145,.16},{.04,.15,z},copper) end
	piece(m,"Corner crease",{.43,.10,.46},{.58,.23,.55},plating,metal,turn(15,-13,24))
end

function designs.piston(m)
	cylinder(m,"Copper sleeve",-.42,.43,0,1.15,.77,copper)
	cylinder(m,"Polished ram",.57,.43,0,1.13,.37,plating)
	cylinder(m,"Ram plate",1.10,.43,0,.16,.71,steel)
end

function designs.valve(m)
	pedestal(m,steel)
	cylinder(m,"Valve housing",0,.58,0,1.62,.64,blue)
	cylinder(m,"Valve stem",0,.90,0,.61,.23,plating,true)
	ring(m,"Handwheel",.57,1.2,12,red)
	for _,x in {-.32,.32} do piece(m,"Spoke",{.64,.08,.08},{x/2,1.2,0},red) end
end

function designs.coil(m)
	disc(m,"Spool shoe",.19,1.51,blue)
	disc(m,"Spool head",.95,1.51,blue)
	for n=1,8 do ring(m,"Copper winding",.57,.23+.084*n,12,copper) end
end

function designs.canister(m)
	cylinder(m,"Tank",0,.58,0,1.76,.94,blue)
	for _,x in {-.61,.61} do cylinder(m,"Guard band",x,.58,0,.24,1.04,plating) end
	piece(m,"Handle",{.79,.16,.24},{.02,1.14,0},steel)
end

function designs.reflector(m)
	pedestal(m,steel)
	for i=1,7 do
		local a=(i-4)*.36
		piece(m,"Satellite petal",{.35,.17,.89},{a,1.14+math.abs(a)*.37,0},plating,metal,turn(12,0,-18*a))
	end
	piece(m,"Receiver",{.27,.28,.66},{0,1.56,0},blue,metal,turn(-24,0,0))
end

function designs.bearing(m)
	disc(m,"Broad inner race",.19,1.65,brass)
	ring(m,"Exposed roller",.64,.33,12,white)
	disc(m,"Polished hub",.36,.79,steel)
end

function designs.connector(m)
	piece(m,"Terminal backing",{2.08,.22,1.02},{0,.17,0},blue)
	piece(m,"Copper ribbon",{1.39,.18,.73},{0,.31,-.34},copper)
	for i=1,7 do piece(m,"Gold contact",{.11,.16,.62},{(i-4)*.22,.39,.29},brass) end
end

function designs.sensor(m)
	pedestal(m,brass)
	cylinder(m,"Warning glass",0,.69,0,.76,.81,brass,true,Enum.Material.Glass)
	cylinder(m,"Beacon filament",0,.69,0,.61,.49,Color3.fromRGB(255,177,70),true,neon)
	for _,p in {{-.47,-.37},{-.47,.37},{.47,-.37},{.47,.37}} do
		piece(m,"Protective bar",{.1,.85,.11},{p[1],.72,p[2]},steel)
	end
	disc(m,"Crown",1.09,1.13,steel)
end

function designs.heatshield(m)
	for row=-1,1 do
		for col=-1,1 do
			piece(m,"Ceramic tile",{.57,.21,.56},{col*.62,.28,row*.62},rock,Enum.Material.Slate,turn(4,col*7,4*row))
		end
	end
	piece(m,"Plasma seam",{.09,.04,1.54},{.28,.39,-.07},violet,neon,turn(0,8,0))
end

function designs.turbine(m)
	pedestal(m,rock)
	for i=1,8 do
		local a=i*alpha/8
		piece(m,"Frozen blade",{.60,.15,.22},{.64*math.cos(a),.45,.64*math.sin(a)},rock,metal,turn(0,-math.deg(a)+21,18),"wedge")
	end
	disc(m,"Violet hub",.52,.62,violet,neon)
end

function designs.lens(m)
	pedestal(m,blue)
	ring(m,"Optical collar",.79,.44,16,steel)
	disc(m,"Crystal face",.52,1.4,ice,Enum.Material.Glass)
	disc(m,"Inner reflection",.60,.44,mint,neon)
end

function designs.crystal(m)
	pedestal(m,blue)
	for i=1,3 do
		local angle=i*120
		piece(m,"Specimen prism",{.48,1.55,.54},{(i-2)*.47,.94,0},ice,Enum.Material.Glass,turn(16,angle,24*(i-2)),"wedge")
		piece(m,"Core fragment",{.18,.72,.24},{(i-2)*.47,.82,.16},mint,neon,turn(9,angle,16*(i-2)),"wedge")
	end
end

function designs.chronograph(m)
	pedestal(m,brass)
	for i=1,3 do
		for n=1,20 do
			local a=n*alpha/20
			local r=.86+i*.151
			local x=r*math.cos(a)
			local y=r*math.sin(a)
			piece(m,"Engraved gimbal",{.13,.33,.15},{x,1.73+y*math.cos(i),y*math.sin(i)},if n%5==0 then white else brass,metal,turn(0,0,math.deg(a)))
		end
	end
	cylinder(m,"Chronometer core",0,1.73,0,.7,.73,Color3.fromRGB(255,184,99),true,neon)
end

function designs.beacon(m)
	pedestal(m,copper)
	cylinder(m,"Pulse core",0,1.19,0,1.43,.48,pink,true,neon)
	for i=1,6 do
		local a=i*alpha/6
		local x,z=.73*math.cos(a),.73*math.sin(a)
		piece(m,"Armored guard",{.15,1.59,.18},{x,1.2,z},plating,metal,turn(3,10,5))
	end
	ring(m,"Crown",.70,2.0,12,white)
	ring(m,"Current coupler",.75,.52,16,copper)
end

function designs.frost(m)
	pedestal(m,blue)
	cylinder(m,"Translucent pressure shell",0,1.16,0,1.67,1.40,ice,true,Enum.Material.Glass).Transparency=.45
	disc(m,"Capsule cap",2.01,1.40,white)
	for i=1,16 do
		local a=i*alpha/8
		piece(m,"Cryo spiral",{.21,.19,.16},{.40*math.cos(a),.43+i*.09,.40*math.sin(a)},mint,neon,turn(0,-math.deg(a),0))
	end
end

function designs.observatory(m)
	pedestal(m,brass)
	cylinder(m,"Focus barrel",0,1.17,0,1.6,1.68,dark)
	for _,x in {-.55,.56,.77} do cylinder(m,"Focus ring",x,1.17,0,.18,1.81,copper) end
	cylinder(m,"Large gold objective",.89,1.17,0,.095,1.48,Color3.fromRGB(250,203,110),false,Enum.Material.Glass)
	cylinder(m,"Blue glass",.94,1.17,0,.055,1.21,blue,false,Enum.Material.Glass)
	for n=1,10 do
		local a=n*alpha/10
		piece(m,"Serial mark",{.09,.10,.16},{.98,1.17+.77*math.cos(a),.77*math.sin(a)},white,metal,turn(math.deg(a),0,0))
	end
end

-- Planet-specific artefacts. Pickups and the collection use these same builders.
function designs.regolith(m)
	cylinder(m,"Sample chamber",0,.44,0,1.63,.69,copper,false)
	for _,i in {-1,1} do cylinder(m,"Ceramic seal",i*.77,.44,0,.19,.85,plating,false) end
	for j=-1,1 do piece(m,"Assay window",{.15,.22,.07},{j*.32,.44,.35},brass,neon) end
end
function designs.roverHub(m)
	cylinder(m,"Wheel",0,.84,0,.88,1.52,dark,false)
	cylinder(m,"Axle",0,.84,0,1.04,.94,copper,false)
	cylinder(m,"Hub",0,.84,0,1.16,.45,plating,false)
	for j=1,10 do
		local a=j*alpha/10
		piece(m,"Grip",{.92,.17,.24},{0,.84+math.cos(a)*.75,math.sin(a)*.75},steel,metal,CFrame.Angles(a,0,0))
	end
end
function designs.aerocell(m)
	disc(m,"Skirt",.15,1.58,brass)
	cylinder(m,"Gas cell",0,.63,0,.88,1.27,plating,true)
	for j=1,6 do
		local a=j*alpha/6
		cylinder(m,"Rib",math.cos(a)*.63,.65,math.sin(a)*.63,1,.1,copper,true)
	end
	disc(m,"Seal",1.14,1.34,dark)
	disc(m,"Pressure light",1.24,.65,brass,neon)
end
function designs.radiator(m)
	for j=-3,3 do piece(m,"Heat vane",{.125,1.04,1.18},{.26*j,.61,0},if j==0 then brass else copper) end
	for _,z in {-.43,.43} do cylinder(m,"Coolant tube",0,.42,z,2.1,.24,steel,false) end
end
function designs.towJaw(m)
	piece(m,"Yoke",{1.91,.54,.42},{0,.38,-.63},brass)
	for _,x in {-.73,.73} do
		piece(m,"Magnet",{.45,.54,1.23},{x,.38,.07},steel)
		piece(m,"Pole",{.47,.56,.27},{x,.38,.78},violet,neon)
	end
end
function designs.orePod(m)
	piece(m,"Ore cassette",{1.64,.98,1.1},{0,.56,0},dark)
	for _,x in {-.7,.7} do piece(m,"Buckles",{.19,1.08,1.25},{x,.56,0},brass) end
	for j=-1,1 do piece(m,"Exposed seam",{.29,.19,.65},{j*.35,1.09,0},violet,neon,turn(0,j*15,0)) end
end
function designs.cryoBit(m)
	cylinder(m,"Bore",0,.51,0,1.92,.5,steel,false)
	for i=0,5 do cylinder(m,"Cutters",-.72+i*.29,.51,0,.135,.96-i*.095,if i%2==0 then ice else plating,false) end
end
function designs.iceCore(m)
	disc(m,"Foot",.13,1.22,blue)
	cylinder(m,"Reactor",0,.76,0,1.14,.85,ice,true,neon)
	for j=1,3 do disc(m,"Chill ring",j*.32,1,steel) end
	disc(m,"Cap",1.31,1.12,plating)
end
function designs.sonar(m)
	disc(m,"Foot",.13,1.09,dark)
	cylinder(m,"Stem",0,.46,0,.61,.33,brass,true)
	for j=0,3 do disc(m,"Array",.76+j*.105,.8+j*.31,if j==3 then mint else steel) end
	cylinder(m,"Receiver",0,1.14,0,.56,.14,mint,true,neon)
end
function designs.buoy(m)
	disc(m,"Keel",.14,1.54,dark)
	cylinder(m,"Float",0,.48,0,.56,1.69,brass,true)
	disc(m,"Deck",.8,1.25,steel)
	cylinder(m,"Mast",0,1.12,0,.72,.15,dark,true)
	cylinder(m,"Flash",0,1.48,0,.31,.4,mint,true,neon)
end

-- Only loose salvage and its item previews on Mars use these shapes.
-- Sizes below are studs. Place each lower face at y=0 around the magnet pivot.
local marsDesigns = {}
do
 local porcelain = Color3.fromRGB(244,242,219)
 local steelBlue = Color3.fromRGB(92,124,145)
 local rim = Color3.fromRGB(189,213,218)
 local rubber = Color3.fromRGB(24,33,49)
 local black = Color3.fromRGB(12,21,32)
 local brassGold = Color3.fromRGB(247,169,32)
 local paleGold = Color3.fromRGB(255,215,84)
 local amber = Color3.fromRGB(255,177,49)
 local orange = Color3.fromRGB(242,88,22)
 local signal = Color3.fromRGB(255,237,148)
 local plum = Color3.fromRGB(112,67,182)
 local uv = Color3.fromRGB(207,147,255)
 local aqua = Color3.fromRGB(84,237,255)
 local enamel = Enum.Material.SmoothPlastic

 local function box(m,n,x,y,z,w,h,d,c,rot,material)
  return piece(m,n,{w,h,d},{x,y,z},c,material,rot)
 end
 local function disk(m,n,y,d,h,c,surface)
  return cylinder(m,n,0,y,0,h,d,c,true,surface)
 end
 local function sphere(m,n,x,y,z,d,c,material)
  local p=box(m,n,x,y,z,d,d,d,c,nil,material)
  p.Shape=Enum.PartType.Ball
  return p
 end

 -- A split ceramic sleeve and transparent sample window expose the rust-red core.
 function marsDesigns.regolith(m)
  cylinder(m,"Regolith core",0,.66,0,1.52,.85,Color3.fromRGB(172,65,35),false,Enum.Material.Slate)
  local tube=cylinder(m,"Sample window",0,.66,0,1.54,1.03,Color3.fromRGB(186,239,244),false,Enum.Material.Glass)
  tube.Transparency=.69
  for s=-1,1,2 do
   cylinder(m,"Dust seal",s*.75,.66,0,.19,1.15,rubber)
   cylinder(m,"Assay ring",s*.855,.66,0,.09,1.2,amber,false,neon)
   cylinder(m,"Ceramic jacket",s*1.065,.66,0,.35,1.32,porcelain,false,enamel)
   cylinder(m,"Retaining collar",s*1.27,.66,0,.12,1.13,steelBlue)
   cylinder(m,"Cap",s*1.373,.66,0,.105,.92,brassGold)
   cylinder(m,"Sampling valve",s*1.445,.66,0,.08,.54,rubber)
   box(m,"Tie rail",0,.46,.484*s,1.86,.125,.095,steelBlue)
   box(m,"Handle riser",.96*s,1.37,0,.17,.48,.21,rubber)
  end
  box(m,"Lift handle",0,1.59,0,2.095,.19,.23,brassGold)
  box(m,"Grip",0,1.59,0,1.08,.22,.26,black)
  for i=-2,2 do
   local a=.95+i*2.35
   box(m,"Ore chip",i*.246,.66+.37*math.cos(a),.37*math.sin(a),.19,.18,.2,
    if i%2==0 then orange else Color3.fromRGB(248,156,78),turn(8*i,24*i,32))
  end
 end

 -- A rover wheel rests on its side so the deep tyre and spoke pattern read from above.
 function marsDesigns.roverHub(m)
  disk(m,"Tyre",.56,2.75,1.01,rubber,enamel)
  for j=0,13 do
   local a=j*alpha/14
   box(m,"Tread",1.366*math.cos(a),.559,1.366*math.sin(a),.28,1.118,.43,
    if j%7==2 then steelBlue else Color3.fromRGB(57,72,86),turn(0,-math.deg(a),0),enamel)
  end
  disk(m,"Bead",1.06,2.36,.15,porcelain)
  disk(m,"Violet wheel rim",1.145,2.12,.11,uv,neon)
  disk(m,"Spoke recess",1.205,1.84,.09,black)
  for i=0,2 do
   box(m,"Spoke",0,1.262,0,1.96,.14,.22,porcelain,turn(0,i*60+10,0))
  end
  disk(m,"Axle boss",1.38,.95,.25,plum)
  disk(m,"Hub ring",1.515,.69,.1,rim)
  disk(m,"Drive socket",1.594,.49,.11,uv,neon)
  disk(m,"Lug",1.665,.24,.06,black)
  for s=-1,1,2 do
   box(m,"Inspection paint",1.252*s,1.086,0,.37,.09,.38,uv,nil,neon)
  end
 end

 -- An open relay with exposed pins, a copper winding and a bolt on the cover.
 function marsDesigns.gold(m)
  box(m,"Socket carrier",-.27,.165,0,2.07,.33,1.61,rubber)
  box(m,"Insulator",-.37,.77,0,1.77,.99,1.45,brassGold)
  box(m,"Pin block",.639,.72,0,.36,1.04,1.47,porcelain)
  for i=-1,1 do
   box(m,"Prong base",.834,.64,i*.47,.16,.51,.37,rubber)
   box(m,"Gold contact",1.14,.66,i*.47,.56,.27,.25,paleGold)
  end
  box(m,"Cap",-.33,1.326,0,1.97,.22,1.63,paleGold)
  box(m,"ID field",-.34,1.458,0,1.52,.067,1.29,rubber)
  for s=-1,1,2 do
   box(m,"Side recess",-.355,.761,s*.725,1.43,.74,.134,black)
   for i=-2,2 do
    box(m,"Coil",-.36+i*.224,.74,s*.794,.134,.61,.144,orange,turn(0,0,-12))
   end
  end
  piece(m,"Bolt crown",{.08,.61,.68},{-.433,1.54,-.256},signal,neon,turn(0,0,90),"wedge")
  piece(m,"Bolt tail",{.08,.61,.68},{-.227,1.54,.256},signal,neon,turn(0,180,90),"wedge")
 end

 -- Two hollow concentric races around individual polished rolling elements.
 function marsDesigns.bearing(m)
  for j=0,11 do
   local a=j*alpha/12
   local c,s=math.cos(a),math.sin(a)
   local angle=turn(0,-math.deg(a),0)
   box(m,"Outer race",1.31*c,.312,1.31*s,.27,.624,.709,brassGold,angle)
   box(m,"Inner race",.573*c,.307,.573*s,.206,.614,.316,paleGold,angle)
   sphere(m,"Ball",.93*c,.442,.93*s,.46,porcelain,metal)
  end
 end

 -- A flexible data ribbon arches between a blue socket and a plug with gold fingers.
 function marsDesigns.connector(m)
  local navy=Color3.fromRGB(31,83,166)
  for s=-1,1,2 do
   box(m,"Socket",s*.95,.315,0,.42,.63,1.59,rubber)
   box(m,"Lock",s*.931,.49,0,.386,.34,1.67,brassGold)
   box(m,"Ceramic tab",s*.93,.701,0,.25,.107,1.055,porcelain)
   box(m,"Cable",s*.587,.658,0,.92,.187,1.17,navy,turn(0,0,-s*44),enamel)
   for j=-1,1 do
    box(m,"Data trace",s*.679,.752,j*.337,.913,.067,.117,
     if j==0 then porcelain else aqua,turn(0,0,-s*44),if j==0 then enamel else neon)
   end
  end
  box(m,"Bend",0,.944,0,.637,.185,1.17,navy,nil,enamel)
  for j=-1,1 do
   box(m,"Bus",0,1.071,j*.337,.518,.067,.117,if j==0 then porcelain else aqua,nil,if j==0 then enamel else neon)
  end
  box(m,"Blue socket", -1.234,.323,0,.28,.45,1.39,navy)
  box(m,"Slot", -1.381,.32,0,.043,.206,1.09,black)
  for j=-2,2 do box(m,"Finger",1.298,.313,j*.265,.313,.157,.148,paleGold) end
 end

 function marsDesigns.sensor(m)
  disk(m,"Magnetic shoe",.118,1.92,.236,rubber)
  disk(m,"Safety base",.356,1.82,.274,orange)
  disk(m,"White band",.533,1.86,.126,porcelain,enamel)
  disk(m,"Grille base",.667,1.747,.165,rubber)
  disk(m,"Amber diffuser",1.208,1.261,.994,Color3.fromRGB(255,131,30),neon)
  disk(m,"Filament",1.211,1.31,.246,signal,neon)
  for i=0,5 do
   local a=i*alpha/6
   cylinder(m,"Guard",.76*math.cos(a),1.217,.76*math.sin(a),1.078,.119,steelBlue,true)
  end
  disk(m,"Crown",1.794,1.794,.182,rubber)
  disk(m,"Beacon rim",1.949,1.47,.168,brassGold)
  disk(m,"Reflector",2.051,1.132,.093,porcelain)
  sphere(m,"Optic",0,2.086,0,.768,Color3.fromRGB(255,134,37),neon)
 end
end

designs.titanSignal=designs.buoy

function ScrapModel.create(id,biome)
	local data = ScrapData.Types[id]
	local model = Instance.new("Model")
	model.Name = "Scrap_"..id
	local core = piece(model,"Pickup",{.1,.1,.1},{0,.32,0},steel)
	core.Transparency = 1
	core.CastShadow = false
	model.PrimaryPart = core
	local onMars = biome=="mars" and marsDesigns[id]
	if onMars then
		onMars(model)
	else
		designs[id](model)
		model:ScaleTo(data.size/2.2)
	end
	return model
end

return ScrapModel
