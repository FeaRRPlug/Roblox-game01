local CargoHolds = {}

-- Save the lots in unloading order. Never share mutable lots with an in-flight save.
function CargoHolds.snapshot(state)
	local saved = {}
	local function copy(id, lots)
		if #lots == 0 then return end
		local items = table.create(#lots)
		for i, lot in lots do items[i] = {amount=lot.amount, rarity=lot.rarity} end
		saved[id] = items
	end
	for id, hold in state.holds or {} do
		if id ~= state.biome then copy(id, hold.cargo) end
	end
	copy(state.biome, state.cargo)
	return saved
end

function CargoHolds.restore(state, saved, worlds, weights, limit)
	if type(saved) ~= "table" then return end
	state.holds = {}
	for _, id in worlds do
		local items = saved[id]
		if type(items) ~= "table" then continue end
		local hold = {load=0, cargo={}}
		for _, lot in ipairs(items) do
			if type(lot) ~= "table" or not weights[lot.rarity] then continue end
			local n = lot.amount
			if type(n) ~= "number" or n % 1 ~= 0 or n <= 0 or hold.load + n > limit then continue end
			hold.load += n
			table.insert(hold.cargo, {amount=n, rarity=lot.rarity, mars=id=="mars", overload=0})
		end
		if id == state.biome then
			state.load, state.cargo = hold.load, hold.cargo
		else
			state.holds[id] = hold
		end
	end
end

return CargoHolds
