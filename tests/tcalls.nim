# Computations by name and version, over a pair of pipes.
import std/[syncio, assertions, streamio, threadpool, atomics]
import "../src/typedwire/calls"

{.feature: "untyped".}
{.feature: "assumeSync".}

type
  Ints = object
    xs: seq[int]
  Samples = object            # what the serving side reads: a field more
    xs: seq[int]
    skip: int
  Texts = object
    xs: seq[string]
  Stats = object              # what it answers: a field more than the caller knows
    sum: int
    count: int
  Sum = object
    sum: int
  Stats3 = object             # the caller expects a field more: gets the default
    sum: int
    count: int
    max: int

var got = ""
var left = 0
var ran = 0

func total(xs: seq[int]): int =
  result = 0
  for x in xs: result += x

proc add1(x: Ints): Sum {.nimcall, raises.} =
  inc ran
  result = Sum(sum: total(x.xs))
proc add2(x: Samples): Stats {.nimcall, raises.} =
  inc ran
  result = Stats(sum: total(x.xs), count: x.xs.len - x.skip)
proc broken(x: Ints): Sum {.nimcall, raises.} =
  inc ran
  if x.xs.len == 0: raise RangeError
  result = Sum(sum: x.xs[0])

proc longer(x: Ints): Texts {.nimcall, raises.} =
  # with 24 bytes around the characters
  var s = ""
  for i in 0 ..< x.xs[0]: s.add 'x'
  result = Texts(xs: @[s])

proc offer(c: var Call) {.nimcall.} =
  case c.name
  of "longer": c.answer(1, longer)
  of "add":
    c.answer(1, add1)
    c.answer(2, add2)
  of "broken": c.answer(1, broken)
  else: discard

proc serve(r: sink Reader; w: sink Writer) {.passive.} =
  try: serveCalls(r, w, offer, 200)
  except ErrorCode as e: got.add "server raised " & $e
  discard atomicFetchSub(left, 1)

proc failing[A](k: var Caller; name: string; version: int; x: A; error: ErrorCode; why: string) {.passive.} =
  var s = Sum(sum: -1)
  let before = ran
  try:
    call k, name, version, x, s
    got.add "no error for " & why & "; "
  except ErrorCode as e:
    if e != error or k.reason != why: got.add $e & " " & k.reason & "; "
  if s.sum != -1: got.add "written; "
  if ran != before + (if error == Failure: 1 else: 0): got.add "ran; "

proc client(r: sink Reader; w: sink Writer) {.passive.} =
  try:
    var k = openCalls(r, w)
    let x = Ints(xs: @[1, 2, 39])
    var s = Sum()
    call k, "add", 1, x, s
    assert s.sum == 42 and ran == 1
    var t = Stats()
    call k, "add", 2, x, t                 # Ints read as Samples
    assert t.sum == 42 and t.count == 3 and ran == 2
    var u = Stats3(max: 5)
    call k, "add", 2, Samples(xs: @[1], skip: 1), u
    assert u.sum == 1 and u.count == 0 and u.max == 0
    failing k, "add", 3, x, BadOperation, "`add` has no version 3, only 1, 2"
    failing k, "mul", 1, x, BadOperation, "nothing is called `mul`"
    failing k, "add", 1, Texts(xs: @["a"]), BadOperation, "cannot read the argument: xs[]: was string, is int64"
    failing k, "broken", 1, Ints(xs: @[]), Failure, "RangeError"
    # an answer the caller cannot read whole, `count` would be lost: does not run
    let before = ran
    try:
      call k, "add", 2, x, s
      got.add "read a part of the answer"
    except ErrorCode as e:
      assert e == BadOperation and k.reason == "cannot read the answer: count: the field is gone", k.reason
    assert ran == before
    call k, "broken", 1, x, s              # still usable
    assert s.sum == 1
    var texts = Texts()
    call k, "longer", 1, Ints(xs: @[176]), texts
    assert texts.xs[0].len == 176
    try:
      call k, "longer", 1, Ints(xs: @[177]), texts
      got.add "the answer was not too long"
    except ErrorCode as e: assert e == Failure and reason(k) == "the answer is too long", reason(k)
    got.add "client done"
    close k
  except ErrorCode as e: got.add "client raised " & $e
  discard atomicFetchSub(left, 1)

proc otherProtocol(r: sink Reader; w: sink Writer) {.passive.} =
  try:
    var ww = w
    write ww, "\4\0\0\0TWC2"
    close ww
    var rr = r
    discard readAll(rr)
  except ErrorCode as e: got.add "other raised " & $e
  discard atomicFetchSub(left, 1)

left = 2
block:
  var (r1, w1) = pipe()
  var (r2, w2) = pipe()
  submit(delay(serve(r1, w2)))
  submit(delay(client(r2, w1)))
while atomicLoad(left, moAcquire) > 0: (if not poolHelp(): discard reactorPoll(1))
if got != "client done": quit "got: " & got
got = ""
left = 2
block:
  var (r1, w1) = pipe()
  var (r2, w2) = pipe()
  submit(delay(serve(r1, w2)))
  submit(delay(otherProtocol(r2, w1)))
while atomicLoad(left, moAcquire) > 0: (if not poolHelp(): discard reactorPoll(1))
if got != "server raised ProtocolError": quit "got: " & got
echo "calls ok"
