local Marketplace=game:GetService("MarketplaceService")
local player=game:GetService("Players").LocalPlayer
local storage=game:GetService("ReplicatedStorage")
local Catalog=require(storage.Shared:WaitForChild("PassCatalog"))
local remote=storage.Remotes:WaitForChild("PassRequest")
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local Session=require(script.Parent:WaitForChild("UiSession"))

local box=Ui.modal(Ui.screen("PremiumStore",42),"premiumStore",710,574,true)
local title=Ui.label(box,16,8,330,32,"",{heading=true,size=24})
title.Size=UDim2.new(1,-72,0,32)
local timer=Ui.label(box,16,50,365,23,"",{size=15,color=Ui.amber})
local timerFill,timerTrack=Ui.bar(box,16,75,0,8)
timerTrack.Size=UDim2.new(1,-36,0,8)
local deposit=Ui.button(box,16,91,180,32,"",{size=15,skin="orange",id="premiumStore.deposit"})
local notice=Ui.label(box,16,86,400,45,"",{size=14,color=Ui.muted})
notice.TextWrapped=true
deposit.Activated:Connect(function() remote:FireServer("deposit") end)

local list=Instance.new("ScrollingFrame")
list.Name="Offers"
list.Position=UDim2.fromOffset(16,137)
list.Size=UDim2.new(1,-32,1,-152)
list.BackgroundTransparency=1
list.BorderSizePixel=0
list.ScrollBarThickness=6
list.CanvasSize=UDim2.new()
list.AutomaticCanvasSize=Enum.AutomaticSize.Y
list.Parent=box
local layout=Instance.new("UIGridLayout")
layout.CellPadding=UDim2.fromOffset(8,8)
layout.SortOrder=Enum.SortOrder.LayoutOrder
layout.Parent=list
local function arrange()
	local columns=if box.Size.X.Offset>=570 then 2 else 1
	layout.FillDirectionMaxCells=columns
	layout.CellSize=UDim2.new(1/columns,-(8*(columns-1)+8)/columns,0,124)
end
box:GetPropertyChangedSignal("Size"):Connect(arrange)
arrange()

local cards={}
local store=UITheme.Template("19. Магазин")
local skins={GoldenPress=store["Товар: Золотой пресс"],Generator=store["Товар: Генератор"]}
local icons={DoublePress="press",AutoDeposit="automation",Workshop="pressEngineering",VIP="luck",
	GoldenPress="income",Generator="overload",ResearchDrone="drone",FinishModule="cap",ServerBoost="impulse"}
for group,items in {Catalog.Passes,Catalog.Products} do
	for _,item in items do
		local card=Ui.plate(list,0,0,100,124,skins[item.key] or skins.Generator)
		card.Name=item.key
		card.LayoutOrder=#cards+1
		local icon=UITheme.BranchIcon(card,icons[item.key] or "income",Ui.amber)
		icon.AnchorPoint=Vector2.zero
		icon.Position=UDim2.fromOffset(10,11)
		local heading=Ui.label(card,60,8,0,24,"",{heading=true,size=17})
		heading.Size=UDim2.new(1,-70,0,24)
		local desc=Ui.label(card,60,33,0,39,"",{size=13,color=Ui.muted})
		desc.Size=UDim2.new(1,-70,0,39)
		desc.TextWrapped=true
		local ownership,track=Ui.bar(card,11,101,0,8)
		track.Size=UDim2.new(.5,-15,0,8)
		track.Visible=group==1
		local buy=Ui.button(card,0,79,0,34,"",{skin="orange",size=14,striped=false,id="premiumStore.buy." .. item.key})
		buy.Position=UDim2.new(.5,0,0,79)
		buy.Size=UDim2.new(.5,-11,0,34)
		buy.Activated:Connect(function()
			if item.id<=0 or not buy.Interactable then return end
			if group==1 then
				Marketplace:PromptGamePassPurchase(player,item.id)
			else
				remote:FireServer(item.id)
			end
		end)
		table.insert(cards,{item=item,pass=group==1,heading=heading,desc=desc,buy=buy,ownership=ownership})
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
	local countdown=if golden then "+50%  "..clockText(seconds)
		else I18n.t("premium.nextGoldenShort",clockText(seconds))
	shortcut.Text=I18n.t("premium.title").."\n"..countdown
	if endsAt>now then shortcut.Text..="\n×2  "..clockText(endsAt-now) end
	if Session.modal~="premiumStore" then return end
	title.Text=I18n.t("premium.title")
	timer.Size=UDim2.new(1,-32,0,23)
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
	notice.Size=UDim2.new(1,-32,0,44)
	notice.Visible=errorKey~=nil or (not ready and not auto)
	notice.Text=I18n.t(errorKey or "premium.unavailable")
	for _,card in cards do
		local item=card.item
		local owned=card.pass and player:GetAttribute(item.key)==true
		local pending=item.key=="FinishModule" and player:GetAttribute("ModulePurchasePending")==true
		card.ownership.Size=UDim2.fromScale(if owned then 1 else 0,1)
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
