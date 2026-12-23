## worker [PORT]: serves the calls that bench/load.nim times.
import std/[syncio, cmdline, strutils, socket, streamio, threadpool, ioring]
import "../src/typedwire/calls"
import work

{.feature: "untyped".}
{.feature: "assumeSync".}

proc echoIt(x: Blob): Blob {.nimcall, raises.} = x
proc spin(x: Load): Sum {.nimcall, raises.} = burn(x)

proc offer(c: var Call) {.nimcall.} =
  case c.name
  of "echo": c.answer(1, echoIt)
  of "spin": c.answer(1, spin)
  else: discard

proc serve(fd: cint) {.passive.} =
  let (r, w) = openStreams(fd)
  try: serveCalls(r, w, offer, 1 shl 30)
  except ErrorCode as e: echo "connection lost: ", $e

proc main(port: uint16) {.passive.} =
  try:
    var l = listen(port)
    echo "on port ", boundPort(l)
    flushFile stdout
    while true:
      var peer = PeerAddr()
      let fd = acceptAsync(l.fd, peer, never)
      if fd < 0: quit "accept failed"
      submit delay(serve(cint(fd)))
  except ErrorCode as e: quit "cannot listen: " & $e

main(uint16(try: (if paramCount() >= 1: parseInt(paramStr(1)) else: 0) except ErrorCode: 0))
