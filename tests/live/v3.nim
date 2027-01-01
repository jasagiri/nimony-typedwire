# A version of the program that tests/live.sh changes while it runs.
import std/[syncio, os, livereload]
import "../../../src/typedwire/slots"

{.feature: "untyped".}
{.feature: "assumeSync".}

type
  Thing = object
    title: string
    weight: float
  StateV3 = object
    ticks: int
    things: seq[Thing]
    speed: int
  State = StateV3

var slot = Slot()

proc step() {.noinline.} =
  try:
    let s = current(slot, State)
    inc s.v.ticks
    echo "v3 ", s.v.things[2].title, " ", slot.migrations, " ", s.v.ticks
  except ErrorCode as e:
    echo "state unreadable: ", $e
  flushFile stdout

proc main() {.noinline.} =
  put slot, State()
  while true:
    step()
    maybeHotCodeReload()   # a new version takes over here, and nowhere else
    sleep 5
main()
