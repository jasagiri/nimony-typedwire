## server VERSION [PORT]: adds up the numbers of the jobs it gets.
## VERSION is 1, 2, 3 or 3only (3 without the migration of older jobs).
import std/[syncio, cmdline, strutils, socket, streamio, threadpool, ioring]
import "../src/typedwire"
import versions

{.feature: "untyped".}
{.feature: "assumeSync".}

func total(xs: seq[int]): int =
  result = 0
  for x in xs: result += x

proc talk[In, Old](k: var Link[Answer, In, Old]; me: string) {.passive, raises.} =
  if k.refusal.len > 0:
    echo "refused: ", k.refusal
    return
  echo "connected: ", $k.fit.kind, (if k.fit.why.len > 0: " (" & k.fit.why & ")" else: ""),
       (if k.migrates: ", through upgrade()" else: "")
  var j = default(In)
  while recv(k, j):
    let title = when In is JobV3: j.title else: j.name
    echo "  ", title, " ", j.numbers.len, " numbers"
    send k, Answer(server: me, title: title, sum: total(j.numbers))

proc serve(fd: cint; version: string) {.passive.} =
  let (r, w) = openStreams(fd)
  let me = "server " & version
  try:
    case version
    of "1":
      var k = openLink[Answer, JobV1](r, w)
      talk k, me
    of "2":
      var k = openLink[Answer, JobV2](r, w)
      talk k, me
    of "3only":
      var k = openLink[Answer, JobV3](r, w)
      talk k, me
    else:
      var k = openLink[Answer, JobV3, JobV2](r, w, upgrade)
      talk k, me
  except ErrorCode as e: echo "connection lost: ", $e
  flushFile stdout

proc main(version: string; port: uint16) {.passive.} =
  try:
    var l = listen(port)
    echo "server ", version, " on port ", boundPort(l)
    flushFile stdout
    while true:
      var peer = PeerAddr()
      let fd = acceptAsync(l.fd, peer, never)
      if fd < 0: quit "accept failed"
      submit delay(serve(cint(fd), version))
  except ErrorCode as e: quit "cannot listen: " & $e

let version = if paramCount() >= 1: paramStr(1) else: "1"
let port = try: (if paramCount() >= 2: parseInt(paramStr(2)) else: 7070) except ErrorCode: 7070
main(version, uint16(port))
