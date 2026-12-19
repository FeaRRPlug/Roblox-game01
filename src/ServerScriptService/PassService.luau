local Marketplace = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Catalog = require(game:GetService("ReplicatedStorage").Shared.PassCatalog)
local Profile = require(script.Parent.RebirthProfile)

local PassService = {}
local TesterUserIds = {
	-- [123456789] = true, -- Roblox UserId for a closed-beta tester
}
local boostUntil = 0
local boostBusy = false
local job = game.JobId

function PassService.boosted()
	return os.time()<boostUntil
end

function PassService.restoreBoost(profile)
	local entry=profile.saved.lastBoost
	if entry and entry.job==job and entry.endsAt>boostUntil then
		boostUntil=entry.endsAt
		workspace:SetAttribute("PressBoostUntil",boostUntil)
	end
end

function PassService.start(remote, api)
	local passes, products = {}, {}
	for _, item in Catalog.Passes do if item.id>0 then passes[item.id]=item end end
	for _, item in Catalog.Products do if item.id>0 then products[item.id]=item end end
	local granted = Enum.ProductPurchaseDecision.PurchaseGranted
	local deferred = Enum.ProductPurchaseDecision.NotProcessedYet

	local function rememberPass(player,state,key)
		state.passes[key]=true
		player:SetAttribute(key,true)
		api.notify(player)
		while player.Parent==Players and state.profile.ready and not state.profile.saved.passes[key] do
			if Profile.commerce(state.profile,{pass=key}) then break end
			task.wait(2)
		end
	end

	function PassService.load(player,state)
		local keys = {}
		for _,item in Catalog.Passes do
			local owned=state.profile.saved.passes[item.key]
			if owned or TesterUserIds[player.UserId] then
				state.passes[item.key]=true
				player:SetAttribute(item.key,true)
			elseif Profile.persistent and item.id>0 then
				table.insert(keys,item)
			end
		end
		for _,item in keys do
			task.spawn(function()
				while player.Parent==Players and not state.passes[item.key] do
					local ok,owned=pcall(Marketplace.UserOwnsGamePassAsync,Marketplace,player.UserId,item.id)
					if ok then
						if owned then rememberPass(player,state,item.key) end
						break
					end
					task.wait(5)
				end
			end)
		end
	end

	Marketplace.PromptGamePassPurchaseFinished:Connect(function(player,id,bought)
		local item,state=passes[id],api.state(player)
		if bought and item and state then rememberPass(player,state,item.key) end
	end)

	local function commit(profile,purchase)
		local deadline=os.clock()+25
		repeat
			if Profile.commerce(profile,purchase) then return true end
			if profile.closing or not profile.ready then return false end
			task.wait(.5)
		until os.clock()>=deadline
		return false
	end

	local function processReceipt(receipt)
		local item=products[receipt.ProductId]
		local player=Players:GetPlayerByUserId(receipt.PlayerId)
		if not item or not player then return deferred end
		local deadline=os.clock()+25
		local state=api.state(player)
		while not state and player.Parent==Players and os.clock()<deadline do
			task.wait(.25)
			state=api.state(player)
		end
		if not state then return deferred end
		local profile,purchaseId=state.profile,receipt.PurchaseId
		if profile.saved.receipts[purchaseId] then
			api.sync(player,state)
			return granted
		end
		local purchase={receipt=purchaseId,coins=item.coins}
		local isBoost=item.key=="ServerBoost"
		if isBoost then
			while boostBusy and not profile.closing do task.wait(.2) end
			if profile.closing then return deferred end
			boostBusy=true
			purchase.boost={job=job,endsAt=math.max(os.time(),boostUntil)+1800}
		elseif item.key=="FinishModule" then
			purchase.project=profile.saved.moduleIntent
			if not purchase.project then return deferred end
		end

		local saved=profile.saved.receipts[purchaseId] or commit(profile,purchase)
		if isBoost then
			PassService.restoreBoost(profile)
			boostBusy=false
		end
		if saved then api.sync(player,state) end
		return if saved then granted else deferred
	end
	if Profile.persistent then Marketplace.ProcessReceipt=processReceipt end

	local function clearIntent(player,state)
		commit(state.profile,{intent=false})
		player:SetAttribute("ModulePurchasePending",state.profile.saved.moduleIntent~=nil)
	end

	Marketplace.PromptProductPurchaseFinished:Connect(function(userId,id,bought)
		local item=products[id]
		local player=Players:GetPlayerByUserId(userId)
		local state=player and api.state(player)
		if not state or not item or item.key~="FinishModule" or not state.modulePrompt then return end
		state.modulePrompt=nil
		if bought then
			player:SetAttribute("ModulePurchasePending",state.profile.saved.moduleIntent~=nil)
		else
			clearIntent(player,state)
		end
	end)

	remote.OnServerEvent:Connect(function(player, action)
		local state=api.state(player)
		local now=os.clock()
		if not state or now-(state.lastPassRequest or -math.huge)<.5 then return end
		state.lastPassRequest=now
		player:SetAttribute("StoreNotice",nil)
		if action=="deposit" then
			if state.passes.AutoDeposit and now-(state.lastAutoDeposit or -math.huge)>=10 and api.deposit(player,state) then
				state.lastAutoDeposit=now
				player:SetAttribute("AutoDepositUntil",workspace:GetServerTimeNow()+10)
			end
			return
		end
		local id=if typeof(action)=="number" and action>0 and action<math.huge and action%1==0 then action else nil
		local item=id and products[id]
		if not Profile.persistent or not item or state.profile.closing then return end
		if item.key~="FinishModule" then
			Marketplace:PromptProductPurchase(player,id)
			return
		end
		if state.modulePrompt or state.profile.saved.moduleIntent then return end
		local target=api.module(player,state)
		if not target then
			player:SetAttribute("StoreNotice","premium.moduleLocked")
			task.delay(4,function()
				if state.lastPassRequest==now then player:SetAttribute("StoreNotice",nil) end
			end)
			return
		end
		state.modulePrompt=true
		player:SetAttribute("ModulePurchasePending",true)
		if not commit(state.profile,{intent=target}) or player.Parent~=Players then
			state.modulePrompt=nil
			clearIntent(player,state)
			return
		end
		local ok=pcall(Marketplace.PromptProductPurchase,Marketplace,player,id)
		if not ok then
			state.modulePrompt=nil
			clearIntent(player,state)
		end
	end)
end

return PassService
