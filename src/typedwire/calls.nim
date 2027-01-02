## Asking another program to compute: by name, version and types.
##
## The serving program lists what it offers in a `.passive` proc:
##
##   proc offer(c: var Call) {.passive.} =
##     case c.name
##     of "mean":
##       c.answer(1, meanOfInts)        # proc (x: Ints): float
##       c.answer(2, mean)              # proc (x: Samples): Stats {.raises.}
##     else: discard
##   serveCalls(r, w, offer)
##
## and the asking one names what it wants:
##
##   var k = openCalls(r, w)
##   var s = Stats()
##   call(k, "mean", 2, samples, s)
##
## A proc and not a table, because a reload of running code replaces procs but
## does not run module-level code again: what `offer` gains is on offer at once.
## `.passive`, because such a call is where a new version can take over for certain:
## replacing an ordinary proc is an extra of `nifexec` that another loader may not have.
##
## The version is for the MEANING of a computation, which no compiler sees. The
## types are compared like those of a link: the side that reads may have more fields or
## enum values than it is sent, or another order. Anything else, so also a field that it
## does not know, is refused with the reason before the proc runs.
##
## A computation runs at most once per `call`. After an error in the connection
## the caller cannot know whether it ran; nothing here tries again.
##
## The serving side ends a connection that is silent for a minute (`idleMs`), so a
## caller that wants to keep one asks something now and then; the clock will do.
##
## Programs that work on something together should agree on the time first:
##
##   var clocks = Clocks(limit: 250 * Millisecond)
##   checkClock k, clocks             # raises BadOperation; `reason(k)` tells why

{.feature: "untyped".}

import std/streamio
import shape, wire, frames, clocks

export shape, wire, clocks

const
  Hello = "TWC1"

type
  Status = enum
    Done
    WantShape      ## the types are not the same: here is the answer's, show the argument's
    Refused        ## the proc did not run
    Failed         ## the proc ran and raised

  Request = object
    name: string
    version: int32
    argPrint: uint64
    ansPrint: uint64           ## of an answer that the caller can read
    argShape: string           ## empty until asked for
    bytes: string

  Reply = object
    status: Status
    reason: string
    ansShape: string           ## with `WantShape`
    bytes: string

  Call* = object
    ## A request on the serving side.
    req: Request
    reply: Reply
    answered: bool
    have: string

  Caller* = object
    ## The asking end. Move-only, like its streams.
    r: Reader
    w: Writer
    reason: string
    maxFrame: int

func name*(c: Call): string = c.req.name
func version*(c: Call): int = int(c.req.version)

func reason*(k: Caller): string = k.reason
  ## Why the last `call` raised `BadOperation` or `Failure`.

proc run[A, B](c: var Call; f: proc (x: A): B {.nimcall, raises.}) =
  let mine = shapeOf(A)
  var arg = default(A)
  try:
    let theirs = parseShape(if c.req.argPrint == fingerprint(mine): mine else: c.req.argShape)
    let fit = compare(theirs, A)
    if fit.kind == Differs:
      c.reply = Reply(status: Refused, reason: "cannot read the argument: " & fit.why)
      return
    arg = fromBytes(c.req.bytes, theirs, A)
  except ErrorCode as e:
    c.reply = Reply(status: Refused, reason: "damaged argument: " & $e)
    return
  try:
    let ans = f(arg)
    c.reply = Reply(status: Done, bytes: toBytes(ans))
  except ErrorCode as e:
    c.reply = Reply(status: Failed, reason: $e)

proc answer*[A, B](c: var Call; version: int; f: proc (x: A): B {.nimcall, raises.}) =
  ## Offer `f` as this version of `c.name`. It runs only if that is what was
  ## asked for.
  if c.answered: return
  if version != int(c.req.version):
    c.have.add (if c.have.len == 0: "" else: ", ") & $version
    return
  c.answered = true
  let ans = shapeOf(B)
  if c.req.ansPrint != fingerprint(ans) or
      (c.req.argShape.len == 0 and c.req.argPrint != fingerprint(shapeOf(A))):
    c.reply = Reply(status: WantShape, ansShape: ans)
  else:
    run(c, f)

proc clockHere(q: ClockQuestion): ClockReading {.nimcall, raises.} = readClock()

proc shake(r: var Reader; w: var Writer) {.passive, raises.} =
  putFrame w, Hello
  var theirs = ""
  if not getFrame(r, 64, theirs) or theirs != Hello: raise ProtocolError

