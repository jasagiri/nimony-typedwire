# The C declarations for a GPU, on machines without one.
import std/[syncio, assertions]
import "../src/typedwire/clstruct"

{.feature: "untyped".}

type
  Vec = object
    x, y: float32
  All = object
    a: int8
    b: uint16
    c: int32
    d: uint64
    e: float64
    pos: Vec
    grid: array[2, array[3, int16]]
  Inner = object
    name: string
  Deep = object
    ok: int
    many: array[2, Inner]
  None = object

proc refused[T](t: typedesc[T]; why: string) {.raises.} =
  var got = ""
  assert clStruct(T, "X", got) == ""
  if got != why: quit "got: " & got & "\nexpected: " & why

proc main() {.raises.} =
  var why = "left over"
  assert clStruct(All, "In", why) ==
    "typedef struct { char a; ushort b; int c; ulong d; double e; struct { float x; float y; } pos; " &
    "short grid[2][3]; } In;\n" &
    "typedef char In_has_another_size[sizeof(In) == " & $sizeof(All) & " ? 1 : -1];\n"
  assert why == ""
  assert clStruct(float32, "F", why) == "typedef float F;\ntypedef char F_has_another_size[sizeof(F) == 4 ? 1 : -1];\n"
  refused string, "the value: only numbers, arrays and objects can be passed"
  refused bool, "the value: only numbers, arrays and objects can be passed"
  refused Deep, "many[].name: only numbers, arrays and objects can be passed"
  refused None, "the value: an object without fields"

try: main()
except ErrorCode as e: quit "raised " & $e
echo "clstruct ok"
