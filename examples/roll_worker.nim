## roll_worker PORT: adds the tax to a price, and can be replaced while it is asked.
## `examples/roll.nim` gives a new version to several of these, see README.
import std/[syncio, cmdline, strutils, socket, streamio, threadpool, ioring, livereload]
import "../src/typedwire" / [calls, rollout]

{.feature: "untyped".}
{.feature: "assumeSync".}

type
  Price = object
    cents: int64
  Total = object
    cents: int64

proc versionHere(q: VersionQuestion): VersionAnswer {.nimcall, raises.} = VersionAnswer(name: "1")

proc tax(p: Price): Total {.nimcall, raises.} = Total(cents: p.cents * 110 div 100)

proc offer(c: var Call) {.nimcall.} =
  case c.name
  of VersionCall: c.answer(1, versionHere)
  of "tax": c.answer(1, tax)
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

proc main(port: int) {.passive.} =
  if port < 1 or port > 65535: quit "usage: roll_worker PORT"
  try:
    var l = listen(uint16(port))
    echo "on port ", port
    flushFile stdout
    submit delay(takeOver())
    while true:
      var peer = PeerAddr()
      let fd = acceptAsync(l.fd, peer, never)
      if fd < 0: quit "accept failed"
      submit delay(serve(cint(fd)))
  except ErrorCode as e: quit "cannot listen: " & $e

main(try: parseInt(paramStr(1)) except ErrorCode: 0)
