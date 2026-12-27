-- A module in the form that lume.hotswap takes: a table of functions.
local M = {}
local calls = 0 -- set at the top level of the reloaded file

shop_made = shop_made or 0 -- a global that is kept when the file is loaded again

function M.made()
  return shop_made
end

function M.calls()
  return calls
end

function M.new_cart()
  return { price = { "5", "EUR" } }
end

function M.step(state)
  calls = calls + 1
  shop_made = shop_made + 1
  state.count = state.count + 1
  return "misfit"
end

-- Never returns until told to; calls wait each round.
function M.loop(state, seen, wait)
  while not state.stop do
    seen[#seen + 1] = "misfit"
    wait()
  end
end

-- A loop written for a change: a tail call that asks require for the module anew, which takes no stack.
-- M.loop_again would not do: after a swap, M is the table of one load and is not swapped again.
function M.loop_again(state, seen, wait)
  if state.stop then return end
  seen[#seen + 1] = "misfit"
  wait()
  return require("shop").loop_again(state, seen, wait)
end

return M
