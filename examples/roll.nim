## roll OLD NEW COMMAND HOST:PORT...: gives version NEW to the workers, one after the
## other. For each it runs `COMMAND HOST:PORT VERSION`, which has to bring the source of
## that version to the machine and to end with `nifexec reload`. Ends with 0 when every
## worker runs NEW, with 2 when all are back at OLD, and with 3 when somebody has to look.
import std/[syncio, cmdline]
import "../src/typedwire/rollout"

{.feature: "untyped".}
{.feature: "assumeSync".}

type
  Price = object
    cents: int64
  Total = object
    cents: int64

var command = ""

proc change(address, version: string): Change {.nimcall.} =
  echo address, " gets version ", version
  flushFile stdout
  # the procs of roll_worker that never loop
  result = changedBy(command & " " & address & " " & version, brief = @["versionHere", "tax", "offer"])

proc same(ask: Price; old, new: Total): bool {.nimcall.} =
  result = old.cents == new.cents
  if not result: echo ask.cents, " cents: ", old.cents, " before, ", new.cents, " now"

proc main(): int {.passive.} =
  command = paramStr(3)
  var workers: seq[string] = @[]
  for i in 4 .. paramCount(): workers.add paramStr(i)
  var r = newRollout(workers, old = paramStr(1), new = paramStr(2))
  # the last digit decides how a tenth is rounded, so every one is asked
  var prices: seq[Price] = @[]
  for i in 0'i64 .. 19'i64: prices.add Price(cents: 990'i64 + i)
  roll r, "tax", 1, prices, same, change
  for i in 0 ..< r.machines.len:
    echo r.machines[i].address, ": ", $r.machines[i].standing, ", version ", r.machines[i].version
  let o = outcome(r)
  echo $o, (if r.why.len > 0: ": " & r.why else: "")
  result = case o
    of AllNew: 0
    of AllOld: 2
    of Stopped, Underway: 3

if paramCount() < 4: quit "usage: roll OLD NEW COMMAND HOST:PORT..."
quit main()
