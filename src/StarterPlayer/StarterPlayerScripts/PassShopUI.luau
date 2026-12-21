local Marketplace=game:GetService("MarketplaceService")
local player=game:GetService("Players").LocalPlayer
local storage=game:GetService("ReplicatedStorage")
local Catalog=require(storage.Shared:WaitForChild("PassCatalog"))
local basePayout=require(storage.Shared:WaitForChild("Config")).Economy.DepositBonus
local remote=storage.Remotes:WaitForChild("PassRequest")
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local Session=require(script.Parent:WaitForChild("UiSession"))

local box=Ui.modal(Ui.screen("PremiumStore",42),"premiumStore",752,480,true)
local title=Ui.modalTitle(box,"shop")
local store=UITheme.Template("19. Магазин")
local badge=Ui.plate(box,0,10,151,25,store["Плашка: Пропуски навсегда"])
badge.Position=UDim2.new(1,-199,0,10)
badge.InnerRim.UIStroke.Color=Ui.amber
local badgeText=Ui.label(badge,4,0,143,25,"",{size=12,center=true,heading=true})
local timer=Ui.button(box,16,0,365,28,"",{size=14,id="premiumStore.golden"})
timer.Position=UDim2.new(0,16,1,-45)
timer.Activated:Connect(function() Session.show("goldenHour") end)
local goldenBox=Ui.modal(box:FindFirstAncestorWhichIsA("ScreenGui"),"goldenHour",378,267)
local goldenTitle=Ui.label(goldenBox,17,7,310,33,"",{heading=true,size=24})
local goldenSkin=UITheme.Template("20. Золотой час")
local countdownCard=Ui.plate(goldenBox,17,55,344,60,goldenSkin["Таймер события"])
countdownCard.InnerRim.UIStroke.Color=Ui.amber
local clock=Ui.label(countdownCard,9,2,326,36,"",{heading=true,size=31,center=true})
local phase=Ui.label(countdownCard,9,38,326,18,"",{size=13,center=true,color=Ui.muted})
local bonus=Ui.label(goldenBox,17,121,344,31,"",{heading=true,size=18,color=Ui.amber,center=true})
local normal=Ui.label(Ui.plate(goldenBox,17,159,165,86,goldenSkin["Обычно"]),8,6,149,74,"",{heading=true,size=19,center=true})
local boostedCard=Ui.plate(goldenBox,196,159,165,86,goldenSkin["С бонусом"])
boostedCard.InnerRim.UIStroke.Color=Ui.amber
local boosted=Ui.label(boostedCard,8,6,149,74,"",{heading=true,size=19,center=true,color=Ui.amber})
normal.TextWrapped=true
boosted.TextWrapped=true
local timerFill,timerTrack=Ui.bar(box,16,0,0,6)
timerTrack.Position=UDim2.new(0,16,1,-13)
timerTrack.Size=UDim2.new(1,-36,0,8)
timerFill.BackgroundColor3=Ui.amber
local deposit=Ui.button(box,16,0,180,32,"",{size=15,skin="orange",striped=false,id="premiumStore.deposit"})
deposit.Position=UDim2.new(0,16,1,-82)
local notice=Ui.label(box,16,0,400,32,"",{size=14,color=Ui.muted})
notice.Position=UDim2.new(0,16,1,-82)
notice.TextWrapped=true
deposit.Activated:Connect(function() remote:FireServer("deposit") end)

