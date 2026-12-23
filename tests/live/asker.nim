# One connection: asks for `square` until the server has it.
import std/[syncio, streamio, ioring, os]
import "../../src/typedwire/calls"

{.feature: "untyped".}
{.feature: "assumeSync".}

type Num = object
  n: int

proc main(): bool {.passive.} =
  result = false
  try:
    let (r, w) = connect("127.0.0.1:7399", dl = afterMs(5000))
    var k = openCalls(r, w)
    var x = Num()
    call k, "twice", 1, Num(n: 21), x
    echo "twice: ", x.n
    flushFile stdout
    for i in 0 ..< 1000:
      try:
        call k, "square", 1, Num(n: 12), x
        echo "square: ", x.n
        call k, "twice", 1, Num(n: 21), x
        echo "twice: ", x.n
        return true
      except ErrorCode as e:
        if e != BadOperation: quit "raised " & $e
        if i == 0: echo reason(k)
        flushFile stdout
      sleep 10
  except ErrorCode as e: echo "failed: ", $e

if not main(): quit 3
