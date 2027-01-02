## compute_server [PORT]: moves bodies for whoever asks. Version 2 of `move` runs
## on the GPU; it is only on offer when built with -d:gpu (C backend).
import std/[syncio, cmdline, strutils, socket, streamio, threadpool, ioring]
import "../src/typedwire/calls"
import bodies
when defined(gpu):
  import "../src/typedwire/device"

{.feature: "untyped".}
{.feature: "assumeSync".}

proc moveHere(x: Scene): Moved {.nimcall, raises.} =
  result = Moved(by: "CPU", at: newSeqOfCap[Vec](x.bodies.len))
  for b in x.bodies:
    result.at.add Vec(x: b.pos.x + b.speed.x * x.dt, y: b.pos.y + b.speed.y * x.dt)

when defined(gpu):
  type Item = object
    body: Body
    dt: float32
  proc moveOnGpu(x: Scene): Moved {.nimcall, raises.} =
    var d = openDevice()
    let k = prepare[Item, Vec](d, """
      void each(global const In *x, global Out *y) {
        y->x = x->body.pos.x + x->body.speed.x * x->dt;
        y->y = x->body.pos.y + x->body.speed.y * x->dt;
      }""")
    var items = newSeqOfCap[Item](x.bodies.len)
    for b in x.bodies: items.add Item(body: b, dt: x.dt)
    result = Moved(by: d.name, at: run(d, k, items))
    close k
    close d

proc offer(c: var Call) {.passive.} =
  case c.name
  of "move":
    c.answer(1, moveHere)
    when defined(gpu): c.answer(2, moveOnGpu)
  else: discard

proc serve(fd: cint) {.passive.} =
  let (r, w) = openStreams(fd)
  try: serveCalls(r, w, offer)
  except ErrorCode as e: echo "connection lost: ", $e

proc main(port: uint16) {.passive.} =
  try:
    var l = listen(port)
    echo "serving on port ", boundPort(l)
    flushFile stdout
    while true:
      var peer = PeerAddr()
      let fd = acceptAsync(l.fd, peer, never)
      if fd < 0: quit "accept failed"
      submit delay(serve(cint(fd)))
  except ErrorCode as e: quit "cannot listen: " & $e

main(uint16(try: (if paramCount() >= 1: parseInt(paramStr(1)) else: 7071) except ErrorCode: 7071))