local list=Instance.new("ScrollingFrame")
list.Name="Offers"
list.Position=UDim2.fromOffset(16,57)
list.Size=UDim2.new(1,-32,1,-108)
list.BackgroundTransparency=1
list.BorderSizePixel=0
list.ScrollBarThickness=6
list.CanvasSize=UDim2.new()
list.AutomaticCanvasSize=Enum.AutomaticSize.Y
list.Parent=box
local layout=Instance.new("UIGridLayout")
layout.CellPadding=UDim2.fromOffset(12,10)
layout.SortOrder=Enum.SortOrder.LayoutOrder
layout.Parent=list
local function arrange()
	local columns=if box.Size.X.Offset>=560 then 2 else 1
	layout.FillDirectionMaxCells=columns
	layout.CellSize=UDim2.new(1/columns,-(12*(columns-1)+8)/columns,0,149)
	badge.Visible=box.Size.X.Offset>=455
	title.Size=UDim2.new(1,if badge.Visible then -251 else -93,0,37)
end
box:GetPropertyChangedSignal("Size"):Connect(arrange)
arrange()

local cards={}
local skins={GoldenPress=store["Товар: Золотой пресс"],Generator=store["Товар: Генератор"]}
local featured={GoldenPress=1,Generator=2}
local tints={Color3.fromRGB(75,197,213),Ui.amber,Color3.fromRGB(238,115,78),Color3.fromRGB(161,106,237)}
local icons={DoublePress="press",AutoDeposit="automation",Workshop="pressEngineering",VIP="luck",
	GoldenPress="press",Generator="overload",ResearchDrone="drone",FinishModule="cap",ServerBoost="impulse"}
