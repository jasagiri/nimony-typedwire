# On a machine with a GPU, C backend only: typed data there and back.
import std/[syncio, assertions]
import "../src/typedwire/device"
import "../src/typedwire/clstruct"

{.feature: "untyped".}

type
  Vec = object
    x, y: float32
  Body = object               # gaps in three places
    tag: int8
    id: int64
    small: uint16
    pos, speed: Vec
    hist: array[3, int16]
    grid: array[2, array[3, int32]]
  Moved = object
    id: int64
    pos: Vec
    sum: int32
    tag: int8
    corner: int32
  Bad = object
    id: int
    name: string
  Flag = object
    on: bool

proc problemOf(d: var Device; what: int): string {.raises.} =
  try:
    case what
    of 0: close prepare[Bad, Moved](d, "")
    of 1: close prepare[Body, Flag](d, "")
    else: close prepare[Body, Moved](d, "void each(global const In *x, global Out *y) { y->nope = 1; }")
    result = ""
  except ErrorCode as e:
    assert e == BadOperation
    result = d.problem

proc main() {.raises.} =
  var why = ""
  assert clStruct(Vec, "V", why) ==
    "typedef struct { float x; float y; } V;\ntypedef char V_has_another_size[sizeof(V) == 8 ? 1 : -1];\n"
  var d = openDevice()
  echo "device: ", d.name
  let k = prepare[Body, Moved](d, """
    void each(global const In *x, global Out *y) {
      y->id = -x->id; y->tag = x->tag;
      y->pos.x = x->pos.x + x->speed.x; y->pos.y = x->pos.y + x->speed.y;
      y->sum = x->hist[0] + x->hist[1] + x->hist[2] + x->small;
      y->corner = x->grid[1][2];
    }""")
  var bodies: seq[Body] = @[]
  for i in 0 ..< 10000:
    bodies.add Body(tag: int8(i mod 100 - 50), id: int64(i) * 5000000000'i64, small: uint16(i),
                    pos: Vec(x: float32(i), y: 0.5'f32), speed: Vec(x: 0.25'f32, y: -1.0'f32),
                    hist: [int16(-1), int16(i mod 7), int16(3)],
                    grid: [[1'i32, 2'i32, 3'i32], [4'i32, 5'i32, int32(i)]])
  let moved = run(d, k, bodies)
  assert moved.len == bodies.len
  for i in 0 ..< moved.len:
    let m = moved[i]
    assert m.id == -int64(i) * 5000000000'i64 and m.tag == int8(i mod 100 - 50)
    assert m.pos.x == float32(i) + 0.25'f32 and m.pos.y == -0.5'f32
    assert m.sum == int32(i) + int32(i mod 7) + 2'i32
    assert m.corner == int32(i)
  assert run(d, k, newSeq[Body](0)).len == 0
  close k
  assert problemOf(d, 0) == "the input cannot be passed: name: only numbers, arrays and objects can be passed"
  assert problemOf(d, 1) == "the output cannot be passed: on: only numbers, arrays and objects can be passed"
  let p = problemOf(d, 2)
  assert p.len > 30, p
  close d

try: main()
except ErrorCode as e:
  if e == NameNotFound: quit "no GPU found", 0
  quit "raised " & $e
echo "device ok"
