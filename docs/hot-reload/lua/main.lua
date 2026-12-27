-- One process for all questions. lume.hotswap loads shop.lua again into the same table.
package.path = "./?.lua;" .. os.getenv("PREFIX") .. "/lua/lib/?.lua;" .. package.path
local lume = require("lume")

local function copy(from)
  local f = assert(io.open(from, "rb"))
  local text = f:read("a")
  f:close()
  f = assert(io.open("shop.lua", "wb"))
  f:write(text)
  f:close()
end

local function say(key, answer, saw)
  print(key .. "\t" .. answer .. "\t" .. saw)
end

copy("v1/shop.lua")
local shop = require("shop")

-- Saves another version over shop.lua, swaps it in and checks that a call runs it.
local function save(version, state)
  copy(version .. "/shop.lua")
  assert(lume.hotswap("shop"))
  local word = ({ v1 = "old", v2 = "new" })[version] or version
  local got = shop.step(state)
  if got ~= word then
    io.stderr:write("the new code did not arrive: " .. version .. " answers " .. got .. "\n")
    os.exit(1)
  end
end

print("lua: " .. _VERSION:sub(5))
print("lume: " .. lume._version)
local state = { count = 0, stop = false }
local cart = shop.new_cart()
local kept_step = shop.step -- a function held in a local
assert(shop.step(state) == "old")

-- The loop runs here and the new version is saved from inside it.
local seen, round, from_new, before, calls, own = {}, 0, nil, nil, nil, nil
local made, made_after
shop.loop(state, seen, function()
  round = round + 1
  if round == 1 then
    before, calls = state.count, shop.calls()
    made = shop.made()
    save("v2", state)
    own = shop.calls() > calls and "went on" or ("started again (" .. calls .. " before, " .. shop.calls() .. " after)")
    made_after = shop.made()
    from_new = #seen
  end
  state.stop = round > 20
end)
assert(#seen > 20, "the loop did not run")

local kept = state.count > before and cart.price == 5
say("keeps-state", not kept and "no" or made_after > made and "yes" or "partly",
  ("the counter elsewhere went on from %d to %d, price %d; the counter of the file, a global set with x = x or 0, went from %d to %d; a local %s; a function held in a local still answers %s")
  :format(before, state.count, cart.price, made, made_after, own, kept_step({ count = 0 })))

assert(shop.new_cart().discount == 1, "a new object has no discount")
say("new-fields", cart.discount == 1 and "yes" or "no",
  "a new object has discount 1, the old one reads " .. tostring(cart.discount))

local after = {}
for i = from_new + 1, #seen do after[seen[i]] = true end
local words = {}
for w in pairs(after) do words[#words + 1] = w end
table.sort(words)
-- The same change under a loop that ends each round with a tail call.
save("v1", state)
local again, from, rounds = {}, nil, 0
state.stop = false
shop.loop_again(state, again, function()
  rounds = rounds + 1
  if rounds == 1 then
    save("v2", state)
    from = #again
  end
  state.stop = rounds >= 1000000
end)
assert(#again == 1000000, "the loop with tail calls did not run")
local moved = false
for i = from + 1, #again do moved = moved or again[i] == "new" end
say("loop-moves-on", after.new and "yes" or moved and "partly" or "no",
  "the loop goes on with [" .. table.concat(words, ",") .. "]; one written with a tail call to require(\"shop\").loop_again " ..
  (moved and "moves on, and ran 1000000 rounds" or "stays"))

save("misfit", state)
local a, b = type(cart.price), type(shop.new_cart().price)
say("refuses-misfit", a == b and "yes" or "no",
  "accepted: price is a " .. a .. " in the old object and a " .. b .. " in a new one")

save("v2", state)
before = state.count
save("v1", state)
say("way-back", state.count > before and "partly" or "no",
  "loading the old file again runs the old code with the count of now (" .. state.count .. "); there is no command for it")
