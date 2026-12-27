## Changes the body of the loop.
import std/hotcodereloading

type
  Cart = object
    price: int32
  Shop = ref object
    ## The object of the first version, with a neighbor right behind it.
    cart: Cart
    neighbor: int32
  Item = ref object of RootObj
    weight: int32
  Stock = object
    n: int32

var
  shop = Shop(cart: Cart(price: 5), neighbor: 1234)
  stock = Stock(n: 7)   # a global that holds its object, not a reference to it
  count = 0
  held: RootRef = Item(weight: 3)   # seen by its global only as a RootRef

proc step*(): string =
  inc count
  result = $count & " third held=" & $Item(held).weight & " price=" & $shop.cart.price & " stock=" & $stock.n

proc word(): string = "third"

proc forever*() =
  ## A loop that is running while the code is reloaded. It reads one more command, which lets the
  ## test reload from inside it.
  var line: string
  var rounds = 0
  while readLine(stdin, line):
    if line == "reload":
      performCodeReload()
    inc rounds
    echo "body=third called=", word(), " round=", rounds
    flushFile(stdout)
    if line == "end": break