proc patience(ms: int): Deadline =
  if ms <= 0: never else: afterMs(ms)

proc serveCalls*(r: sink Reader; w: sink Writer; offer: proc (c: var Call) {.passive.};
                 maxFrame = 16 * 1024 * 1024; idleMs = 60_000) {.passive, raises.} =
  ## Answer one request after the other until the peer closes. Raises
  ## `ProtocolError` when it does not speak this protocol, and `TimeoutError` when
  ## it takes longer than `idleMs` to take an answer and send its next request
  ## whole: a connection costs a descriptor, and whoever opens many and says nothing
  ## would keep everybody else out. How long a computation runs does not count. No
  ## limit with 0, and none on a `pipe`, whose waits have no deadline.
  var rr = r
  var ww = w
  renew rr, patience(idleMs)             # for both directions
  shake rr, ww
  let form = parseShape(shapeOf(Request))
  var bytes = ""
  while getFrame(rr, maxFrame, bytes):
    var c = Call(req: fromBytes(bytes, form, Request))
    offer(c)
    if c.name == ClockCall: c.answer(1, clockHere)
    if not c.answered:
      c.reply = Reply(status: Refused, reason:
        if c.have.len == 0: "nothing is called `" & c.req.name & "`"
        else: "`" & c.req.name & "` has no version " & $c.req.version & ", only " & c.have)
    var ans = toBytes(c.reply)
    if ans.len > maxFrame:
      ans = toBytes(Reply(status: Failed, reason: "the answer is too long"))
    renew rr, patience(idleMs)           # the time of the computation is not the caller's
    putFrame ww, ans
  close ww

proc openCalls*(r: sink Reader; w: sink Writer;
                maxFrame = 16 * 1024 * 1024): Caller {.passive, raises.} =
  var rr = r
  var ww = w
  shake rr, ww
  result = Caller(r: rr, w: ww, reason: "", maxFrame: maxFrame)

proc ask(k: var Caller; q: Request): Reply {.passive, raises.} =
  let bytes = toBytes(q)
  if bytes.len > k.maxFrame: raise ValueError
  putFrame k.w, bytes
  var got = ""
  if not getFrame(k.r, k.maxFrame, got): raise ProtocolError
  result = fromBytes(got, parseShape(shapeOf(Reply)), Reply)

proc call*[A, B](k: var Caller; name: string; version: int; x: A; dest: var B) {.passive, raises.} =
  ## Have the peer compute. Raises `BadOperation` when it does not offer that,
  ## and `Failure` when its proc raised; `reason` tells more. The connection stays
  ## usable, and `dest` is only written on success.
  k.reason = ""
  let mine = shapeOf(A)
  var theirs = parseShape(shapeOf(B))
  var q = Request(name: name, version: int32(version), argPrint: fingerprint(mine),
                  ansPrint: fingerprint(shapeOf(B)), argShape: "", bytes: toBytes(x))
  var a = ask(k, q)
  if a.status == WantShape:
    theirs = parseShape(a.ansShape)
    let fit = compare(theirs, B)
    if fit.kind == Differs:
      k.reason = "cannot read the answer: " & fit.why
      raise BadOperation
    q.argShape = mine
    q.ansPrint = fingerprint(a.ansShape)
    a = ask(k, q)
  case a.status
  of Done: dest = fromBytes(a.bytes, theirs, B)
  of Failed:
    k.reason = a.reason
    raise Failure
  of Refused:
    k.reason = a.reason
    raise BadOperation
  of WantShape:
    # the peer was reloaded between the two questions
    k.reason = "the types changed while asking"
    raise BadOperation

proc checkClock*(k: var Caller; clocks: var Clocks) {.passive, raises.} =
  ## Raises `BadOperation` unless the clock here and the one of the peer are known to
  ## agree and neither was set since the last time; `reason` tells which it is. A
  ## peer that does not tell its time is refused as well.
  var before = ClockReading()
  var there = ClockReading()
  var after = ClockReading()
  var tries = 0
  while tries < 5:
    let b = readClock()
    var t = ClockReading()
    call k, ClockCall, 1, ClockQuestion(), t
    let a = readClock()
    let took = a.steady - b.steady
    # The quickest answer is the one that tells most.
    if tries == 0 or took < after.steady - before.steady:
      before = b
      there = t
      after = a
    if took <= clocks.limit div 8: break
    inc tries
  k.reason = judge(clocks, before, there, after)
  if k.reason.len > 0: raise BadOperation

proc close*(k: var Caller) {.passive, raises.} = close k.w