for group,items in {Catalog.Passes,Catalog.Products} do
	for _,item in items do
		local card=Ui.plate(list,0,0,100,149,skins[item.key] or skins.Generator)
		card.Name=item.key
		card.LayoutOrder=featured[item.key] or #cards+3
		local tint=if item.key=="GoldenPress" then Ui.amber elseif item.key=="Generator" then tints[3] else tints[#cards%#tints+1]
		card.InnerRim.UIStroke.Color=tint
		local art=Ui.frame(card,10,10,95,129,tint:Lerp(UITheme.Colors.Track,.87))
		Ui.corner(art,6)
		Ui.outline(art,tint:Lerp(UITheme.Colors.Track,.45))
		local icon=UITheme.BranchIcon(art,icons[item.key] or "income",tint)
		icon.AnchorPoint=Vector2.new(.5,.5)
		icon.Position=UDim2.fromScale(.5,.48)
		icon.BackgroundTransparency=1
		icon:FindFirstChildOfClass("UIStroke"):Destroy()
		local iconScale=Instance.new("UIScale")
		iconScale.Scale=1.55
		iconScale.Parent=icon
		local kind=Ui.label(card,115,10,0,20,"",{heading=true,size=12,color=tint})
		kind.Size=UDim2.new(1,-126,0,20)
		local heading=Ui.label(card,115,34,0,25,"",{heading=true,size=17})
		heading.Size=UDim2.new(1,-126,0,25)
		local desc=Ui.label(card,115,62,0,40,"",{size=13,color=Ui.muted})
		desc.Size=UDim2.new(1,-126,0,40)
		desc.TextWrapped=true
		local ownership,track=Ui.bar(art,9,115,77,6)
		track.Visible=group==1
		local buy=Ui.button(card,115,105,0,34,"",{skin="orange",size=15,striped=false,id="premiumStore.buy." .. item.key})
		buy.Size=UDim2.new(1,-126,0,34)
		buy.Activated:Connect(function()
			if item.id<=0 or not buy.Interactable then return end
			if group==1 then
				Marketplace:PromptGamePassPurchase(player,item.id)
			else
				remote:FireServer(item.id)
			end
		end)
		table.insert(cards,{item=item,pass=group==1,heading=heading,desc=desc,buy=buy,ownership=ownership,kind=kind})
	end
end

local function clockText(seconds)
	local time=math.max(0,math.ceil(seconds))
	if time>=3600 then return string.format("%d:%02d:%02d",math.floor(time/3600),math.floor(time/60)%60,time%60) end
	return string.format("%02d:%02d",math.floor(time/60),time%60)
end

local function refresh(shortcut)
	local now=workspace:GetServerTimeNow()
	local endsAt=workspace:GetAttribute("PressBoostUntil") or 0
	local golden,seconds,phaseLength=Catalog.goldenHour(math.floor(now),workspace:GetAttribute("QuickGoldenHour"))
	local goldenText=I18n.t(if golden then "premium.golden" else "premium.nextGolden",clockText(seconds))
	local caption=I18n.t("premium.title")
	if not shortcut:GetAttribute("Stacked") then
		local countdown=if shortcut.AbsoluteSize.X < 150 then clockText(seconds) elseif golden then "+50%  "..clockText(seconds)
			else I18n.t("premium.nextGoldenShort",clockText(seconds))
		caption..="\n"..countdown
		if endsAt>now then caption..="\nx2  "..clockText(endsAt-now) end
	end
	shortcut.Text=caption
	if Session.modal=="goldenHour" then
		goldenTitle.Text=I18n.t("golden.title")
		clock.Text=clockText(seconds)
		phase.Text=I18n.t(if golden then "golden.active" else "golden.next")
		bonus.Text=I18n.t("golden.bonus")
		normal.Text=I18n.t("golden.base").."\n"..basePayout
		boosted.Text=I18n.t("golden.boosted").."\n"..Catalog.pressCoins(basePayout,{},true,false,0)
		return
	end
	if Session.modal~="premiumStore" then return end
	title.Text=I18n.t("premium.title")
	badgeText.Text=I18n.t("premium.permanent")
	timer.Size=UDim2.new(1,-32,0,27)
	timer.Text=goldenText
	timerFill.Size=UDim2.fromScale(math.clamp(1-seconds/phaseLength,0,1),1)
	if endsAt>now then timer.Text..="  ·  "..I18n.t("premium.boost",clockText(endsAt-now)) end
	local errorKey=player:GetAttribute("StoreNotice")
	local auto=player:GetAttribute("AutoDeposit")==true
	local ready=workspace:GetAttribute("StoreEnabled")==true and player:GetAttribute("StoreReady")==true
	local cooldown=(player:GetAttribute("AutoDepositUntil") or 0)-now
	deposit.Visible=auto and not errorKey
	deposit.Interactable=auto and cooldown<=0
	deposit.Selectable=deposit.Interactable
	deposit.Text=if cooldown>0 then I18n.t("premium.deposit").." "..clockText(cooldown) else I18n.t("premium.deposit")
	notice.Size=UDim2.new(1,-32,0,32)
	notice.Visible=errorKey~=nil or (not ready and not auto)
	notice.Text=I18n.t(errorKey or "premium.unavailable")
	list.Size=UDim2.new(1,-32,1,if notice.Visible or deposit.Visible then -145 else -108)
	for _,card in cards do
		local item=card.item
		local owned=card.pass and player:GetAttribute(item.key)==true
		local pending=item.key=="FinishModule" and player:GetAttribute("ModulePurchasePending")==true
		card.ownership.Size=UDim2.fromScale(if owned then 1 else 0,1)
		card.kind.Text=I18n.t(if card.pass then "premium.permanent" else "premium.oneTime")
		card.heading.Text=I18n.t("premium."..item.key)
		card.desc.Text=I18n.t("premium.desc."..item.key)
		local buy=card.buy
		buy.Interactable=ready and item.id>0 and not owned and not pending
		buy.Selectable=buy.Interactable
		buy.Text=I18n.t(if owned then "upgrade.owned" elseif pending then "premium.pending"
			elseif item.id==0 or not ready then "premium.off" else "premium.buy")
	end
end

return function(shortcut)
	shortcut.Activated:Connect(function()
		if Session.started then Session.toggle("premiumStore") end
	end)
	I18n.Changed:Connect(function() refresh(shortcut) end)
	Session.Changed:Connect(function() refresh(shortcut) end)
	task.spawn(function()
		while shortcut.Parent do
			refresh(shortcut)
			task.wait(1)
		end
	end)
end
