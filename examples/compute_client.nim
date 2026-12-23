## compute_client [HOST:PORT]: asks for each version of `move`, and for one that
## nobody has.
import std/[syncio, cmdline, streamio, ioring]
import "../src/typedwire/calls"
import bodies

{.feature: "untyped".}
{.feature: "assumeSync".}

proc main(address: string): bool {.passive.} =
  result = false
  try:
    let (r, w) = connect(address, dl = afterMs(5000))
    var k = openCalls(r, w)
    var scene = Scene(dt: 0.5'f32)
    for i in 0 ..< 1000:
      scene.bodies.add Body(pos: Vec(x: float32(i), y: 1.0'f32), speed: Vec(x: 2.0'f32, y: -1.0'f32))
    for version in 1 .. 3:
      var m = Moved()
      try:
        call k, "move", version, scene, m
        echo "version ", version, ": ", m.at.len, " bodies on ", m.by, ", the last at ", m.at[999].x, " ", m.at[999].y
      except ErrorCode as e: echo "version ", version, ": ", $e, ", ", reason(k)
    close k
    result = true
  except ErrorCode as e: echo "failed: ", $e

if not main(if paramCount() >= 1: paramStr(1) else: "127.0.0.1:7071"): quit 3
