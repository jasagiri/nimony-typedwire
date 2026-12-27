# One process for all questions. Revise applies each saved version of shop.jl to the running session.
using Revise, Pkg

say(key, answer, saw) = println(join((key, answer, saw), '\t'))

# Saves another version over shop.jl and calls revise() until a call runs it.
function save(version, word, state)
    write("shop.jl", read(joinpath(version, "shop.jl")))
    limit = time() + 120
    while true
        sleep(0.1)
        revise(throw = true)
        got = Base.invokelatest(shop_step, state)
        got == word && return
        time() > limit && error("the new code did not arrive: $version answers $got")
    end
end

write("shop.jl", read("v1/shop.jl"))
includet(joinpath(pwd(), "shop.jl"))
println("julia: ", VERSION)
println("Revise: ", pkgversion(Revise))

state = Dict(:count => 0, :stop => false)
seen = (body = String[], plain = String[], latest = String[])
cart = Cart()
shop_step(state) == "old" || error("v1 does not answer old")

# The loop runs here and the new version is saved from inside it.
round_ = Ref(0)
noted = Dict{Symbol,Int}()
shop_loop(state, seen, function ()
    round_[] += 1
    if round_[] == 1
        noted[:before] = state[:count]
        noted[:calls] = Base.invokelatest(() -> calls)
        save("v2", "new", state)
        noted[:calls_after] = Base.invokelatest(() -> calls)
        noted[:from_new] = length(seen.body)
    end
    round_[] > 20 && (state[:stop] = true)
end)
length(seen.body) > 20 || error("the loop did not run")

own = noted[:calls_after] > noted[:calls] ? "went on" : "started again"
kept = state[:count] > noted[:before] && Base.invokelatest(cart_price, cart) == 5
say("keeps-state", kept ? "yes" : "no",
    "the counter went on from $(noted[:before]) to $(state[:count]), price $(cart.price); a count set at the top level of the file $own ($(noted[:calls]) before, $(noted[:calls_after]) after)")

after(v) = join(sort(unique(v[noted[:from_new]+1:end])), ",")
say("loop-moves-on", "new" in seen.body[noted[:from_new]+1:end] ? "yes" : "no",
    "the body of the loop goes on with [$(after(seen.body))], a plain call from it with [$(after(seen.plain))], a call through invokelatest with [$(after(seen.latest))]")

before = state[:count]
save("v1", "old", state)
say("way-back", state[:count] > before ? "partly" : "no",
    "saving the old file again runs the old code with the count of now ($(state[:count])); there is no command for it")

# What a method on the type says about the object made at the start.
on_old() = try
    "cart_price gives $(Base.invokelatest(cart_price, cart))"
catch e
    e isa MethodError || rethrow()
    "cart_price no longer takes it (MethodError)"
end

save("fields", "fields", state)
Base.invokelatest(() -> Cart().discount) == 1 || error("a new object has no discount")
has = hasproperty(cart, :discount)
say("new-fields", has ? "yes" : "no",
    "a new object has discount 1, the old one is $(typeof(cart)) " * (has ? "with the field" : "without the field") * "; " * on_old())

save("misfit", "misfit", state)
old_type = typeof(cart.price)
new_type = Base.invokelatest(() -> typeof(Cart().price))
say("refuses-misfit", old_type == new_type ? "yes" : "no",
    "accepted: price is $old_type in the old object and $new_type in a new one; " * on_old() *
    "; a function that names no type still reads $(Base.invokelatest(any_price, cart)) from the old object")
