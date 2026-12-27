// A gen_server written in Gleam: gleam_otp's actor does not handle change_code.
pub type Tag {
  Old
}

pub type NoDiscount {
  None
}

pub type Cart {
  Cart(price: Int)
}

pub type State {
  State(count: Int, cart: Cart)
}

pub type Message {
  Step
  GetCart
}

pub type Noreply {
  Noreply(State)
}

pub type Id {
  DemoCounter
}

pub type Name {
  Local(Id)
}

pub type Module {
  Counter
}

pub type Pid

pub type From

@external(erlang, "gen_server", "start_link")
fn gen_server_start_link(
  name: Name,
  module: Module,
  args: List(Nil),
  options: List(Nil),
) -> Result(Pid, Nil)

pub type Table {
  Elsewhere
}

pub type Key {
  N
}

@external(erlang, "ets", "update_counter")
fn update_counter(table: Table, key: Key, by: Int) -> Int

@external(erlang, "gen_server", "reply")
fn reply(from: From, answer: a) -> Nil

pub fn start_link() -> Result(Pid, Nil) {
  gen_server_start_link(Local(DemoCounter), Counter, [], [])
}

pub fn init(_args: List(Nil)) -> Result(State, Nil) {
  Ok(State(0, new_cart()))
}

pub fn new_cart() -> Cart {
  Cart(5)
}

pub fn price(cart: Cart) {
  cart.price
}

pub fn handle_call(message: Message, from: From, state: State) -> Noreply {
  case message {
    Step -> {
      let count = state.count + 1
      update_counter(Elsewhere, N, 1)
      reply(from, #(Old, count, state.cart.price, None))
      Noreply(State(count, state.cart))
    }
    GetCart -> {
      reply(from, state.cart)
      Noreply(state)
    }
  }
}

pub fn handle_cast(_message: a, state: State) -> Noreply {
  Noreply(state)
}

pub fn code_change(_old_vsn: a, state: State, _extra: b) -> Result(State, Nil) {
  Ok(state)
}
