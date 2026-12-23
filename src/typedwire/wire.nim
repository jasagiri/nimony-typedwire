## Values as bytes: little endian on every machine, without padding, in the order
## of the shape. Reading follows the shape the value was WRITTEN with, field by
## field and by name, so it works across versions that `compare` accepts.
##
## The bytes are not trusted: a length beyond the data, an unknown enum value or
## nesting without end raises `ProtocolError`.

{.feature: "untyped".}

import shape

const MaxNesting = 1000

type
  Src* = object
    ## Where `load` reads.
    data*: string
    pos*: int
    depth: int

func fail() {.raises.} = raise ProtocolError

# -------------------------------------------------------------------- store --

func putBytes(d: var string; x: uint64; n: int) =
  var x = x
  for _ in 0 ..< n:
    d.add char(x and 0xFF'u64)
    x = x shr 8

func bitsOf(x: float64): uint64 =
  result = 0'u64
  var x = x
  copyMem(addr result, addr x, 8)

func bitsOf(x: float32): uint64 =
  var u = 0'u32
  var x = x
  copyMem(addr u, addr x, 4)
  result = uint64(u)

func unsignedOf(x: int64): uint64 =
  if x >= 0: uint64(x) else: not uint64(-(x + 1))

proc store*(d: var string; x: bool) = d.add(if x: '\1' else: '\0')
proc store*(d: var string; x: char) = d.add x
proc store*(d: var string; x: string) =
  putBytes d, uint64(x.len), 4
  d.add x
proc store*[T: SomeSignedInt](d: var string; x: T) = putBytes d, unsignedOf(int64(x)), sizeof(T)
proc store*[T: SomeUnsignedInt](d: var string; x: T) = putBytes d, uint64(x), sizeof(T)
proc store*[T: SomeFloat](d: var string; x: T) = putBytes d, bitsOf(x), sizeof(T)
proc store*[T: enum](d: var string; x: T) = putBytes d, unsignedOf(int64(ord(x))), 4

template isPlain(T: untyped): bool =
  ## In memory a `seq[T]` of these already is what is sent.
  defined(littleEndian) and (T is SomeInteger or T is SomeFloat)

proc store*[T](d: var string; x: seq[T]) =
  putBytes d, uint64(x.len), 4
  when isPlain(T):
    if x.len > 0:
      let old = d.len
      let size = x.len * sizeof(T)
      let p = beginStore(d, old + size, old)
      if p != nil:                       # else out of memory: `d` is the OOM marker
        copyMem(p, addr x[0], size)
        endStore(d)
  else:
    for it in x:
      let before = d.len
      store(d, it)
      if d.len == before: d.add '\0'    # so that a length never exceeds the data

proc store*[I, T](d: var string; x: array[I, T]) =
  for it in x: store(d, it)

proc store*[T: object | tuple](d: var string; x: T) =
  for name, f in fieldPairs(x): store(d, f)

# --------------------------------------------------------------------- load --

func getBytes(s: var Src; n: int): uint64 {.raises.} =
  if n > s.data.len - s.pos: fail()
  result = 0'u64
  for i in 0 ..< n:
    result = result or (uint64(ord(s.data[s.pos + i])) shl (8 * i))
  s.pos = s.pos + n

func signedOf(u: uint64; n: int): int64 =
  if n == 8:
    if (u shr 63) == 0'u64: int64(u) else: -int64(not u) - 1
  else:
    let v = int64(u)
    if (u shr (8 * n - 1)) == 0'u64: v else: v - (1'i64 shl (8 * n))

func getLen(s: var Src): int {.raises.} =
  let n = getBytes(s, 4)
  if n > uint64(s.data.len - s.pos): fail()
  result = int(n)

proc load*(s: var Src; sh: Shape; n: int; x: var bool) {.raises.} =
  let b = getBytes(s, 1)
  if b > 1'u64: fail()
  x = b == 1'u64
proc load*(s: var Src; sh: Shape; n: int; x: var char) {.raises.} = x = char(getBytes(s, 1))
proc load*(s: var Src; sh: Shape; n: int; x: var string) {.raises.} =
  let count = getLen(s)
  x = s.data.substr(s.pos, s.pos + count - 1)
  s.pos = s.pos + count
proc load*[T: SomeSignedInt](s: var Src; sh: Shape; n: int; x: var T) {.raises.} =
  x = T(signedOf(getBytes(s, sizeof(T)), sizeof(T)))
proc load*[T: SomeUnsignedInt](s: var Src; sh: Shape; n: int; x: var T) {.raises.} =
  x = T(getBytes(s, sizeof(T)))
proc load*(s: var Src; sh: Shape; n: int; x: var float64) {.raises.} =
  var u = getBytes(s, 8)
  copyMem(addr x, addr u, 8)
proc load*(s: var Src; sh: Shape; n: int; x: var float32) {.raises.} =
  var u = uint32(getBytes(s, 4))
  copyMem(addr x, addr u, 4)

proc load*[T: enum](s: var Src; sh: Shape; n: int; x: var T) {.raises.} =
  let o = signedOf(getBytes(s, 4), 4)
  for i in 0 ..< sh.nodes[n].ords.len:
    if sh.nodes[n].ords[i] == o:
      for v in items(T):
        if $v == sh.nodes[n].names[i]:
          x = v
          return
  fail()

proc load*[T](s: var Src; sh: Shape; n: int; x: var seq[T]) {.raises.} =
  let count = getLen(s)
  inc s.depth
  if s.depth > MaxNesting: fail()
  x = @[]
  when isPlain(T):
    if count > (s.data.len - s.pos) div sizeof(T): fail()
    if count > 0:
      x = newSeq[T](count)
      copyMem(addr x[0], readRawData(s.data, s.pos), count * sizeof(T))
      s.pos = s.pos + count * sizeof(T)
  else:
    for _ in 0 ..< count:
      var it = default(T)
      let before = s.pos
      load(s, sh, sh.nodes[n].kids[0], it)
      if s.pos == before and getBytes(s, 1) != 0'u64: fail()
      x.add it
  dec s.depth

proc load*[I, T](s: var Src; sh: Shape; n: int; x: var array[I, T]) {.raises.} =
  for i in low(x) .. high(x): load(s, sh, sh.nodes[n].kids[0], x[i])

proc load*[T: object | tuple](s: var Src; sh: Shape; n: int; x: var T) {.raises.} =
  for k in 0 ..< sh.nodes[n].kids.len:
    for name, f in fieldPairs(x):
      if sh.nodes[n].names[k] == name: load(s, sh, sh.nodes[n].kids[k], f)

# --------------------------------------------------------------- whole values --

proc toBytes*[T](x: T): string =
  result = ""
  store(result, x)

proc fromBytes*[T](bytes: string; theirs: Shape; t: typedesc[T]): T {.raises.} =
  ## Raises `BadOperation` when `compare(theirs, T)` says `Differs`, and
  ## `ProtocolError` when the bytes are not a value of that shape.
  if compare(theirs, T).kind == Differs: raise BadOperation
  result = default(T)
  var s = Src(data: bytes)
  load(s, theirs, theirs.root, result)
  if s.pos != bytes.len: fail()
