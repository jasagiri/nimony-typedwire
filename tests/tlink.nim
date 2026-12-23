# Two ends in one process, over a pair of pipes.
import std/[syncio, assertions, streamio, threadpool, atomics]
import "../src/typedwire"

{.feature: "untyped".}
{.feature: "assumeSync".}

type
  Job1 = object
    id: int
    name: string
  Job2 = object            # a field more
    id: int
    name: string
    tries: int
  Job3 = object            # another type: needs `migrate`
    id: string
    title: string
  Answer = object
    text: string

var got = ""
var refusedHere = ""
var refusedThere = ""
var left = 0

proc serve1(r: sink Reader; w: sink Writer) {.passive.} =
  try:
    var k = openLink[Answer, Job2](r, w)
    refusedThere = k.refusal
    if k.refusal.len == 0:
      var j = Job2()
      while recv(k, j):
        got.add $j.id & "/" & j.name & "/" & $j.tries & " "
        send k, Answer(text: "did " & j.name)
  except ErrorCode as e: got.add "server raised " & $e
  discard atomicFetchSub(left, 1)

proc up(old: Job1): Job3 = Job3(id: "#" & $old.id, title: old.name)

proc serve3(r: sink Reader; w: sink Writer) {.passive.} =
  try:
    var k = openLink[Answer, Job3, Job1](r, w, up)
    refusedThere = k.refusal
    if k.refusal.len == 0:
      if k.migrates: got.add "migrates "
      var j = Job3()
      while recv(k, j):
        got.add j.id & "/" & j.title & " "
        send k, Answer(text: "did " & j.title)
  except ErrorCode as e: got.add "server raised " & $e
  discard atomicFetchSub(left, 1)

proc serveOnly3(r: sink Reader; w: sink Writer) {.passive.} =
  try:
    var k = openLink[Answer, Job3](r, w)
    refusedThere = k.refusal
    var j = Job3()
    discard recv(k, j)
    got.add "received in spite of the refusal"
  except ErrorCode as e: got.add "server raised " & $e
  discard atomicFetchSub(left, 1)

proc client(r: sink Reader; w: sink Writer) {.passive.} =
  try:
    var k = openLink[Job1, Answer](r, w)
    refusedHere = k.refusal
    if k.refusal.len == 0:
      for i in 1 .. 3:
        send k, Job1(id: i, name: "job" & $i)
        var a = Answer()
        assert recv(k, a)
        assert a.text == "did job" & $i
    close k
  except ErrorCode as e: got.add "client raised " & $e
  discard atomicFetchSub(left, 1)

proc garbage(r: sink Reader; w: sink Writer) {.passive.} =
  try:
    var ww = w
    write ww, "GET / HTTP/1.1\r\n\r\n"
    close ww
    var rr = r
    discard readAll(rr)
  except ErrorCode as e: got.add "garbage raised " & $e
  discard atomicFetchSub(left, 1)

proc wait() =
  while atomicLoad(left, moAcquire) > 0: discard poolHelp()

template run(server, peer: untyped; expected: string) =
  got = ""; refusedHere = ""; refusedThere = ""
  left = 2
  block:
    var (r1, w1) = pipe()
    var (r2, w2) = pipe()
    submit(delay(server(r1, w2)))
    submit(delay(peer(r2, w1)))
  wait()
  if got != expected: quit "got: " & got & "\nexpected: " & expected

run serve1, client, "1/job1/0 2/job2/0 3/job3/0 "
assert refusedHere == "" and refusedThere == ""
run serve3, client, "migrates #1/job1 #2/job2 #3/job3 "
run serveOnly3, client, "server raised BadOperation"
assert refusedThere == "cannot read what the peer sends: id: was int64, is string", refusedThere
assert refusedHere == "the peer cannot read what we send: id: was int64, is string", refusedHere
run serve1, garbage, "server raised ProtocolError"
echo "link ok"
