-- One process for all questions. The standalone runtime cannot watch or read files, so a new version
-- is a second module file which the running program requires; it stands for the clone that Rewire makes.
local function say(key, answer, saw)
	print(key .. "\t" .. answer .. "\t" .. saw)
end

local shop = require("./v1/shop")

-- Requires another version, puts it in the place of the old one and checks that a call runs it.
local function swap(module, word, state)
	shop = module
	local got = shop.step(state)
	assert(got == word, "the new code did not arrive: " .. word .. " expected, " .. got .. " answered")
end

local state = { count = 0, stop = false }
local cart = shop.newCart()
assert(shop.step(state) == "old")

-- The loop runs here and the new version is put in place from inside it.
local seen, round, fromNew, before, calls = {}, 0, 0, 0, 0
shop.loop(state, seen, function()
	round += 1
	if round == 1 then
		before, calls = state.count, shop.calls()
		swap(require("./v2/shop"), "new", state)
		fromNew = #seen
	end
	state.stop = round > 20
end)
assert(#seen > 20, "the loop did not run")

local kept = state.count > before and cart.price == 5
-- A module of this runtime cannot keep a value in the table that all modules share.
local writable, sharedError = pcall(function()
	_G.made = 1
end)
local keepError = if writable then "_G can be written, not used here" else "writing _G fails (" .. string.match(tostring(sharedError), "attempt.*") .. ")"
say("keeps-state", if not kept then "no" elseif shop.calls() > calls then "yes" else "partly",
	"the program puts the new module in place itself: the counter elsewhere went on from " .. before .. " to " .. state.count
		.. ", price " .. cart.price .. "; the counter of the module was " .. calls .. " before and " .. shop.calls()
		.. " after, and no way to keep it: " .. keepError)

assert(shop.newCart().discount == 1, "a new object has no discount")
say("new-fields", if cart.discount == 1 then "yes" else "no",
	"a new object has discount 1, the old one reads " .. tostring(cart.discount))

local after = {}
for i = fromNew + 1, #seen do
	after[seen[i]] = true
end
local words = {}
for w in after do
	table.insert(words, w)
end
table.sort(words)
-- The same change under a loop that returns a call of itself in each round.
swap(require("./v1/shop"), "old", state)
local holder = { shop = shop }
local again, from, rounds = {}, 0, 0
state.stop = false
local ran, why = pcall(function()
	holder.shop.loop_again(state, again, function()
		rounds += 1
		if rounds == 1 then
			swap(require("./v2/shop"), "new", state)
			holder.shop = shop
			from = #again
		end
		state.stop = rounds >= 1000000
	end, holder)
end)
assert(from > 0, "the second loop did not reach the change")
local moved = table.find(again, "new", from + 1) ~= nil
say("loop-moves-on", if after.new then "yes" elseif moved and ran then "partly" else "no",
	"the loop goes on with [" .. table.concat(words, ",") .. "]; one that returns a call of the current loop "
		.. (if moved then "reaches the new body" else "stays") .. (if ran then " and ran " .. rounds .. " rounds" else " and ended after " .. rounds .. " rounds: " .. (string.match(tostring(why), "stack overflow") or tostring(why))))
swap(require("./v2/shop"), "new", state)

swap(require("./misfit/shop"), "misfit", state)
local a, b = type(cart.price), type(shop.newCart().price)
say("refuses-misfit", if a == b then "yes" else "no",
	"accepted: price is a " .. a .. " in the old object and a " .. b .. " in a new one")

before = state.count
swap(require("./v1/shop"), "old", state)
say("way-back", if state.count > before then "partly" else "no",
	"require returns the first version again from its cache, and the program puts it back itself; the count of the program is "
		.. state.count .. ", the count of that module is the one it was left with plus this call, " .. shop.calls())
