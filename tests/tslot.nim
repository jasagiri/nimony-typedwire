# The state of a program across versions of its type. The versions are types of one
# program here; tests/live.sh replaces the code of a running one.
import std/[syncio, assertions]
import "../src/typedwire/slots"
import "../src/typedwire/shape"

{.feature: "untyped".}

type
  V1 = object
    ticks: int
    log: seq[string]
  V2 = object              # a field more: fits
    ticks: int
    log: seq[string]
    speed: int
  V3 = object              # needs upgrade
    ticks: string
    speed: int
  Other = object
    x: float

proc upgrade(old: V2): V3 = V3(ticks: "t" & $old.ticks, speed: old.speed + old.log.len)

type V4 = object            # reads V3, or V2 through `late`
  ticks: string
  speed: int
  more: int
proc late(old: V2): V4 = quit "migrated a value that fits"

proc errorOf(s: var Slot; what: int): ErrorCode =
  result = Success
  try:
    case what
    of 0: discard current(s, Other)
    of 1: discard current(s, V3)
    of 3: discard save(s)
    else: restore s, "junk", upgrade
  except ErrorCode as e: result = e

proc main() {.raises.} =
  var s = Slot()
  assert s.isEmpty
  assert errorOf(s, 0) == BadOperation
  assert errorOf(s, 3) == BadOperation
  put s, V1(ticks: 1, log: @["a"])
  let a = current(s, V1)
  a.v.ticks = 5
  assert current(s, V1).v.ticks == 5          # the same box, not a copy
  assert s.migrations == 0

  let b = current(s, V2)
  assert b.v.ticks == 5 and b.v.log == @["a"] and b.v.speed == 0
  b.v.speed = 7
  assert current(s, V2).v.speed == 7
  assert s.migrations == 1

  assert errorOf(s, 0) == BadOperation        # does not fit: nothing happened
  assert errorOf(s, 1) == BadOperation
  assert current(s, V2).v.speed == 7

  let saved = save(s)
  let c = current(s, upgrade)
  assert c.v.ticks == "t5" and c.v.speed == 8
  assert current(s, upgrade).v.ticks == "t5"  # done once
  assert s.migrations == 2

  var t = Slot()                              # a successor process
  restore t, saved, upgrade
  assert current(t, V3).v.speed == 8
  for n in 0 ..< saved.len:
    var bad = Slot()
    var ok = false
    try: restore bad, saved.substr(0, n - 1), upgrade
    except ErrorCode: ok = true
    assert ok and bad.isEmpty
  assert errorOf(t, 2) == ProtocolError
  assert current(t, V3).v.speed == 8

  restore t, save(t), late
  assert current(t, late).v.speed == 8
  put t, c.v
  assert current(t, late).v.ticks == "t5"

  # straight from the first version: V1 is read as V2, then upgraded
  var u = Slot()
  put u, V1(ticks: 9, log: @[])
  assert current(u, upgrade).v.ticks == "t9"

try: main()
except ErrorCode as e: quit "raised " & $e
echo "slot ok"
