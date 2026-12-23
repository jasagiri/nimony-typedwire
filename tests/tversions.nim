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

  Wrap = object                         # the recursion ends below the root
    name: string
    tree: Tree1
    n: int
  Flags = object
    on: bool
    mode: Mode1
  Empty = object
  Gaps = object
    xs: seq[Empty]
  Longs = object
    xs: seq[int64]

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

proc refuses[T](t: typedesc[T]; bytes: string) {.raises.} =
  try: discard fromBytes(bytes, parseShape(shapeOf(T)), T)
  except ErrorCode as e:
    assert e == ProtocolError
    return
  quit "accepted a damaged value"

proc chain(depth: int): string =
  # a Tree1 in a Tree1 in a Tree1 …
  result = ""
  for _ in 1 ..< depth: result.add "\0\0\0\0\0\0\0\0\1\0\0\0"
  result.add "\0\0\0\0\0\0\0\0\0\0\0\0"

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
            "^1", "{1:a=^2;}", "<1:a=;>", "{99999999999:a=b;}", "i99999999999", "{0:=b;", "(00 b)", "{01:a=b;}", "<1:a=-0;>", "i08", "(2_b)", "[b)", "{1:a_b;}"]: rejects s
  # the same names around another type one level further down
  let f = compare(parseShape("{1:v=i8;4:kids=[{1:v=i2;4:kids=[^1];}];}"), Tree1)
  assert f.kind == Differs and f.why == "kids[].v: was int16, is int64", f.why
  let w = Wrap(name: "w", tree: Tree1(v: 1, kids: @[Tree1(v: 2, kids: @[Tree1(v: 3)])]), n: 9)
  let w2 = fromBytes(toBytes(w), parseShape(shapeOf(Wrap)), Wrap)
  assert w2.n == 9 and w2.tree.kids[0].kids[0].v == 3

  refuses Flags, "\2\0\0\0\0"             # neither false nor true
  refuses Flags, "\1\2\0\0\0"             # an enum value that is not in the shape
  refuses Flags, "\1\1\0\0\0\0"           # a byte too many
  refuses Gaps, "\1\0\0\0\1"              # an element without content is a zero
  discard fromBytes(chain(1000), parseShape(shapeOf(Tree1)), Tree1)
  refuses Tree1, chain(1001)
  let wide = Tree1(kids: newSeq[Tree1](1500))
  assert fromBytes(toBytes(wide), parseShape(shapeOf(Tree1)), Tree1).kids.len == 1500
  # as many numbers as there are bytes: copying them would leave this memory
  var claim = "\0\0\0\4"
  claim.add newString(64 * 1024 * 1024)
  refuses Longs, claim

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
