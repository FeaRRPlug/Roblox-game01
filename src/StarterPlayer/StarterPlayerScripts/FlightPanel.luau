local Base=require(script.Parent:WaitForChild("LegacyUi"))
local Ui=table.clone(Base)
local rgb=Color3.fromRGB
Ui.ink=rgb(255,240,217)
Ui.muted=rgb(226,198,161)
Ui.amber=rgb(255,171,66)
Ui.dark=rgb(30,23,20)
Ui.paper=rgb(49,37,29)
Ui.inset=rgb(85,60,42)
function Ui.label(parent,x,y,w,h,content,options)
	local opt=table.clone(options or {})
	opt.color=opt.color or Ui.ink
	local result=Base.label(parent,x,y,w,h,content,opt)
	result.TextScaled=true
	local limits=result:FindFirstChildOfClass("UITextSizeConstraint")
	limits.MaxTextSize=opt.size or 16
	limits.MinTextSize=10
	limits.Parent=result
	return result
end
function Ui.modal(parent,key,w,h)
	local panel=Base.modal(parent,key,w,h,false,true)
	panel.BackgroundColor3=Ui.paper
	panel.BackgroundTransparency=0
	Base.corner(panel,12)
	Base.outline(panel,rgb(166,109,55))
	return panel
end
function Ui.plate(host,x,y,w,h)
	local p=Base.frame(host,x,y,w,h,Ui.inset)
	Base.corner(p,7)
	return p
end
function Ui.button(host,x,y,w,h,content,options)
	local opts=table.clone(options or {})
	local primary=opts.skin=="orange" or opts.background==Ui.amber
	opts.skin="bare"
	opts.color=if primary then Ui.dark else Ui.ink
	opts.background=if primary then Ui.amber else Ui.inset
	local b=Base.button(host,x,y,w,h,content,opts)
	b.BackgroundTransparency=0
	Base.corner(b,9)
	b.TextScaled=true
	local limits=b:FindFirstChildOfClass("UITextSizeConstraint")
	limits.MaxTextSize=opts.size or 17
	limits.MinTextSize=10
	limits.Parent=b
	return b
end
function Ui.bar(host,x,y,w,h)
	local back=Base.frame(host,x,y,w,h,Ui.inset)
	Base.corner(back,h/2)
	local fill=Base.frame(back,0,0,0,h,Ui.amber)
	Base.corner(fill,h/2)
	return fill
end
function Ui.symbol(button,kind,lit,kg)
	if button:GetAttribute("Icon")==kind..tostring(lit)..kg then return end
	button:SetAttribute("Icon",kind..tostring(lit)..kg)
	local old=button:FindFirstChild("Glyph")
	if old then old:Destroy() end
	local icon=Base.frame(button,0,0,48,48,Ui.dark)
	icon.Name="Glyph"
	icon.BackgroundTransparency=1
	icon.AnchorPoint=Vector2.new(.5,.5)
	icon.Position=UDim2.fromScale(.5,.5)
	button.BackgroundColor3=if lit then Ui.amber else Ui.inset
	button.Text=""
	local ink=if lit then Ui.dark else Ui.ink
	local function bar(x,y,w,h,a,c)
		local line=Base.frame(icon,x,y,w,h,c or ink)
		line.AnchorPoint=Vector2.new(.5,.5)
		line.Rotation=a or 0
		Base.corner(line,1)
		return line
	end
	local function outline(w,h,round)
		local ring=bar(24,24,w,h)
		ring.BackgroundTransparency=1
		ring:FindFirstChildOfClass("UICorner").CornerRadius=UDim.new(0,round)
		local stroke=Instance.new("UIStroke")
		stroke.Thickness=3
		stroke.Color=ink
		stroke.Parent=ring
	end
	if kind=="full" or kind=="low" then
		outline(23,35,3)
		bar(24,4,11,4)
		local h=if kind=="full" then 27 else 8
		bar(24,37-h/2,15,h,0,Ui.amber)
	elseif kind=="square" or kind=="circle" then
		outline(30,30,if kind=="square" then 2 else 16)
	elseif kind=="triangle" then
		bar(24,38,35,3);bar(15.5,23,36,3,-60);bar(32.5,23,36,3,60)
	elseif kind=="snow" then
		for a=0,300,60 do
			local r=math.rad(a)
			bar(24+10*math.cos(r),24+10*math.sin(r),20,3,a)
			for _,k in {-1,1} do
				local x=15*math.cos(r)-3*k*math.sin(r)
				local y=15*math.sin(r)+3*k*math.cos(r)
				bar(24+x,24+y,9,3,a+45*k)
			end
		end
	elseif kind=="ice" then
		for j=0,5 do
			local r=math.rad(j*60)
			bar(24+16*math.cos(r),24+16*math.sin(r),3,20,60*j,Ui.amber)
			if j%2==0 then bar(24+9*math.sin(r),24+9*math.cos(r),3,19,-60*j,Ui.amber) end
		end
	else button.Text=kind.." "..kg end
end
return Ui
