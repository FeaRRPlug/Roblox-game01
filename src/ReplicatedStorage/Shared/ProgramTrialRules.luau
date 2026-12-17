local Rules = {}
Rules.Engine = {low=.45, high=.82, hold=2.8, leak=.15, pump=.22}
Rules.BridgeSlots = 9
Rules.RevealTime = 3.4

function Rules.new(index,random)
	local state={index=index,won=false}
	if index==1 then
		state.pressure=.31
		state.held=0
	elseif index==2 then
		local slots={2,3,7,8}
		state.position=5
		state.target=slots[random:NextInteger(1,#slots)]
	else
		state.code={}
		for i=1,4 do
			local digit=random:NextInteger(1, if i==1 then 4 else 3)
			if i>1 and digit>=state.code[i-1] then digit+=1 end
			state.code[i]=digit
		end
		state.entered=0
	end
	return state
end

function Rules.reveal(state,now)
	state.showUntil=now+Rules.RevealTime
end

function Rules.advance(state,dt)
	if state.index~=1 or state.won then return end
	local engine=Rules.Engine
	local previous=state.pressure
	state.pressure=math.max(0,previous-engine.leak*dt)
	if state.pressure>=engine.low and previous<=engine.high then
		state.held+=dt
		state.won=state.held>=engine.hold
	elseif state.pressure<engine.low or state.pressure>engine.high then
		state.held=0
	end
end

function Rules.input(state,action,value,now)
	if state.won then return false end
	if state.index==1 then
		if action~="pump" then return false end
		state.pressure=math.min(1,state.pressure+Rules.Engine.pump)
		if state.pressure>Rules.Engine.high then state.held=0 end
	elseif state.index==2 then
		if action=="left" or action=="right" then
			state.position=math.clamp(state.position+(if action=="left" then -1 else 1),1,Rules.BridgeSlots)
			state.notice=nil
		elseif action=="lock" then
			state.won=state.position==state.target
			state.notice=if state.won then nil else "trial.misaligned"
		else
			return false
		end
	else
		if not state.showUntil or now<state.showUntil then return false end
		if action=="reveal" and state.entered==0 then
			state.notice=nil
			Rules.reveal(state,now)
		elseif action=="panel" and type(value)=="number" and value%1==0 and value>=1 and value<=4 then
			if value==state.code[state.entered+1] then
				state.entered+=1
				state.notice=nil
				state.won=state.entered==#state.code
			else
				state.entered=0
				state.notice="trial.tryAgain"
				Rules.reveal(state,now)
			end
		else
			return false
		end
	end
	return true
end

function Rules.snapshot(state,now)
	local data={index=state.index,notice=state.notice}
	if state.index==1 then
		data.pressure=state.pressure
		data.held=state.held
	elseif state.index==2 then
		data.position=state.position
		data.target=state.target
	else
		data.entered=state.entered
		if state.showUntil and now<state.showUntil then data.code=table.clone(state.code) end
	end
	return data
end

return Rules
