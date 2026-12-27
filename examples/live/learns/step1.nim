# The server. It is changed while a client is connected (also by tests/live.sh).
import std/[syncio, socket, streamio, threadpool, ioring]
import typedwire/calls

{.feature: "untyped".}
{.feature: "assumeSync".}

type Num = object
  n: int

proc twice(x: Num): Num {.nimcall, raises.} = Num(n: x.n * 2)

proc offer(c: var Call) {.nimcall.} =
  case c.name
  of "twice": c.answer(1, twice)
  else: discard

proc serve(fd: cint) {.passive.} =
  let (r, w) = openStreams(fd)
  try: serveCalls(r, w, offer)
  except ErrorCode as e: echo "connection lost: ", $e

proc main() {.passive.} =
  try:
    var l = listen(7399)
    echo "ready"
    echo "listening"
    flushFile stdout
    while true:
      var peer = PeerAddr()
      let fd = acceptAsync(l.fd, peer, never)
      if fd < 0: quit "accept failed"
      submit delay(serve(cint(fd)))
  except ErrorCode as e: quit "cannot listen: " & $e
main()
