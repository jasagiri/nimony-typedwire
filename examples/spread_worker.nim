## spread_worker PORT [NAME]: searches for whoever asks, on the GPU when built with
## -d:gpu (C backend). Listens on 127.0.0.1 only: let ssh forward the port.
import std/[syncio, cmdline, strutils, socket, streamio, threadpool, ioring, locks]
import "../src/typedwire/calls"
import collatz
when defined(gpu):
  import "../src/typedwire/device"

{.feature: "untyped".}
{.feature: "assumeSync".}

var name = "CPU"

when defined(gpu):
  type Item = object
    first: int64
  var
    gpu: Device
    kernel: Kernel[Item, Longest]
    turn: Lock                # one queue, and calls come from several threads

  proc openGpu() {.raises.} =
    gpu = openDevice()
    kernel = prepare[Item, Longest](gpu, """
      void each(global const In *x, global Out *y) {
        long start = 0, most = -1, total = 0;
        for (long i = x->first; i < x->first + 64; i++) {
          ulong n = i; long steps = 0;
          while (n != 1) { n = (n & 1) ? 3 * n + 1 : n >> 1; steps++; }
          total += steps;
          if (steps > most) { most = steps; start = i; }
        }
        y->start = start; y->steps = most; y->total = total;
      }""")
    name = gpu.name

  proc searched(x: Range): Found {.nimcall, raises.} =
    check x
    var items = newSeqOfCap[Item](int(x.blocks))
    for i in 0'i64 ..< x.blocks: items.add Item(first: x.first + i * PerBlock)
    var parts: seq[Longest] = @[]
    withLock turn: parts = run(gpu, kernel, items)
    result = Found(by: name, longest: nothing())
    for p in parts: result.longest.add p
else:
  proc searched(x: Range): Found {.nimcall, raises.} =
    check x
    result = Found(by: name, longest: search(x))

proc offer(c: var Call) {.nimcall.} =
  if c.name == "collatz": c.answer(1, searched)

proc serve(fd: cint) {.passive.} =
  let (r, w) = openStreams(fd)
  try: serveCalls(r, w, offer)
  except ErrorCode as e: echo "connection lost: ", $e

proc startListening(s, backlog: cint): cint {.importc: "listen".}

proc bindAsync(fd: cint; port: uint16): int {.passive.} =
  result = 0
  when not defined(windows):     # there it would let a second program take the port
    # A worker that was restarted has to get its port back at once.
    var yes: cint = 1
    let o = delay()
    discard submitSetSockOpt(fd, SOL_SOCKET, SO_REUSEADDR, addr yes, SockLen(sizeof(yes)), never, o, addr result)
    suspend()
    if result != 0: return result
  var sa = Sockaddr_storage()
  var len = SockLen(0)
  loopbackAddr sa, len, port
  let c = delay()
  discard submitBind(fd, sa, len, never, c, addr result)
  suspend()

const Passing = [-23, -24, -53, -103]
  ## No descriptor left (ENFILE, EMFILE), or the peer was gone first (ECONNABORTED on
  ## macOS and Linux). The connections that are open must not end because of it.

proc pause(ms: int) {.passive.} =
  var res = 0
  let c = delay()
  discard submitTimeout(afterMs(ms), c, addr res)
  suspend()

proc main(port: uint16) {.passive.} =
  var full = false
  let l = socketNonBlocking()
  if l < 0 or bindAsync(l, port) != 0 or startListening(l, 128) != 0:
    quit "cannot listen on port " & $port
  echo name, " on port ", port
  flushFile stdout
  while true:
    var peer = PeerAddr()
    let fd = acceptAsync(l, peer, never)
    if fd < 0:
      if fd notin Passing: quit "accept failed: " & $fd
      if not full: echo "cannot accept for now: ", fd
      full = true
      pause 100
      continue
    full = false
    submit delay(serve(cint(fd)))

when defined(gpu):
  initLock turn
  try: openGpu()
  except ErrorCode as e: quit "no GPU: " & $e & " " & gpu.problem
if paramCount() >= 2: name = paramStr(2) & ", " & name
main(uint16(try: parseInt(paramStr(1)) except ErrorCode: 7072))
