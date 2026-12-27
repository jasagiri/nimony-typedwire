# One connection to each of the three workers: asks them for the tax on 9.95 all the time.
import std/[syncio, os, streamio, ioring]
import typedwire/[calls, rollout]

{.feature: "untyped".}
{.feature: "assumeSync".}

type
  Price = object
    cents: int64
  Total = object
    cents: int64

proc ask(k: var Caller): string {.passive, raises.} =
  var v = VersionAnswer(name: "")
  var t = Total()
  call k, VersionCall, 1, VersionQuestion(), v
  call k, "tax", 1, Price(cents: 995'i64), t
  result = "   v" & v.name & " " & $t.cents

proc main() {.passive.} =
  try:
    let (r1, w1) = connect("127.0.0.1:7071", dl = afterMs(600_000))
    let (r2, w2) = connect("127.0.0.1:7072", dl = afterMs(600_000))
    let (r3, w3) = connect("127.0.0.1:7073", dl = afterMs(600_000))
    var a = openCalls(r1, w1)
    var b = openCalls(r2, w2)
    var c = openCalls(r3, w3)
    var round = 0
    while true:
      inc round
      let x = ask(a)
      let y = ask(b)
      let z = ask(c)
      echo "round ", round, ":", x, y, z
      flushFile stdout
      sleep 400
  except ErrorCode as e: quit "FAILED: " & $e

main()
