# The format itself, byte by byte: it is what programs of different versions agree
# on, so it must not change by accident. A round trip cannot notice that.
import std/[syncio, assertions]
import "../src/typedwire" / [shape, wire]

{.feature: "untyped".}

type
  Sign = enum minus = -2, almost = -1, zero = 0, plus = 1
  Leaf = object
    back: seq[Tree]
  Tree = object
    i1: int8
    i2: int16
    i4: int32
    i8: int64
    u1: uint8
    u2: uint16
    u4: uint32
    u8: uint64
    f4: float32
    f8: float64
    ok: bool
    ch: char
    s: string
    e: Sign
    a: array[2, int16]
    t: (bool, uint8)
    plain: seq[uint16]
    leaves: seq[Leaf]
  Mode = enum idle, walk
  ModeMore = enum idle, walk, run
  Two = object
    a, b: int
  Moved = object
    b, a: int
  Grid = object
    g: array[2, int]
  GridNarrow = object
    g: array[2, int32]
  GridLong = object
    g: array[3, int]

const TreeShape =
  "{2:i1=i1;2:i2=i2;2:i4=i4;2:i8=i8;2:u1=u1;2:u2=u2;2:u4=u4;2:u8=u8;2:f4=f4;2:f8=f8;2:ok=b;2:ch=c;1:s=s;" &
  "1:e=<5:minus=-2;6:almost=-1;4:zero=0;4:plus=1;>;1:a=(2 i2);1:t={6:Field0=b;6:Field1=u1;};5:plain=[u2];" &
  "6:leaves=[{4:back=[^2];}];}"

func hex(s: string): string =
  const Digits = "0123456789abcdef"
  result = ""
  for c in s:
    result.add Digits[ord(c) shr 4]
    result.add Digits[ord(c) and 15]

proc expect(got, want: string) =
  if got != want: quit "got:      " & got & "\nexpected: " & want

proc accepts(text: string): bool =
  try:
    discard parseShape(text)
    result = true
  except ErrorCode as e:
    assert e == ProtocolError
    result = false

proc nested(open, close: string; n: int): string =
  result = ""
  for _ in 0 ..< n: result.add open
  result.add "b"
  for _ in 0 ..< n: result.add close

proc fit[A, B](a: typedesc[A]; b: typedesc[B]): string {.raises.} =
  let f = compare(parseShape(shapeOf(A)), B)
  result = $f.kind & " " & f.why

proc main() {.raises.} =
  expect shapeOf(Tree), TreeShape
  let x = Tree(i1: -2, i2: -300, i4: -70000, i8: -5000000000, u1: 200'u8, u2: 0x1234'u16, u4: 0x89ABCDEF'u32,
               u8: 0x8123456789ABCDEF'u64, f4: -1.5'f32, f8: 0.1, ok: true, ch: 'A', s: "hi", e: minus,
               a: [-1'i16, 258'i16], t: (true, 7'u8), plain: @[1'u16, 0x0203'u16],
               leaves: @[Leaf(back: @[Tree(e: plus)]), Leaf()])
  let zeros = "00" & "0000" & "00000000" & "0000000000000000"
  let inner = zeros & zeros & "00000000" & "0000000000000000" & "00" & "00" & "00000000" & "01000000" &
              "00000000" & "0000" & "00000000" & "00000000"
  let bytes = toBytes(x)
  expect hex(bytes),
    "fe" & "d4fe" & "90eefeff" & "000efad5feffffff" & "c8" & "3412" & "efcdab89" & "efcdab8967452381" &
    "0000c0bf" & "9a9999999999b93f" & "01" & "41" & "020000006869" & "feffffff" & "ffff0201" & "0107" &
    "0200000001000302" & "02000000" & "01000000" & inner & "00000000"
  let y = fromBytes(bytes, parseShape(TreeShape), Tree)
  assert y.i1 == -2 and y.i2 == -300 and y.i4 == -70000 and y.i8 == -5000000000 and y.u1 == 200'u8
  assert y.u2 == 0x1234'u16 and y.u4 == 0x89ABCDEF'u32 and y.u8 == 0x8123456789ABCDEF'u64
  assert y.f4 == -1.5'f32 and y.f8 == 0.1 and y.ch == 'A' and y.e == minus and y.a[1] == 258'i16
  assert y.plain[1] == 0x0203'u16 and y.leaves[0].back[0].e == plus and y.leaves.len == 2
  assert toBytes(y) == bytes

  assert toBytes(@[0x61626364'i32, 0x65666768'i32, 0x696A6B6C'i32, 0x6D6E6F70'i32]) ==
    "\4\0\0\0dcbahgfelkjiponm"

  # FNV-1a, from its published test vectors
  assert fingerprint("") == 0xcbf29ce484222325'u64
  assert fingerprint("foobar") == 0x85944171f73967e8'u64

  expect fit(Mode, ModeMore), "Grown the value: the enum got new values"
  expect fit(Two, Moved), "Grown b: the field moved"
  expect fit(Two, Two), "Same "
  expect fit(Grid, GridNarrow), "Differs g[]: was int64, is int32"
  expect fit(Grid, GridLong), "Differs g: was array of 2, is array of 3"

  # the limits, exactly
  assert accepts(nested("[", "]", 64)) and not accepts(nested("[", "]", 65))
  assert accepts(nested("(1 ", ")", 64)) and not accepts(nested("(1 ", ")", 65))
  assert accepts(nested("{1:a=", ";}", 64)) and not accepts(nested("{1:a=", ";}", 65))
  assert accepts("(999999999 b)") and not accepts("(1000000000 b)")
  for extra in 0 .. 1:
    let long = MaxShape - "<1048565:=0;>".len + extra
    var name = newStringOfCap(long)
    for _ in 0 ..< long: name.add 'n'
    let text = "<" & $long & ":" & name & "=0;>"
    assert text.len == MaxShape + extra
    assert accepts(text) == (extra == 0)

try: main()
except ErrorCode as e: quit "raised " & $e
echo "format ok"
