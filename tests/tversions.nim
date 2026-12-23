# Every version of a type against every other, and bytes that are not to be trusted.
import std/[syncio, assertions]
import "../src/typedwire" / [shape, wire]

{.feature: "untyped".}

type
  Mode1 = enum idle, walk
  Mode2 = enum run, idle, walk          # a value more, and renumbered
  Mode3 = enum idle

  Job1 = object
    id: int
    name: string
    mode: Mode1
  JobGrown = object                     # fields more, another order
    retries: int
    name: string
    id: int
    mode: Mode1
  JobMode2 = object
    id: int
    name: string
    mode: Mode2
  JobMode3 = object
    id: int
    name: string
    mode: Mode3
  JobLess = object
    id: int
    mode: Mode1
  JobType = object
    id: string
    name: string
    mode: Mode1
  JobNarrow = object
    id: int32
    name: string
    mode: Mode1
  Box1 = object
    jobs: seq[Job1]
  Box2 = object
    jobs: seq[JobGrown]
  Box3 = object
    jobs: seq[JobLess]
  Tree1 = object
    v: int
    kids: seq[Tree1]
  Tree2 = object
    v: int
    color: string
    kids: seq[Tree2]
  Tree3 = object
    v: int16
    kids: seq[Tree3]

proc expect[A, B](a: typedesc[A]; b: typedesc[B]; kind: FitKind; why: string) {.raises.} =
  let f = compare(parseShape(shapeOf(A)), B)
  if f.kind != kind or f.why != why:
    quit "got: " & $f.kind & " \"" & f.why & "\"\nexpected: " & $kind & " \"" & why & "\""

proc rejects(text: string) =
  try:
    discard parseShape(text)
  except ErrorCode as e:
    assert e == ProtocolError
    return
  quit "accepted the shape " & text

proc cut[T](x: T) {.raises.} =
  # every prefix, and every byte replaced, is a value or an error, never a crash
  let sh = parseShape(shapeOf(T))
  let good = toBytes(x)
  for n in 0 ..< good.len:
    var ok = false
    try: discard fromBytes(good.substr(0, n - 1), sh, T)
    except ErrorCode as e: ok = e == ProtocolError
    assert ok, "a value cut to " & $n & " bytes was accepted"
  for n in 0 ..< good.len:
    for c in ['\0', '\1', '\x7F', '\xFF']:
      var bad = good
      bad[n] = c
      try: discard fromBytes(bad, sh, T)
      except ErrorCode as e: assert e == ProtocolError

proc main() {.raises.} =
  expect Job1, Job1, Same, ""
  expect Job1, JobGrown, Grown, "retries: new field"
  expect Job1, JobMode2, Grown, "mode: enum value `idle` was renumbered"
  expect JobMode2, Job1, Differs, "mode: enum value `run` is gone"
  expect Job1, JobMode3, Differs, "mode: enum value `walk` is gone"
  expect Job1, JobLess, Differs, "name: the field is gone"
  expect Job1, JobType, Differs, "id: was int64, is string"
  expect Job1, JobNarrow, Differs, "id: was int64, is int32"
  expect Box1, Box2, Grown, "jobs[].retries: new field"
  expect Box1, Box3, Differs, "jobs[].name: the field is gone"
  expect Tree1, Tree2, Grown, "color: new field"
  expect Tree1, Tree3, Differs, "v: was int64, is int16"
  expect seq[int], seq[uint], Differs, "[]: was int64, is uint64"
  expect int, float, Differs, "the value: was int64, is float64"

  let a = Job1(id: 7, name: "seven", mode: walk)
  let sh = parseShape(shapeOf(Job1))
  let g = fromBytes(toBytes(a), sh, JobGrown)
  assert g.id == 7 and g.name == "seven" and g.mode == walk and g.retries == 0
  let m = fromBytes(toBytes(a), sh, JobMode2)
  assert m.mode == Mode2.walk             # by name, not by number
  let t1 = Tree1(v: 1, kids: @[Tree1(v: 2), Tree1(v: 3, kids: @[Tree1(v: 4)])])
  let t2 = fromBytes(toBytes(t1), parseShape(shapeOf(Tree1)), Tree2)
  assert t2.kids[1].kids[0].v == 4 and t2.kids[0].v == 2 and t2.color == ""
  var refused = false
  try: discard fromBytes(toBytes(a), sh, JobLess)
  except ErrorCode as e: refused = e == BadOperation
  assert refused

  for s in ["", "x", "i", "i3", "i8x", "[", "[b", "(3b)", "{", "{1:a=b}", "{9:a=b;}", "{1:a=b;1:a=b;}",
            "^1", "{1:a=^2;}", "<1:a=;>", "{99999999999:a=b;}", "i99999999999", "{0:=b;", "(00 b)", "{01:a=b;}", "<1:a=-0;>", "i08"]: rejects s
  var deep = ""
  for _ in 0 ..< 100_000: deep.add "["
  rejects deep

  cut a
  cut t1
  cut Box1(jobs: @[a, a])
  # a sender that nests without end
  var bomb = ""
  for _ in 0 ..< 200_000: bomb.add "\0\0\0\0\0\0\0\0\1\0\0\0"
  var stopped = false
  try: discard fromBytes(bomb, parseShape(shapeOf(Tree1)), Tree1)
  except ErrorCode as e: stopped = e == ProtocolError
  assert stopped
  echo "versions ok"
try: main()
except ErrorCode as e: quit "raised " & $e
