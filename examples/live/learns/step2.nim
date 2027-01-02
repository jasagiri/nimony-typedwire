# The server, with `square` added.
import std/[syncio, socket, streamio, threadpool, ioring, livereload]
import typedwire/calls

{.feature: "untyped".}
{.feature: "assumeSync".}

type Num = object
  n: int

proc twice(x: Num): Num {.nimcall, raises.} = Num(n: x.n * 2)
proc square(x: Num): Num {.nimcall, raises.} = Num(n: x.n * x.n)

proc offer(c: var Call) {.passive.} =
  case c.name
  of "twice": c.answer(1, twice)
  of "square": c.answer(1, square)
  else: discard

proc serve(fd: cint) {.passive.} =
  let (r, w) = openStreams(fd)
  try: serveCalls(r, w, offer)
  except ErrorCode as e: echo "connection lost: ", $e

proc takeOver() {.passive.} =
  ## A new version takes over here, and nowhere else. A task of its own, as a worker that nobody
  ## asks has to take one, too.
  while true:
    maybeHotCodeReload()
    sleepAsync afterMs(50)

proc main() {.passive.} =
  try:
    var l = listen(7399)
    echo "ready"
    echo "listening"
    flushFile stdout
    submit delay(takeOver())
    while true:
      var peer = PeerAddr()
      let fd = acceptAsync(l.fd, peer, never)
      if fd < 0: quit "accept failed"
      submit delay(serve(cint(fd)))
  except ErrorCode as e: quit "cannot listen: " & $e
main()
