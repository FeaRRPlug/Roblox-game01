local ReplicatedStorage=game:GetService("ReplicatedStorage")
local upgrades=require(ReplicatedStorage.Shared:WaitForChild("RebirthData")).Upgrades
local remotes=ReplicatedStorage:WaitForChild("Remotes")
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))

local gui=Ui.screen("RebirthStore",42)
local box=Ui.modal(gui,"rebirthShop",696,424,true)
local title=Ui.label(box,18,8,198,32,"",{heading=true,size=24})
title.Size=UDim2.new(1,-72,0,32)
local subtitle=Ui.label(box,18,51,200,22,"",{size=15,color=Ui.muted})
subtitle.Size=UDim2.new(1,-36,0,22)
local shop=UITheme.Template("22. Мастерская")
local wallet=Ui.plate(box,18,77,215,27,shop["Баланс 2 450"])
local balance=Ui.label(wallet,10,1,195,24,"",{size=16,color=Ui.amber})
local listing=Instance.new("ScrollingFrame")
listing.Name="WorkshopUpgrades"
listing.Position=UDim2.fromOffset(18,114)
listing.Size=UDim2.new(1,-36,1,-127)
listing.BackgroundTransparency=1
listing.BorderSizePixel=0
listing.ScrollBarThickness=4
listing.ScrollingDirection=Enum.ScrollingDirection.Y
listing.AutomaticCanvasSize=Enum.AutomaticSize.Y
listing.Parent=box
local grid=Instance.new("UIGridLayout")
grid.CellPadding=UDim2.fromOffset(8,8)
grid.SortOrder=Enum.SortOrder.LayoutOrder
grid.Parent=listing
local function arrange()
	local columns=if box.Size.X.Offset>=570 then 3 else 2
	grid.FillDirectionMaxCells=columns
	grid.CellSize=UDim2.new(1/columns,-(8*(columns-1)+6)/columns,0,140)
end
box:GetPropertyChangedSignal("Size"):Connect(arrange)
arrange()
local labels={"Производство","Удача","Груз","Автосбор","Запуск","Вклад"}
local icons={"income","luck","cap","drone","impulse","pressEngineering"}
local cards={}
for index,upgrade in upgrades do
	local source=shop["Апгрейд: "..labels[index]]
	local plate=Ui.plate(listing,0,0,0,0,source)
	plate.Name=upgrade.id
	plate.LayoutOrder=index
	UITheme.BranchIcon(plate,icons[index],Ui.amber).Position=UDim2.new(.5,0,0,12)
	local label=Ui.label(plate,8,55,0,31,"",{center=true,heading=true,size=17})
	label.Size=UDim2.new(1,-16,0,31)
	local buy=Ui.button(plate,9,92,0,36,"",{size=15,skin="orange",enabled=false,
		source=source["Кнопка: 500"]["Поверхность"],striped=false})
	buy.Size=UDim2.new(1,-18,0,36)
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
