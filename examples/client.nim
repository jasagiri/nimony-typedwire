## client VERSION [HOST:PORT]: sends three jobs of that version (1 or 2).
import std/[syncio, cmdline, streamio, ioring]
import "../src/typedwire"
import versions

{.feature: "untyped".}
{.feature: "assumeSync".}

func job(version: string; i: int): JobV2 =
  JobV2(id: i, name: "job " & $i & " of client " & version, numbers: @[i, 10 * i, 100 * i], priority: high)

proc talk[Out](k: var Link[Out, Answer, Answer]; version: string): bool {.passive, raises.} =
  if k.refusal.len > 0:
    echo "refused: ", k.refusal
    return false
  for i in 1 .. 3:
    let j = job(version, i)
    when Out is JobV1: send k, JobV1(id: j.id, name: j.name, numbers: j.numbers)
    else: send k, j
    var a = Answer()
    if not recv(k, a): return false
    echo a.server, ": ", a.title, " = ", a.sum
  close k
  result = true

proc main(version, address: string): bool {.passive.} =
  result = false
  try:
    let (r, w) = connect(address, dl = afterMs(5000))
    if version == "1":
      var k = openLink[JobV1, Answer](r, w)
      result = talk(k, version)
    else:
      var k = openLink[JobV2, Answer](r, w)
      result = talk(k, version)
  except ErrorCode as e: echo "failed: ", $e

let version = if paramCount() >= 1: paramStr(1) else: "1"
let address = if paramCount() >= 2: paramStr(2) else: "127.0.0.1:7070"
if not main(version, address): quit 3
