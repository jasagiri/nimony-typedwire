## Values as bytes: little endian on every machine, without padding, in the order
## of the shape. Reading follows the shape the value was WRITTEN with, field by
## field and by name, so it works across versions that `compare` accepts.
##
## The bytes are not trusted: a length beyond the data, an unknown enum value or
## nesting without end raises `ProtocolError`.

{.feature: "untyped".}

import shape, variants, identity

const MaxNesting = 1000

type
  Known = object
    ## What does not change from one value of a type with a `case` to the next.
    id: TypeId
    all: seq[Picks]
    usual: Picks
    became: seq[int]        ## node of the shape -> variant, -1: not known, or the value decides
  Src* = object
    ## Where `load` reads.
    data*: string
    pos*: int
    depth: int
    known: seq[Known]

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
  for name, f in fieldPairs(x):
    when name == NoName: putBytes d, uint64(ord(f)), 4
    else: store(d, f)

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

proc pass(s: var Src; sh: Shape; n: int) {.raises.}

proc through(s: var Src; sh: Shape; n: int; toTheEnd: bool): int {.raises.} =
  ## Reads on until it is known which variant this is, and returns that.
  var left = sh.nodes[n].kids
  var k = 0
  while left.len > 1 or (toTheEnd and k < sh.nodes[left[0]].kids.len):
    # parseShape made sure that they go on alike up to a selector
    let first = sh.nodes[left[0]].kids[k]
    if sh.nodes[first].kind != skChoice: pass(s, sh, first)
    else:
      let size = sh.nodes[first].size
      let u = getBytes(s, size)
      let o = if size == 1: int64(u) else: signedOf(u, size)
      var next: seq[int] = @[]
      for w in left:
        if sh.nodes[sh.nodes[w].kids[k]].ords[0] == o: next.add w
      if next.len == 0: fail()
      left = next
    inc k
  result = left[0]

proc pass(s: var Src; sh: Shape; n: int) {.raises.} =
  ## Goes past a value without making one. What it lets through, `load` still judges.
  let node = sh.nodes[n]
  case node.kind
  of skBool, skChar: discard getBytes(s, 1)
  of skInt, skUInt, skFloat, skChoice: discard getBytes(s, node.size)
  of skEnum: discard getBytes(s, 4)
  of skString:
    let count = getLen(s)
    s.pos = s.pos + count
  of skArray:
    for _ in 0 ..< node.size: pass(s, sh, node.kids[0])
  of skSeq:
    let count = getLen(s)
    inc s.depth
    if s.depth > MaxNesting: fail()
    for _ in 0 ..< count:
      let before = s.pos
      pass(s, sh, node.kids[0])
      if s.pos == before: discard getBytes(s, 1)
    dec s.depth
  of skObject:
    for kid in node.kids: pass(s, sh, kid)
  of skVariants: discard through(s, sh, n, toTheEnd = true)

proc knownOf[T](s: var Src; sh: Shape; t: typedesc[T]): int =
  let id = idOf(T)
  for i in 0 ..< s.known.len:
    if same(s.known[i].id, id): return i
  result = s.known.len
  let all = picksOf(T)
  var became: seq[int] = @[]
  for _ in 0 ..< sh.nodes.len: became.add -1
  s.known.add Known(id: id, all: all, usual: usualPicks(T, all), became: became)

proc choose(s: var Src; sh: Shape; w, known: int): int {.raises.} =
  ## Which variant the value of the object or variant `w` becomes. `s` stays where it is.
  result = s.known[known].became[w]
  if result >= 0: return
  let all = s.known[known].all
  let usual = s.known[known].usual
  var said: Picks = @[]           # by fields that are no selector in the program that wrote them
  let start = s.pos
  var last = -1
  for k in 0 ..< sh.nodes[w].kids.len:
    if sh.nodes[sh.nodes[w].kids[k]].kind in {skEnum, skBool} and usual.find(sh.nodes[w].names[k]) >= 0: last = k
  for k in 0 .. last:
    let kid = sh.nodes[w].kids[k]
    if sh.nodes[kid].kind in {skEnum, skBool} and usual.find(sh.nodes[w].names[k]) >= 0:
      var value = ""
      if sh.nodes[kid].kind == skBool: value = if getBytes(s, 1) == 1'u64: "true" else: "false"
      else:
        let o = signedOf(getBytes(s, 4), 4)
        for i in 0 ..< sh.nodes[kid].ords.len:
          if sh.nodes[kid].ords[i] == o: value = sh.nodes[kid].names[i]
      said.add Pick(name: sh.nodes[w].names[k], value: value)
    else: pass(s, sh, kid)
  s.pos = start
  for i in 0 ..< all.len:
    var fits = leadsTo(sh, w, all[i], usual)
    for p in said:
      let at = all[i].find(p.name)
      if at >= 0 and all[i][at].value != p.value: fits = false
    if fits:
      if last < 0: s.known[known].became[w] = i
      return i
  fail()

proc loadFields[T](s: var Src; sh: Shape; w: int; x: var T; known: int) {.raises.} =
  for k in 0 ..< sh.nodes[w].kids.len:
    let kid = sh.nodes[w].kids[k]
    for name, f in fieldPairs(x):
      if sh.nodes[w].names[k] == name:
        when name == NoName: pass(s, sh, kid)
        elif typeof(f) is enum or typeof(f) is bool:
          if known >= 0 and s.known[known].usual.find(name) >= 0:
            # the branch came with its value; the selector must not be assigned on its own
            var v = f
            load(s, sh, kid, v)
            if v != f: fail()
          else: load(s, sh, kid, f)
        else: load(s, sh, kid, f)

proc load*[T: object | tuple](s: var Src; sh: Shape; n: int; x: var T) {.raises.} =
  var w = n
  if sh.nodes[n].kind == skVariants:
    let start = s.pos
    w = through(s, sh, n, toTheEnd = false)
    s.pos = start
  when variantCount(T) > 0:
    let known = knownOf(s, sh, T)
    x = variantAt(T, choose(s, sh, w, known))
    loadFields(s, sh, w, x, known)
  else: loadFields(s, sh, w, x, -1)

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
