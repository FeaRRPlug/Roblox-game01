local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RocketProgress=require(Shared:WaitForChild("RocketProgress"))
local Route=require(Shared:WaitForChild("CampaignData"))
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))
local I18n=require(script.Parent:WaitForChild("I18n"))

local RocketUI={}
local colors=UITheme.Colors
local gui=Ui.screen("RocketBlueprint",36)
local card=Ui.modal(gui,"rocket",310,384,function(box)
	box.AnchorPoint=Vector2.new(1,0)
end)
card.Parent.Active=false
local scale=Instance.new("UIScale")
scale.Parent=card

function RocketUI.dock(top,width,height)
	card.Position=UDim2.new(1,-10,0,top)
	scale.Scale=math.max(.01,math.min(1,width/310,height/384))
end

local title=Ui.label(card,16,10,240,30,"",{heading=true,size=24})
local diagram=Ui.frame(card,14,53,282,207,colors.Track)
Ui.corner(diagram,8)
Ui.outline(diagram)
for x=15,267,19 do
	for y=12,196,19 do
		Ui.frame(diagram,x,y,1,1,colors.Steel).BackgroundTransparency=.45
	end
end

local function line(parent,a,b,width,color)
	local dx,dy=b[1]-a[1],b[2]-a[2]
	local element=Ui.frame(parent,(a[1]+b[1])/2,(a[2]+b[2])/2,math.sqrt(dx*dx+dy*dy)+.75,width,color)
	element.AnchorPoint=Vector2.new(.5,.5)
	element.Rotation=math.deg(math.atan2(dy,dx))
	return element
end

