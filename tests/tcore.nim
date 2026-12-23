import std/[syncio, assertions]
import "../src/typedwire" / [shape, wire]

{.feature: "untyped".}

type
  Mode = enum idle, walk, run
  Mode2 = enum run2, idle2
  Vec = object
    x, y: float32
  Job = object
    id: int
    name: string
    mode: Mode
    pos: seq[Vec]
    kids: seq[Job]
    a: array[3, uint8]
    t: (int16, bool)
  Empty = object

proc back[T](x: T): T {.raises.} = fromBytes(toBytes(x), parseShape(shapeOf(T)), T)

proc main() {.raises.} =
  echo shapeOf(Job)
  let j = Job(id: -5, name: "a\0b", mode: run, pos: @[Vec(x: 1.5'f32, y: -2.0'f32)],
              kids: @[Job(id: high(int), kids: @[Job(id: low(int))])], a: [1'u8, 2'u8, 255'u8],
              t: (-300'i16, true))
  let k = back(j)
  assert k.id == -5 and k.name == "a\0b" and k.mode == run and k.pos.len == 1
  assert k.pos[0].x == 1.5'f32 and k.pos[0].y == -2.0'f32
  assert k.kids[0].id == high(int) and k.kids[0].kids[0].id == low(int)
  assert k.a[2] == 255'u8 and k.t[0] == -300'i16 and k.t[1]
  assert back(@[Empty(), Empty()]).len == 2
  assert back(-1'i8) == -1'i8 and back(-128'i8) == -128'i8 and back(127'i8) == 127'i8
  assert back(high(uint64)) == high(uint64) and back(0.1) == 0.1
  assert compare(parseShape(shapeOf(Job)), Job).kind == Same
  echo "core ok"
try: main()
except ErrorCode as e: quit "raised " & $e
