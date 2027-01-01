## convert: how fast values become bytes and back, without a connection.
## Prints nanoseconds per element and megabytes per second.
import std/[syncio, monotimes]
import "../src/typedwire"

{.feature: "untyped".}

type
  Vec = object
    x, y: float32
  Row = object
    id: int
    name: string
    at: Vec
  Text = object
    s: string
  Numbers = object
    xs: seq[int64]
  Vecs = object
    xs: seq[Vec]
  Rows = object
    xs: seq[Row]
  Kind = enum circle, square, label
  Figure = object
    case kind: Kind
    of circle: r: float32
    of square: w, h: float32
    of label: text: string
  Figures = object
    xs: seq[Figure]

proc time[T](what: string; n: int; x: T) {.raises.} =
  let t0 = getMonoTime().ticks
  let bytes = toBytes(x)
  let t1 = getMonoTime().ticks
  let back = fromBytes(bytes, parseShape(shapeOf(T)), T)
  let t2 = getMonoTime().ticks
  if toBytes(back) != bytes: quit "wrong"
  echo what, " ", n, " elements, ", bytes.len, " bytes: out ", int(t1 - t0) div n, " ns ",
       bytes.len * 1000 div int(t1 - t0), " MB/s, in ", int(t2 - t1) div n, " ns ",
       bytes.len * 1000 div int(t2 - t1), " MB/s"

proc main() {.raises.} =
  const n = 1000000
  var t = Text(s: "")
  for i in 0 ..< 16 * n: t.s.add char(i and 0x7F)
  time "string", 16 * n, t
  var a = Numbers()
  for i in 0 ..< n: a.xs.add int64(i)
  time "seq[int64]", n, a
  var b = Vecs()
  for i in 0 ..< n: b.xs.add Vec(x: float32(i), y: 1.0'f32)
  time "seq[Vec]", n, b
  var c = Rows()
  for i in 0 ..< n: c.xs.add Row(id: i, name: "row" & $i, at: Vec(x: 1.0'f32, y: 2.0'f32))
  time "seq[Row]", n, c
  var d = Figures()
  for i in 0 ..< n:
    if i mod 2 == 0: d.xs.add Figure(kind: circle, r: float32(i))
    else: d.xs.add Figure(kind: square, w: 1.0'f32, h: 2.0'f32)
  time "seq[Figure]", n, d
  let t0 = getMonoTime().ticks
  var sum = 0
  for i in 0 ..< 100000: sum += shapeOf(Rows).len
  echo "shapeOf(Rows): ", int(getMonoTime().ticks - t0) div 100000, " ns (", sum div 100000, " chars)"

try: main()
except ErrorCode as e: quit "raised " & $e
