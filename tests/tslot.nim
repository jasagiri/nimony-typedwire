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

type V5 = object            # a V2 can be read as this, but upgraded it says more
  ticks: int
  log: seq[string]
  speed: int
  fast: bool
proc judged(old: V2): V5 = V5(ticks: old.ticks, log: old.log, speed: old.speed, fast: old.speed > 3)

proc fromOther(old: Other): V3 = V3(ticks: "x", speed: 0)

type Twin = object          # the fields of V1, perhaps with another meaning
  ticks: int
  log: seq[string]

proc ticksOf(s: var Slot): int {.raises.} = current(s, V1).v.ticks
proc speedOf(s: var Slot): int {.raises.} = current(s, V2).v.speed   # leaves the box when it returns

proc errorOf(s: var Slot; what: int): ErrorCode =
  result = Success
  try:
    case what
    of 0: discard current(s, Other)
    of 1: discard current(s, V3)
    of 3: discard save(s)
    of 4: discard current(s, V2)
    of 5: discard current(s, fromOther)
    else: restore s, "junk", upgrade
  except ErrorCode as e: result = e

proc main() {.raises.} =
  var s = Slot()
  assert s.isEmpty
  assert errorOf(s, 0) == BadOperation
  assert errorOf(s, 3) == BadOperation
  put s, V1(ticks: 1, log: @["a"])
  block:
    let a = current(s, V1)
    a.v.ticks = 5
    assert current(s, V1).v.ticks == 5        # the same box, not a copy
    assert s.migrations == 0
    assert errorOf(s, 4) == BadOperation      # what a still writes would be lost
    a.v.ticks = 6
    assert current(s, V1).v.ticks == 6 and s.migrations == 0
    a.v.ticks = 5

  block:
    let b = current(s, V2)                    # nobody has it any more
    assert b.v.ticks == 5 and b.v.log == @["a"] and b.v.speed == 0
    b.v.speed = 7
    assert speedOf(s) == 7
    assert s.migrations == 1

  assert errorOf(s, 0) == BadOperation        # does not fit: nothing happened
  assert errorOf(s, 1) == BadOperation
  assert speedOf(s) == 7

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

  var j = Slot()                              # through the proc, although it fits
  put j, V2(ticks: 1, log: @[], speed: 7)
  assert current(j, judged).v.fast
  put j, V2(ticks: 1, log: @[], speed: 7)
  assert not current(j, V5).v.fast            # without a proc it is only read

  # what did not fit is said, with its path, until a call succeeds
  var w = Slot()
  assert errorOf(w, 0) == BadOperation
  assert reason(w) == "the slot is empty"
  put w, V1(ticks: 1, log: @[])
  assert reason(w) == ""
  assert errorOf(w, 0) == BadOperation
  assert reason(w) == "ticks: the field is gone"
  assert errorOf(w, 5) == BadOperation        # neither V3 itself nor what `fromOther` takes
  assert reason(w) == "ticks: was int64, is string; for the conversion: ticks: the field is gone"
  assert ticksOf(w) == 1
  assert reason(w) == ""
  block:
    let held = current(w, V1)
    assert errorOf(w, 4) == BadOperation
    assert reason(w) == "somebody still has what an earlier `current` returned"
    assert held.v.ticks == 1

  # a value that was only read as the new type: no proc has seen it
  assert unconverted(w) == ""
  assert speedOf(w) == 0
  assert unconverted(w) == "speed: new field"
  assert speedOf(w) == 0
  assert unconverted(w) == "speed: new field" # until the next conversion
  block: discard current(w, upgrade)
  assert unconverted(w) == ""
  put w, Twin(ticks: 1, log: @[])
  assert unconverted(w) == ""
  assert ticksOf(w) == 1
  assert unconverted(w) == "the value: another type with the same fields"

  # straight from the first version: V1 is read as V2, then upgraded
  var u = Slot()
  put u, V1(ticks: 9, log: @[])
  assert current(u, upgrade).v.ticks == "t9"

try: main()
except ErrorCode as e: quit "raised " & $e
echo "slot ok"
