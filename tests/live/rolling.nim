# Keeps one connection to every worker of tests/roll.sh and asks them all the time. A
# call that fails or a connection that ends is what must not happen. Changed by the test
# while it runs.
import std/[syncio, cmdline, os, streamio, ioring, livereload]
import "../../src/typedwire/calls"

{.feature: "untyped".}
{.feature: "assumeSync".}

type
  Price = object
    cents: int64
  Total = object
    cents: int64

var asked = 0

proc ask(k: var Caller): int64 {.passive, raises, noinline.} =
  var t = Total()
  call k, "tax", 1, Price(cents: 1000'i64), t
  result = t.cents

proc report(sum: int64) {.noinline.} =
  echo "v1 ", asked, " ", sum
  flushFile stdout

proc main() {.passive.} =
  try:
    let (r1, w1) = connect("127.0.0.1:" & paramStr(1), dl = afterMs(600_000))
    let (r2, w2) = connect("127.0.0.1:" & paramStr(2), dl = afterMs(600_000))
    let (r3, w3) = connect("127.0.0.1:" & paramStr(3), dl = afterMs(600_000))
    var a = openCalls(r1, w1)
    var b = openCalls(r2, w2)
    var c = openCalls(r3, w3)
    while true:
      let sum = ask(a) + ask(b) + ask(c)
      asked = asked + 3
      report sum
      maybeHotCodeReload()   # a new version takes over here, and nowhere else
      sleep 5
  except ErrorCode as e: quit "FAILED: " & $e

main()
