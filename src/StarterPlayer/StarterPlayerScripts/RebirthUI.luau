local ReplicatedStorage=game:GetService("ReplicatedStorage")
local upgrades=require(ReplicatedStorage.Shared:WaitForChild("RebirthData")).Upgrades
local skins=require(ReplicatedStorage.Shared:WaitForChild("MagnetSkins"))
local MagnetModel=require(script.Parent:WaitForChild("MagnetModel"))
local remotes=ReplicatedStorage:WaitForChild("Remotes")
local Ui=require(script.Parent:WaitForChild("Ui"))
local UITheme=require(script.Parent:WaitForChild("UITheme"))
local I18n=require(script.Parent:WaitForChild("I18n"))
local UiSession=require(script.Parent:WaitForChild("UiSession"))

local gui=Ui.screen("RebirthStore",42)
local box=Ui.modal(gui,"rebirthShop",720,480,true)
local title=Ui.modalTitle(box,"workshop",156)
local shop=UITheme.Template("22. Мастерская")
local wallet=Ui.plate(box,0,10,105,25,shop["Баланс 2 450"])
wallet.Position=UDim2.new(1,-153,0,10)
UITheme.CreateIcon(wallet,"coin",18,UDim2.fromOffset(14,12),Ui.amber)
local balance=Ui.label(wallet,24,0,77,25,"",{size=15,heading=true,center=true,color=Ui.amber})
local upgradeTab=Ui.button(box,18,53,0,38,"",{id="rebirthShop.upgrades"})
local skinTab=Ui.button(box,0,53,0,38,"",{id="rebirthShop.skins"})
UITheme.ButtonIcon(skinTab,"skins")
upgradeTab.Size=UDim2.new(.5,-22,0,38)
skinTab.Size=upgradeTab.Size
skinTab.Position=UDim2.new(.5,4,0,53)
local listing=Instance.new("ScrollingFrame")
listing.Name="WorkshopUpgrades"
listing.Position=UDim2.fromOffset(18,102)
listing.Size=UDim2.new(1,-36,1,-118)
listing.CanvasSize=UDim2.new()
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

local data,showSkins
local choices={}
local function makeChoices()
	for index,id in skins.order do
		local plate=Ui.plate(listing,0,0,0,0)
		plate.LayoutOrder=index
		local preview=Instance.new("ViewportFrame")
		preview.BackgroundTransparency=1
		preview.Position=UDim2.fromOffset(5,2)
		preview.Size=UDim2.new(1,-10,0,78)
		preview.Ambient=Color3.fromRGB(182,185,203)
		preview.LightDirection=Vector3.new(-.6,-.6,-1)
		preview.Parent=plate
		local camera=Instance.new("Camera")
		camera.FieldOfView=35
		camera.CFrame=CFrame.lookAt(Vector3.new(1.07,.57,3.04),Vector3.new(0,.05,0))
		camera.Parent=preview
		preview.CurrentCamera=camera
		MagnetModel.create(id).Parent=preview
		local label=Ui.label(plate,5,80,0,25,"",{center=true,heading=true,size=16})
		label.Size=UDim2.new(1,-10,0,25)
		label.TextScaled=true
		local equip=Ui.button(plate,9,112,0,43,"",{id="rebirthShop.skin."..id,size=16})
		equip.Size=UDim2.new(1,-18,0,43)
		equip.Activated:Connect(function()
			if equip.Interactable then remotes.YardRequest:FireServer("magnetSkin",id) end
		end)
		choices[id]={plate=plate,label=label,equip=equip}
	end
end
local function refresh()
	title.Text=I18n.t("rebirth.shop")
	upgradeTab.Text=I18n.t("magnet.upgrades")
	skinTab.Text=I18n.t("magnet.skins")
	Ui.tabSelected(upgradeTab,not showSkins)
	Ui.tabSelected(skinTab,showSkins==true)
	wallet.Visible=not showSkins
	for id,choice in choices do
		choice.plate.Visible=showSkins==true
		local selected=data and data.magnetSkin==id
		choice.label.Text=I18n.t("magnet."..id)
		choice.label.TextColor3=if selected then UITheme.Colors.Mint else Ui.ink
		choice.equip.Text=I18n.t(if selected then "magnet.equipped" else "magnet.equip")
		choice.equip.Interactable=data~=nil and data.rebirthReady==true and not selected
		choice.equip.Selectable=choice.equip.Interactable
	end
	local coins=if data then data.rebirthCoins else 0
	balance.Text=tostring(coins)
	for id,card in cards do
		card.plate.Visible=not showSkins
		local owned=data and data.rebirthOwned[id]
		local canBuy=data and data.rebirthReady and not owned and coins>=card.cost
		card.label.Text=I18n.t("rebirth.upgrade."..id)
		card.label.TextColor3=if owned then UITheme.Colors.Mint else Ui.ink
		card.buy.Text=if owned then I18n.t("upgrade.owned") else I18n.t("rebirth.price",card.cost)
		card.buy.Interactable=canBuy==true
		card.buy.Selectable=canBuy==true
	end
end

local function switchTab(skinsVisible)
	if skinsVisible and not next(choices) then makeChoices() end
	showSkins=skinsVisible
	listing.CanvasPosition=Vector2.zero
	refresh()
end
upgradeTab.Activated:Connect(function() switchTab(false) end)
skinTab.Activated:Connect(function() switchTab(true) end)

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

local function open(skinsVisible)
	if not UiSession.started then return end
	switchTab(skinsVisible)
	UiSession.show("rebirthShop")
	remotes.StateRequest:FireServer()
end

return {
	open=function() open(false) end,
	openSkins=function() open(true) end,
	toggle=function()
		if UiSession.started then
			UiSession.toggle("rebirthShop")
			remotes.StateRequest:FireServer()
		end
	end,
}
