# A version of the program that tests/live.sh changes while it runs.
import std/[syncio, os, livereload]
import "../../../src/typedwire/slots"

{.feature: "untyped".}
{.feature: "assumeSync".}

type
  Item = object
    name: string
  StateV1 = object
    ticks: int
    items: seq[Item]
  Thing = object
    title: string
    weight: float
  StateV2 = object
    ticks: int
    things: seq[Thing]
  State = StateV2

proc upgrade(old: StateV1): StateV2 =
  result = StateV2(ticks: old.ticks)
  for it in old.items: result.things.add Thing(title: "<" & it.name & ">", weight: 1.5)

var slot = Slot()

proc step() {.noinline.} =
  try:
    let s = current(slot, upgrade)
    inc s.v.ticks
    echo "v2b ", s.v.things[2].title, " ", slot.migrations, " ", s.v.ticks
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
