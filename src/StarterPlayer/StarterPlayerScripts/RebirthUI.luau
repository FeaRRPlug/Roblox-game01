local ReplicatedStorage=game:GetService("ReplicatedStorage")
local upgrades=require(ReplicatedStorage.Shared:WaitForChild("RebirthData")).Upgrades
local remotes=ReplicatedStorage:WaitForChild("Remotes")
local Ui=require(script.Parent:WaitForChild("LegacyUi"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))

local layout=Ui.shop
local gui=Ui.screen("RebirthStore",42)
local box=Ui.modal(gui,"rebirthShop",layout.width,layout.height,false,true)
local art=Ui.mount(box,"steel",0,"store")
local hasArtwork=art:GetAttribute("Atlas")==true
if not hasArtwork then
	Ui.plate(box,6,6,layout.width-12,112)
	Ui.frame(box,12,117,layout.width-24,2,Ui.line)
end

local title=Ui.label(box,32,28,layout.width-112,36,"",{heading=true,size=33,color=Ui.ink})
local subtitle=Ui.label(box,33,66,layout.width-66,23,"",{size=17,color=Ui.muted})
local balance=Ui.label(box,33,92,layout.width-66,22,"",{size=16,color=Ui.amber})
local cards={}
for index,upgrade in upgrades do
	local cx,cy,w,h,angle=table.unpack(layout.slots[index])
	local plate=Ui.frame(box,cx,cy,w,h,Ui.dark)
	plate.BackgroundTransparency=1
	plate.AnchorPoint=Vector2.new(.5,.5)
	plate.Rotation=angle
	if not hasArtwork then
		Ui.mount(plate,"orange",15)
	end
	local shadow=Ui.frame(plate,5,4,w-10,h-8,Color3.fromRGB(28,19,15))
	shadow.BackgroundTransparency=.22
	shadow.Visible=false
	Ui.corner(shadow,12)
	Ui.outline(shadow,Ui.amber)
	local label=Ui.label(plate,14,19,w-28,34,"",{center=true,heading=true,size=20,color=Ui.amberInk})
	label.TextWrapped=true
	local priceFrame=Ui.plate(plate,(w-136)/2,h-54,136,35,"orange")
	local buy=Ui.button(priceFrame,5,4,126,27,"",{size=15,color=Ui.ink,skin="steel"})
	buy.Activated:Connect(function()
		if buy.Active then remotes.RebirthShopRequest:FireServer(upgrade.id) end
	end)
	cards[upgrade.id]={plate=plate,shadow=shadow,label=label,buy=buy,cost=upgrade.cost}
end

local data
local function refresh()
	title.Text=I18n.t("rebirth.shop")
	subtitle.Text=I18n.t("rebirth.subtitle")
	local coins=if data then data.rebirthCoins else 0
	balance.Text=I18n.t("rebirth.balance",coins)
	for id,card in cards do
		local owned=data and data.rebirthOwned[id]
		local canBuy=data and data.rebirthReady and not owned and coins>=card.cost
		card.label.Text=I18n.t("rebirth.upgrade."..id)
		card.label.TextColor3=if owned then Ui.ink else Ui.amberInk
		card.shadow.Visible=owned==true
		card.buy.Text=if owned then I18n.t("upgrade.owned") else I18n.t("rebirth.price",card.cost)
		card.buy.Active=canBuy==true
		card.buy.Selectable=canBuy==true
	end
end

remotes.StateUpdate.OnClientEvent:Connect(function(state)
	data=state
	if UiSession.modal~="rebirthShop" then return end
	refresh()
	if state.message=="rebirth.bought" and cards[state.messageArg] then
		Ui.flash(cards[state.messageArg].plate)
	end
end)
I18n.Changed:Connect(refresh)
UiSession.Changed:Connect(function()
	if UiSession.modal=="rebirthShop" then refresh() end
end)

return {
	open=function()
		if UiSession.started then
			UiSession.show("rebirthShop")
			remotes.StateRequest:FireServer()
		end
	end,
	toggle=function()
		if UiSession.started then
			UiSession.toggle("rebirthShop")
			remotes.StateRequest:FireServer()
		end
	end,
}
