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
  State = StateV1

var slot = Slot()

proc step() {.noinline.} =
  try:
    let s = current(slot, State)
    inc s.v.ticks
    if s.v.items.len < 3: s.v.items.add Item(name: "item" & $s.v.items.len)
    echo "v1 ", s.v.items.len, " ", s.v.ticks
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
