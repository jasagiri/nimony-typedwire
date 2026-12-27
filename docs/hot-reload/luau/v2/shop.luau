-- A module as a ModuleScript is written: it returns a table of functions.
local M = {}
local calls = 0 -- set at the top level of the module

function M.calls(): number
	return calls
end

function M.newCart()
	return { price = 5, discount = 1 }
end

function M.step(state): string
	calls += 1
	state.count += 1
	return "new"
end

-- Never returns until told to; calls wait each round.
function M.loop(state, seen, wait)
	while not state.stop do
		table.insert(seen, "new")
		wait()
	end
end

-- A loop written for a change: it returns a call of the loop of the module that the program holds.
function M.loop_again(state, seen, wait, holder)
	if state.stop then
		return
	end
	table.insert(seen, "new")
	wait()
	return holder.shop.loop_again(state, seen, wait, holder)
end

return M
