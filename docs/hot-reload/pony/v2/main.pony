// v2 adds a field.
use "time"

class Cart
  var price: I32 = 5
  var discount: I32 = 0

actor Main
  new create(env: Env) =>
    let timers = Timers
    timers(Timer(Shop(env.out), 0, 200_000_000))

class Shop is TimerNotify
  let _out: OutStream
  let _cart: Cart = Cart  // the object of the first version
  var _count: U32 = 0

  new iso create(out: OutStream) =>
    _out = out

  fun ref apply(timer: Timer, count: U64): Bool =>
    _count = _count + 1
    _out.print(_count.string() + " new price=" + _cart.price.string() + " discount=" + _cart.discount.string())
    true
