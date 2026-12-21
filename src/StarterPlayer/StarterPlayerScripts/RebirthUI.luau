local ReplicatedStorage=game:GetService("ReplicatedStorage")
local upgrades=require(ReplicatedStorage.Shared:WaitForChild("RebirthData")).Upgrades
local remotes=ReplicatedStorage:WaitForChild("Remotes")
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))

local gui=Ui.screen("RebirthStore",42)
local columns, cardWidth, cardHeight, gap = 2, 204, 90, 10
local width=36+columns*cardWidth+(columns-1)*gap
local height=108+math.ceil(#upgrades/columns)*(cardHeight+gap)
local box=Ui.modal(gui,"rebirthShop",width,height)
local title=Ui.label(box,18,8,width-72,32,"",{heading=true,size=24})
local subtitle=Ui.label(box,18,52,width-36,22,"",{size=15,color=Ui.muted})
local balance=Ui.label(box,18,76,width-36,22,"",{size=16,color=Ui.amber})
local cards={}
for index,upgrade in upgrades do
	local x=18+((index-1)%columns)*(cardWidth+gap)
	local y=108+math.floor((index-1)/columns)*(cardHeight+gap)
	local plate=Ui.plate(box,x,y,cardWidth,cardHeight,
		UITheme.Template("22. Мастерская", "Апгрейд: Производство"))
	plate.Name=upgrade.id
	local label=Ui.label(plate,10,7,cardWidth-20,32,"",{center=true,heading=true,size=17})
	local buy=Ui.button(plate,10,44,cardWidth-20,36,"",{size=15,skin="orange",enabled=false})
	UITheme.RegisterElement("rebirthShop.buy."..upgrade.id,buy)
	buy.Activated:Connect(function()
		if buy.Interactable then remotes.RebirthShopRequest:FireServer(upgrade.id) end
	end)
	cards[upgrade.id]={plate=plate,label=label,buy=buy,cost=upgrade.cost}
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
		card.label.TextColor3=if owned then UITheme.Colors.Mint else Ui.ink
		card.buy.Text=if owned then I18n.t("upgrade.owned") else I18n.t("rebirth.price",card.cost)
		card.buy.Interactable=canBuy==true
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
