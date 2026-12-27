# One connection to the server: asks for two computations again and again.
import std/[syncio, os, streamio, ioring]
import typedwire/calls

{.feature: "untyped".}
{.feature: "assumeSync".}

type Num = object
  n: int

proc main() {.passive.} =
  try:
    let (r, w) = connect("127.0.0.1:7399", dl = afterMs(600_000))
    var k = openCalls(r, w)
    var asked = 0
    while true:
      var x = Num()
      inc asked
      call k, "twice", 1, Num(n: 12), x
      var line = $asked & ": twice 12 is " & $x.n & ", "
      try:
        call k, "square", 1, Num(n: 12), x
        line.add "square 12 is " & $x.n
      except ErrorCode as e:
        if e != BadOperation: quit "FAILED: " & $e
        line.add reason(k)
      echo line
      flushFile stdout
      sleep 700
  except ErrorCode as e: quit "FAILED: " & $e

main()
