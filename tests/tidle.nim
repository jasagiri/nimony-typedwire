# A connection that does not go on is ended; one that does is not, however long it lasts.
import std/[syncio, assertions, socket, streamio, ioring, threadpool, monotimes]
import "../src/typedwire/calls"
import "../src/typedwire/frames"

{.feature: "untyped".}
{.feature: "assumeSync".}

const IdleMs = 400

type
  Num = object
    n: int
  Text = object
    s: string

var
  ended: seq[string] = @[]     # how the connections ended, on the serving side
  over = false
  got = ""
  request = ""                 # the bytes of one that asks for a long answer

proc pause(ms: int) {.passive.} =
  var res = 0
  let c = delay()
  discard submitTimeout(afterMs(ms), c, addr res)
  suspend()

proc twice(x: Num): Num {.nimcall, raises.} = Num(n: 2 * x.n)
proc slow(x: Num): Num {.nimcall, raises.} =
  let stop = getMonoTime().ticks + int64(2 * IdleMs) * Millisecond
  while getMonoTime().ticks < stop: discard
  result = x
proc long(x: Num): Text {.nimcall, raises.} =
  var s = ""
  for i in 0 ..< x.n: s.add 'x'
  result = Text(s: s)

proc slowAndLong(x: Num): Text {.nimcall, raises.} = long(slow(x))

proc offer(c: var Call) {.nimcall.} =
  case c.name
  of "twice": c.answer(1, twice)
  of "slow": c.answer(1, slow)
  of "long": c.answer(1, long)
  of "slow and long": c.answer(1, slowAndLong)
  else: discard

proc serve(fd: cint) {.passive.} =
  let (r, w) = openStreams(fd)
  try:
    serveCalls(r, w, offer, idleMs = IdleMs)
    ended.add "closed"
  except ErrorCode as e: ended.add $e

proc expect(what, how: string) {.passive.} =
  ## The one connection that is open ends like this.
  var ms = 0
  while ended.len == 0 and ms < 10 * IdleMs:
    pause 10
    ms = ms + 10
  if ended.len != 1 or ended[0] != how:
    got.add what & ": " & (if ended.len == 0: "still open" else: ended[0]) & "; "
  ended = @[]

proc sends(address, what, bytes: string) {.passive, raises.} =
  ## These bytes and then nothing.
  var (r, w) = connect(address, dl = afterMs(5000))
  renew r, never
  write w, bytes
  flush w
  expect what, "TimeoutError"
  abort w

proc sendsSlowly(address: string) {.passive, raises.} =
  ## Never silent for long, and still never a whole request.
  var (r, w) = connect(address, dl = afterMs(5000))
  renew r, never
  write w, "\4\0\0\0TWC1\xFF\0\0\0"
  flush w
  for i in 0 ..< 12:
    if ended.len > 0: break
    pause IdleMs div 4
    try:
      write w, "x"
      flush w
    except ErrorCode: break    # it is ended there: see below how
  if ended.len == 0: got.add "a slow request goes on for ever; "
  expect "a slow request", "TimeoutError"
  abort w

proc record(r: sink Reader; w: sink Writer) {.passive.} =
  ## Takes down the request that `call` sends, and does not answer.
  var rr = r
  var ww = w
  var hello = ""
  try:
    putFrame ww, "TWC1"
    if not getFrame(rr, 64, hello) or not getFrame(rr, 4096, request): got.add "no request; "
    close ww
  except ErrorCode as e: got.add "record: " & $e & "; "

proc takesNothing(address: string) {.passive, raises.} =
  ## Asks for more than the buffers between the two hold, and does not read it.
  var (r1, w1) = pipe()
  var (r2, w2) = pipe()
  submit delay(record(r1, w2))
  var k = openCalls(r2, w1)
  var t = Text()
  try:
    call k, "long", 1, Num(n: 12_000_000), t
    got.add "record answers; "
  except ErrorCode as e: assert e == ProtocolError
  var bytes = "\4\0\0\0TWC1"
  for i in 0 .. 3: bytes.add char((request.len shr (8 * i)) and 0xFF)
  bytes.add request
  sends address, "an answer that nobody takes", bytes

proc goesOn(address: string) {.passive, raises.} =
  let (r, w) = connect(address, dl = afterMs(5000))
  var rr = r
  renew rr, never
  var k = openCalls(rr, w)
  var t = Num()
  for i in 0 ..< 8:            # twice as long as the limit
    pause IdleMs div 4
    call k, "twice", 1, Num(n: i), t
    assert t.n == 2 * i
  call k, "slow", 1, Num(n: 7), t        # the computation takes longer than the limit
  assert t.n == 7
  var s = Text()
  call k, "slow and long", 1, Num(n: 12_000_000), s    # more than fits between the two
  assert s.s.len == 12_000_000
  call k, "twice", 1, Num(n: 21), t
  assert t.n == 42
  if ended.len > 0: got.add "ended although it goes on; "
  close k
  expect "a caller that goes on", "closed"

proc accepting(l: cint) {.passive.} =
  while true:
    var peer = PeerAddr()
    let fd = acceptAsync(l, peer, never)
    if fd < 0: quit "accept failed"
    submit delay(serve(cint(fd)))

proc main() {.passive.} =
  try:
    let l = listenTcp(0'u16)
    let address = "127.0.0.1:" & $boundPort(l)
    submit delay(accepting(l))
    sends address, "silent from the start", ""
    sends address, "a part of the greeting", "\4\0\0\0TW"
    sends address, "silent after the greeting", "\4\0\0\0TWC1"
    sends address, "a part of a request", "\4\0\0\0TWC1\xFF\0\0\0abc"
    sendsSlowly address
    takesNothing address
    goesOn address
  except ErrorCode as e: got.add "raised " & $e
  over = true

submit delay(main())
while not over:
  if not poolHelp(): discard reactorPoll(1)
if got.len > 0: quit "got: " & got
echo "idle ok"
