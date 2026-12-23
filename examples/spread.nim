## spread MILLIONS HOST:PORT...: spreads one search over the machines given. Each
## takes the next part when it is done with its last one, so a fast one does more.
## The part of a machine that goes away is given to another: the search changes
## nothing, so doing a part twice does no harm. A machine whose clock does not agree
## with the one here is not let in, and has to go when that happens later.
import std/[syncio, cmdline, strutils, streamio, ioring, threadpool, atomics, locks, monotimes]
import "../src/typedwire/calls"
import collatz

{.feature: "untyped".}
{.feature: "assumeSync".}

const
  PerPart = 65536'i64         # blocks: 4 million numbers
  ClockLimit = 250 * Millisecond

var
  todo: seq[Range] = @[]
  answer = nothing()
  missing = 0                 # parts without an answer
  guard: Lock
  busy = 0                    # machines still at work

proc agree(k: var Caller; clocks: var Clocks; problem: var string) {.passive, raises.} =
  try: checkClock k, clocks
  except ErrorCode as e:
    problem = ", refused: " & reason(k)
    raise e

proc work(address: string) {.passive.} =
  var by = address
  var parts = 0
  var mine = Range()
  var have = false
  let begin = getMonoTime().ticks
  var problem = ""
  try:
    let (r, w) = connect(address, dl = afterMs(5000))
    var k = openCalls(r, w)
    var clocks = Clocks(limit: ClockLimit)
    agree k, clocks, problem
    while true:
      withLock guard:
        have = todo.len > 0
        if have: mine = todo.pop()
      if not have: break
      var f = Found()
      call k, "collatz", 1, mine, f
      agree k, clocks, problem          # before the answer counts
      withLock guard:
        answer.add f.longest
        dec missing
      have = false
      by = f.by
      inc parts
    close k
  except ErrorCode as e:
    if problem.len == 0: problem = ", lost: " & $e
  if have:
    withLock guard: todo.add mine
  let ms = (getMonoTime().ticks - begin) div 1000000
  let rate = if ms > 0: int64(parts) * PerPart * PerBlock div 1000 div ms else: 0'i64
  withLock guard: echo by, ": ", parts, " parts, ", rate, " million numbers/s", problem
  discard atomicFetchSub(busy, 1)

proc main(millions: int) =
  initLock guard
  let blocks = (int64(millions) * 1000000 + PerBlock - 1) div PerBlock
  var at = 0'i64
  while at < blocks:
    let n = min(PerPart, blocks - at)
    todo.add Range(first: 1 + at * PerBlock, blocks: n)
    at += n
  missing = todo.len
  busy = paramCount() - 1
  let begin = getMonoTime().ticks
  for i in 2 .. paramCount(): submit delay(work(paramStr(i)))
  # Both: what this thread starts in its turn is only completed by its own poll.
  while atomicLoad(busy, moAcquire) > 0:
    if not poolHelp(): discard reactorPoll(1)
  if missing > 0: quit $missing & " parts are left and no machine is"
  echo "1 to ", blocks * PerBlock, ": ", answer.start, " takes the most steps, ", answer.steps,
    "; all together ", answer.total, "; ", (getMonoTime().ticks - begin) div 1000000, " ms"

if paramCount() < 2: quit "usage: spread MILLIONS HOST:PORT..."
main(try: parseInt(paramStr(1)) except ErrorCode: 100)
