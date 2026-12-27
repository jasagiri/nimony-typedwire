// The price of the object is now a string, and a function shows it.
type Cart = { price: string }
let show (cart: Cart) = printfn "%d" cart.price.Length
show Shop.cart
