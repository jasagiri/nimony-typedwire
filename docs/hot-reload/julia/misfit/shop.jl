# The functions and the type of the program. Revise applies the changes of this file.
struct Cart
    price::Vector{String}
end
Cart() = Cart(["5", "EUR"])
cart_price(c::Cart) = c.price
any_price(c) = c.price # takes whatever it is given

calls = 0 # set at the top level of the file

function shop_step(state)
    global calls += 1
    state[:count] += 1
    return "misfit"
end

shop_word() = "misfit"

# Never returns until told to; calls wait each round. It records its own body, a plain call and a
# call through invokelatest.
function shop_loop(state, seen, wait)
    while !state[:stop]
        push!(seen.body, "misfit")
        push!(seen.plain, shop_word())
        push!(seen.latest, Base.invokelatest(shop_word))
        wait()
    end
end
