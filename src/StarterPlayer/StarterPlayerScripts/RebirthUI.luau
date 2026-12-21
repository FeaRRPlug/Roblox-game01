local ReplicatedStorage=game:GetService("ReplicatedStorage")
local upgrades=require(ReplicatedStorage.Shared:WaitForChild("RebirthData")).Upgrades
local remotes=ReplicatedStorage:WaitForChild("Remotes")
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))

local gui=Ui.screen("RebirthStore",42)
local box=Ui.modal(gui,"rebirthShop",720,430,true)
local title=Ui.modalTitle(box,"workshop",156)
local shop=UITheme.Template("22. Мастерская")
local wallet=Ui.plate(box,0,10,105,25,shop["Баланс 2 450"])
wallet.Position=UDim2.new(1,-153,0,10)
UITheme.CreateIcon(wallet,"coin",18,UDim2.fromOffset(14,12),Ui.amber)
local balance=Ui.label(wallet,24,0,77,25,"",{size=15,heading=true,center=true,color=Ui.amber})
local listing=Instance.new("ScrollingFrame")
listing.Name="WorkshopUpgrades"
listing.Position=UDim2.fromOffset(18,57)
listing.Size=UDim2.new(1,-36,1,-73)
listing.BackgroundTransparency=1
listing.BorderSizePixel=0
listing.ScrollBarThickness=4
listing.ScrollingDirection=Enum.ScrollingDirection.Y
listing.AutomaticCanvasSize=Enum.AutomaticSize.Y
listing.Parent=box
local grid=Instance.new("UIGridLayout")
grid.CellPadding=UDim2.fromOffset(12,12)
grid.SortOrder=Enum.SortOrder.LayoutOrder
grid.Parent=listing
local function arrange()
	local columns=if box.Size.X.Offset>=570 then 3 else 2
	grid.FillDirectionMaxCells=columns
	grid.CellSize=UDim2.new(1/columns,-(12*(columns-1)+6)/columns,0,169)
end
box:GetPropertyChangedSignal("Size"):Connect(arrange)
arrange()
local labels={"Производство","Удача","Груз","Автосбор","Запуск","Вклад"}
local icons={"press","luck","collection","magnet","launch","growth"}
local tints={Ui.amber,UITheme.Colors.Mint,Ui.amber,Color3.fromRGB(255,106,91),
	Color3.fromRGB(100,204,245),UITheme.Colors.Mint}
local cards={}
for index,upgrade in upgrades do
	local source=shop["Апгрейд: "..labels[index]]
	local plate=Ui.plate(listing,0,0,0,0,source)
	plate.Name=upgrade.id
	plate.LayoutOrder=index
	local icon=UITheme.BranchIcon(plate,icons[index],tints[index])
	icon.Position=UDim2.new(.5,0,0,16)
	icon.BackgroundTransparency=1
	icon:FindFirstChildOfClass("UIStroke"):Destroy()
	local label=Ui.label(plate,8,65,0,33,"",{center=true,heading=true,size=18})
	label.Size=UDim2.new(1,-16,0,31)
	local buy=Ui.button(plate,13,111,0,41,"",{size=17,skin="orange",enabled=false,
		source=source["Кнопка: 500"]["Поверхность"],striped=false})
	buy.Size=UDim2.new(1,-26,0,41)
	UITheme.ButtonIcon(buy,"coin")
	UITheme.RegisterElement("rebirthShop.buy."..upgrade.id,buy)
	buy.Activated:Connect(function()
		if buy.Interactable then remotes.RebirthShopRequest:FireServer(upgrade.id) end
	end)
	cards[upgrade.id]={plate=plate,label=label,buy=buy,cost=upgrade.cost}
end

local data
local function refresh()
	title.Text=I18n.t("rebirth.shop")
	local coins=if data then data.rebirthCoins else 0
	balance.Text=tostring(coins)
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
