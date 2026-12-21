local Marketplace=game:GetService("MarketplaceService")
local player=game:GetService("Players").LocalPlayer
local storage=game:GetService("ReplicatedStorage")
local Catalog=require(storage.Shared:WaitForChild("PassCatalog"))
local remote=storage.Remotes:WaitForChild("PassRequest")
local Ui=require(script.Parent:WaitForChild("Ui"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local Session=require(script.Parent:WaitForChild("UiSession"))

local box=Ui.modal(Ui.screen("PremiumStore",42),"premiumStore",520,534,true)
local title=Ui.label(box,16,8,330,32,"",{heading=true,size=24})
local timer=Ui.label(box,16,50,365,23,"",{size=15,color=Ui.amber})
local deposit=Ui.button(box,16,78,180,30,"",{size=15,skin="orange",id="premiumStore.deposit"})
local notice=Ui.label(box,16,78,400,44,"",{size=14,color=Ui.muted})
notice.TextWrapped=true
deposit.Activated:Connect(function() remote:FireServer("deposit") end)

local list=Instance.new("ScrollingFrame")
list.Name="Offers"
list.Position=UDim2.fromOffset(14,126)
list.Size=UDim2.new(1,-28,1,-140)
list.BackgroundTransparency=1
list.BorderSizePixel=0
list.ScrollBarThickness=6
list.CanvasSize=UDim2.new()
list.AutomaticCanvasSize=Enum.AutomaticSize.Y
list.Parent=box
local layout=Instance.new("UIListLayout")
layout.Padding=UDim.new(0,8)
layout.SortOrder=Enum.SortOrder.LayoutOrder
layout.Parent=list

local cards={}
for group,items in {Catalog.Passes,Catalog.Products} do
	for _,item in items do
		local card=Ui.plate(list,0,0,100,78)
		card.Size=UDim2.new(1,-10,0,78)
		card.LayoutOrder=#cards+1
		local heading=Ui.label(card,10,5,120,23,"",{heading=true,size=16})
		heading.Size=UDim2.new(1,-100,0,23)
		local desc=Ui.label(card,10,29,100,44,"",{size=13,color=Ui.muted})
		desc.Size=UDim2.new(1,-100,0,44)
		desc.TextWrapped=true
		local buy=Ui.button(card,0,23,74,32,"",{skin="orange",size=13,id="premiumStore.buy." .. item.key})
		buy.Position=UDim2.new(1,-82,0,23)
		buy.Activated:Connect(function()
			if item.id<=0 or not buy.Interactable then return end
			if group==1 then
				Marketplace:PromptGamePassPurchase(player,item.id)
			else
				remote:FireServer(item.id)
			end
		end)
		table.insert(cards,{item=item,pass=group==1,heading=heading,desc=desc,buy=buy})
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
	local golden,seconds=Catalog.goldenHour(math.floor(now),workspace:GetAttribute("QuickGoldenHour"))
	local goldenText=I18n.t(if golden then "premium.golden" else "premium.nextGolden",clockText(seconds))
	local countdown=if golden then "+50%  "..clockText(seconds)
		else I18n.t("premium.nextGoldenShort",clockText(seconds))
	shortcut.Text=I18n.t("premium.title").."\n"..countdown
	if endsAt>now then shortcut.Text..="\n×2  "..clockText(endsAt-now) end
	if Session.modal~="premiumStore" then return end
	title.Text=I18n.t("premium.title")
	timer.Size=UDim2.new(1,-32,0,23)
	timer.Text=goldenText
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
