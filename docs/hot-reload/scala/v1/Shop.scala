import scala.util.control.TailCalls.*

class State:
  @volatile var count: Int = 0
  @volatile var stop: Boolean = false

class Cart:
  var price: Int = 5

object Shop:
  var calls: Int = 0

  def step(state: State): String =
    state.count += 1
    calls += 1
    "old"

  // the loop as a tail call of itself, stack-safe with the TailCalls of the standard library
  def tail(state: State, seen: java.util.List[String]): TailRec[Unit] =
    if state.stop then done(())
    else
      seen.add("old")
      Thread.sleep(10)
      tailcall(tail(state, seen))

  def loop(state: State, seen: java.util.List[String]): Unit =
    while !state.stop do
      seen.add("old")
      Thread.sleep(10)