local function outline(parent,points,width,color)
	local lines={}
	for i,a in points do
		lines[i]=line(parent,a,points[i%#points+1],width,color)
	end
	return lines
end

local function box(width,height)
	return {{0,6},{6,0},{width-6,0},{width,6},{width,height-6},{width-6,height},{6,height},{0,height-6}}
end

local boosterShape={{0,12},{10,0},{20,12},{20,38},{16,42},{4,42},{0,38}}
local shapes={
	{98,175,48,25,{{12,0},{36,0},{48,24},{0,24}}},
	{94,96,56,70,box(56,70)},
	{69,101,20,42,boosterShape},
	{156,101,20,42,boosterShape},
	{44,123,20,42,boosterShape},
	{181,123,20,42,boosterShape},
	{98,68,48,24,box(48,24)},
	{96,43,52,21,box(52,21)},
	{97,7,50,32,{{25,0},{34,7},{45,20},{50,32},{0,32},{5,20},{16,7}}},
	{100,168,44,5,{{0,0},{44,0},{44,5},{0,5}}},
}
for _,pair in {{{89,123},{94,123}},{{150,123},{156,123}},{{64,148},{94,148}},
	{{150,148},{181,148}},{{150,78},{210,78}},{{147,30},{210,30}},{{146,188},{203,188}}} do
	line(diagram,pair[1],pair[2],1,colors.Steel)
end
local headingNose=Ui.label(diagram,214,21,64,16,"",{size=10,color=Ui.muted})
local headingBody=Ui.label(diagram,214,64,64,25,"",{size=10,color=Ui.muted})
headingBody.TextWrapped=true
local headingEngine=Ui.label(diagram,207,178,70,19,"",{size=10,color=Ui.muted})

local moduleName=Ui.label(card,16,264,192,25,"",{heading=true,size=17})
local amount=Ui.label(card,209,264,84,25,"",{size=15,right=true,color=Ui.amber})
local track,bar=UITheme.CreateProgressBar(card,"BuildProgress",UDim2.fromOffset(278,7))
track.Position=UDim2.fromOffset(16,294)
local program=Ui.label(card,16,306,278,23,"",{size=14,color=Ui.muted})
local launch=Ui.button(card,16,335,278,36,"",{size=16,skin="orange",
	source=UITheme.Template("15. Ракета · Арес", "Кнопка: Запустить", "Поверхность")})
UITheme.RegisterElement("rocket.launch",launch)
local titleStatus=Ui.label(card,16,336,278,34,"",{size=13,color=Ui.muted})
titleStatus.TextWrapped=true

local state
local picked
local nodes={}
local function sectionName(index)
	local section=RocketProgress.Sections[index].name
	local number=section:match("^Booster(%d)$")
	return if number then I18n.t("section.Booster",tonumber(number)) else I18n.t("section."..section)
end

local function refresh()
	if UiSession.modal~="rocket" or not state then return end
	local active=state.rocketStage or 1
	local completed=state.rocketStagesCompleted or 0
	local costs=state.rocketCosts or RocketProgress.quote(1,1,0)
	local activePaid=state.rocketStagePaid or 0
	local job=state.campaign
	local planet=Route.worlds[state.biome]
	local expedition=planet and job and job.price
	if expedition then
		local previous=0
		completed=0
		costs={}
		for i,section in RocketProgress.Sections do
			local threshold=RocketProgress.ExpeditionThresholds[section.name]
			local boundary=math.floor(job.price*threshold)
			if boundary/job.price<threshold then boundary+=1 end
			costs[i]=boundary-previous
			if job.built>=boundary then completed=i end
			previous=boundary
		end
		active=math.min(completed+1,#costs)
		activePaid=job.built
		for i=1,completed do activePaid-=costs[i] end
	end
	local index=picked or active
	local full=costs[index]
	local paid=if index<=completed then full elseif index==active then activePaid else 0
	title.Text=if expedition then (if I18n.code()=="ru" then planet.ship else planet.english) else I18n.t("rocket",state.rocketTier or 1)
	headingNose.Text=I18n.t("section.Fairing")
	headingBody.Text=I18n.t("section.Upper")
	headingEngine.Text=I18n.t("section.Engine")
	headingEngine.TextColor3=if index==1 then Ui.amber else Ui.muted
	for i,node in nodes do
		local tint=if i==active and completed<i then colors.Yellow
			elseif i<=completed then colors.Mint else colors.Muted
		for _,stroke in node.lines do
			stroke.BackgroundColor3=tint
			stroke.BackgroundTransparency=if i==index or i==active then 0 else .30
		end
		node.badge.Visible=i==index
		node.badge.BackgroundColor3=tint
	end
	moduleName.Text=sectionName(index)
	amount.Text=if full>0 then paid.." / "..full else "—"
	bar.Size=UDim2.fromScale(if full>0 then paid/full else (if index<=completed then 1 else 0),1)
	program.Text=I18n.t("program.rocketCounter",completed,#RocketProgress.Sections,
		if expedition then job.round-1 else state.programCompleted or 0,#RocketProgress.Milestones)
	local phase=state.rocketPhase
	launch.Visible=expedition~=nil or ((phase=="ready" or phase=="launched") and state.programActive==0
		and state.programCompleted==#RocketProgress.Milestones)
	launch.Text=I18n.t(if expedition then "route.short" else "rocket.start")
	titleStatus.Visible=not launch.Visible
	titleStatus.Text=I18n.t(if (state.programTrial or 0)>0 then "trial.programHint" elseif phase=="ready" then "program.powerRunning" elseif state.quickRocketTest then "rocket.test" else "rocket.select")
end

for index,shape in shapes do
	local x,y,w,h,points=table.unpack(shape)
	local button=Instance.new("TextButton")
	button.Name=RocketProgress.Sections[index].name
	button.Position=UDim2.fromOffset(x,y)
	button.Size=UDim2.fromOffset(w,h)
	button.Text=""
	button.BackgroundTransparency=1
	button.AutoButtonColor=false
	button.Selectable=true
	button.Parent=diagram
	Ui.press(button)
	UITheme.RegisterElement("rocket.section."..button.Name,button)
	local lines=outline(button,points,1.8,Ui.muted)
	local badge=Ui.frame(button,w/2-3,h/2-3,6,6,Ui.amber)
	Ui.corner(badge,4)
	nodes[index]={lines=lines,badge=badge}
	button.Activated:Connect(function()
		picked=index
		refresh()
	end)
end

UiSession.Changed:Connect(refresh)
I18n.Changed:Connect(refresh)

function RocketUI.onLaunch(callback)
	launch.Activated:Connect(function()
		if launch.Visible then callback(state.rocketPhase) end
	end)
end

function RocketUI.open()
	picked=nil
	UiSession.show("rocket")
end

function RocketUI.toggle()
	picked=nil
	UiSession.toggle("rocket")
end

function RocketUI.setState(nextState)
	if not state or nextState.rocketTier~=state.rocketTier or nextState.biome~=state.biome then picked=nil end
	state=nextState
	refresh()
end

return RocketUI
