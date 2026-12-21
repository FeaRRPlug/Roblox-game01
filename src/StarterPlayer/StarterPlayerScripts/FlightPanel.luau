local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local atlasIcon=require(script.Parent:WaitForChild("IconAtlas"))
local FlightPanel={}

function FlightPanel.symbol(button,kind,lit,kg)
	if button:GetAttribute("Icon")==kind..tostring(lit)..kg then return end
	button:SetAttribute("Icon",kind..tostring(lit)..kg)
	local old=button:FindFirstChild("Glyph",true)
	if old then old:Destroy() end
	button.BackgroundColor3=UITheme.Colors.Inset
	button.Surface.UIStroke.Color=if lit then UITheme.Colors.Mint else UITheme.Colors.Steel
	button.Surface.UIStroke.Thickness=if lit then 3 else 1
	button.TextColor3=if lit then UITheme.Colors.Mint else Ui.ink
	button.Text=""
	local sprite=atlasIcon(button.Surface.Foreground,kind,48,UDim2.fromScale(.5,.5))
	if sprite then
		sprite.Name="Glyph"
		sprite.ZIndex=button.Surface.Foreground.ZIndex
		return
	end
	local icon=Ui.frame(button,0,0,48,48)
	icon.Name="Glyph"
	icon.BackgroundTransparency=1
	icon.AnchorPoint=Vector2.new(.5,.5)
	icon.Position=UDim2.fromScale(.5,.5)
	local ink=button.TextColor3
	local accent=if lit then ink else Ui.amber
	local function bar(x,y,w,h,a,c)
		local line=Ui.frame(icon,x,y,w,h,c or ink)
		line.AnchorPoint=Vector2.new(.5,.5)
		line.Rotation=a or 0
		Ui.corner(line,1)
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
		bar(24,37-h/2,15,h,0,accent)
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
			bar(24+16*math.cos(r),24+16*math.sin(r),3,20,60*j,accent)
			if j%2==0 then bar(24+9*math.sin(r),24+9*math.cos(r),3,19,-60*j,accent) end
		end
	else button.Text=kind.." "..kg end
end
return FlightPanel
