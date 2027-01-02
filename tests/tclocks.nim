# Whether two clocks agree: the judgement on made-up readings, then over a pipe with
# a peer whose clock is set while it serves.
import std/[syncio, assertions, streamio, threadpool, atomics, ioring]
import "../src/typedwire/calls"

{.feature: "untyped".}
{.feature: "assumeSync".}

const
  Limit = 250 * Millisecond
  Start = 1_800_000_000_000_000_000'i64

func at(wallMs, steadyMs: int64): ClockReading =
  ClockReading(wall: Start + wallMs * Millisecond, steady: steadyMs * Millisecond)

proc says(c: var Clocks; before, there, after: ClockReading; want: string) =
  let got = judge(c, before, there, after)
  assert got == want, "got: " & got & "\nwant: " & want

block:
  var c = Clocks(limit: Limit)
  says c, at(0, 0), at(1, 900), at(2, 2), ""
  says c, at(1000, 1000), at(1201, 1900), at(1002, 1002), ""           # 200 ms more is no jump
  # slow drift on both sides is not a jump, only the distance counts
  says c, at(2000, 2000), at(2241, 2700), at(2002, 2002), ""
  says c, at(3000, 3000), at(3301, 3700), at(3002, 3002),
    "the clock of the peer is 299 ms ahead, more than the 250 ms allowed"
block:
  var c = Clocks(limit: Limit)
  says c, at(0, 0), at(-1400, 900), at(2, 2), "the clock of the peer is 1401 ms behind, more than the 250 ms allowed"
  says c, at(0, 0), at(0, 900), at(600, 600), "cannot tell whether the clocks agree up to 250 ms: the answer took 600 ms"
  says c, at(0, 0), at(5000, 900), at(600, 600),
    "the clock of the peer is 4699 ms ahead, more than the 250 ms allowed"
  # refused is not agreed: the next one is the first again
  says c, at(0, 0), at(1, 5), at(2, 2), ""
  says c, at(100, 100), at(-1300, 105), at(102, 102), "the clock of the peer jumped by -1401 ms"
  says c, at(1500, 100), at(101, 105), at(1502, 102), "the clock here jumped by 1400 ms"
block:
  var c = Clocks(limit: Limit)
  says c, at(0, 0), at(0, 0), at(1400, 2), "the clock here jumped by 1398 ms"   # while asking
  const none = "there is a clock that tells no sensible time"
  says c, at(0, 0), ClockReading(wall: high(int64), steady: 0), at(2, 2), none
  says c, at(0, 0), ClockReading(wall: low(int64), steady: 0), at(2, 2), none
  says c, at(0, 0), ClockReading(wall: Start, steady: low(int64)), at(2, 2), none
  says c, at(0, 5), at(0, 0), at(2, 2), none

var left = 0
var got = ""
var ahead = 0'i64              # how far the clock of the serving side was set

proc skewed(q: ClockQuestion): ClockReading {.nimcall, raises.} =
  result = readClock()
  result.wall = result.wall + ahead * Millisecond

proc offerSkewed(c: var Call) {.passive.} =
  if c.name == ClockCall: c.answer(1, skewed)
proc offerNothing(c: var Call) {.passive.} = discard
proc offerOther(c: var Call) {.passive.} =
  if c.name == ClockCall: c.answer(2, skewed)

proc serve(r: sink Reader; w: sink Writer; offer: proc (c: var Call) {.passive.}) {.passive.} =
  try: serveCalls(r, w, offer)
  except ErrorCode as e: got.add "server raised " & $e
  discard atomicFetchSub(left, 1)

proc verdict(k: var Caller; c: var Clocks): string {.passive.} =
  result = "agree"
  try: checkClock k, c
  except ErrorCode as e: result = $e & ": " & reason(k)

func startsWith(s, prefix: string): bool =
  s.len >= prefix.len and s.substr(0, prefix.len - 1) == prefix

proc client(r: sink Reader; w: sink Writer; skews: bool) {.passive.} =
  try:
    var k = openCalls(r, w)
    var c = Clocks(limit: Limit)
    let first = verdict(k, c)
    assert first == "agree", first
    if skews:
      ahead = -1400
      let second = verdict(k, c)
      assert second.startsWith("BadOperation: the clock of the peer jumped by -1"), second
      var fresh = Clocks(limit: Limit)
      let third = verdict(k, fresh)
      assert third.startsWith("BadOperation: the clock of the peer is 1") and
             third.substr(third.len - 34, third.len - 1) == " behind, more than the 250 ms allowed".substr(3, 36), third
      ahead = 0
      let fourth = verdict(k, c)
      assert fourth == "agree", fourth      # set back: as it was when they agreed
    got.add "client done;"
    close k
  except ErrorCode as e: got.add "client raised " & $e
  discard atomicFetchSub(left, 1)

proc talk(offer: proc (c: var Call) {.passive.}; skews: bool) =
  got = ""
  left = 2
  var (r1, w1) = pipe()
  var (r2, w2) = pipe()
  submit(delay(serve(r1, w2, offer)))
  submit(delay(client(r2, w1, skews)))
  while atomicLoad(left, moAcquire) > 0: (if not poolHelp(): discard reactorPoll(1))
  if got != "client done;": quit "got: " & got

talk offerSkewed, true
talk offerNothing, false
echo "clocks ok"
