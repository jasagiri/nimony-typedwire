pub type Which {
  Local
  Qualified
}

pub type Tag {
  New
}

pub type Pid

@external(erlang, "erlang", "send")
fn send(to: Pid, message: #(Which, Tag)) -> #(Which, Tag)

@external(erlang, "timer", "sleep")
fn sleep(milliseconds: Int) -> Nil

pub fn loop_local(to: Pid) -> Nil {
  send(to, #(Local, New))
  sleep(10)
  loop_local(to)
}

// Gleam writes a call inside a module without the module name, also when an
// external names this module. erlang:apply keeps the fully qualified call.
pub type Module {
  Loops
}

pub type Function {
  LoopQualified
}

@external(erlang, "erlang", "apply")
fn apply(module: Module, function: Function, arguments: List(Pid)) -> Nil

pub fn loop_qualified(to: Pid) -> Nil {
  send(to, #(Qualified, New))
  sleep(10)
  apply(Loops, LoopQualified, [to])
}
