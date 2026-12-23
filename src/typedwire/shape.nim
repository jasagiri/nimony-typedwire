## The structure of a type as text, and whether a value written with one
## structure can be read with another.
##
## `shapeOf(T)` depends on nothing but the structure: names, order and types of
## the fields, names and ordinals of the enum values. Two programs, or two
## generations of one, that get the same text store the type the same way
## (`typedwire/wire`). What a type means is not in it: a field that keeps its name
## and type but counts something else now needs another name.
##
## Supported: bool, char, integers, floats, string, enums without holes, seq,
## array, objects and tuples of these; an object may contain a seq of itself.
## Anything else (ref, ptr, proc, set, holey enums) does not compile.

{.feature: "untyped".}

import identity

type
  ShapeKind* = enum
    skInt, skUInt, skFloat, skBool, skChar, skString, skSeq, skArray, skObject, skEnum

  ShapeNode* = object
    kind*: ShapeKind
    size*: int            ## bytes of a number, length of an array
    kids*: seq[int]       ## element, or the fields
    names*: seq[string]   ## of the fields or enum values
    ords*: seq[int64]     ## of the enum values

  Shape* = object
    ## A parsed shape. `nodes[root]` describes the whole type.
    nodes*: seq[ShapeNode]
    root*: int

# ------------------------------------------------------------- type -> text --

func addName(s: var string; name: string) =
  s.add $name.len
  s.add ":"
  s.add name
  s.add "="

proc put(s: var string; open: var seq[TypeId]; t: typedesc[bool]) = s.add "b"
proc put(s: var string; open: var seq[TypeId]; t: typedesc[char]) = s.add "c"
proc put(s: var string; open: var seq[TypeId]; t: typedesc[string]) = s.add "s"
proc put[T: SomeSignedInt](s: var string; open: var seq[TypeId]; t: typedesc[T]) =
  s.add "i" & $sizeof(T)
proc put[T: SomeUnsignedInt](s: var string; open: var seq[TypeId]; t: typedesc[T]) =
  s.add "u" & $sizeof(T)
proc put[T: SomeFloat](s: var string; open: var seq[TypeId]; t: typedesc[T]) =
  s.add "f" & $sizeof(T)

proc put[T: enum](s: var string; open: var seq[TypeId]; t: typedesc[T]) =
  s.add "<"
  for v in items(T):
    addName s, $v
    s.add $ord(v)
    s.add ";"
  s.add ">"

proc put[T](s: var string; open: var seq[TypeId]; t: typedesc[seq[T]]) =
  s.add "["
  put(s, open, T)
  s.add "]"

proc put[I, T](s: var string; open: var seq[TypeId]; t: typedesc[array[I, T]]) =
  s.add "(" & $len(array[I, T]) & " "
  put(s, open, T)
  s.add ")"

proc put[T: object | tuple](s: var string; open: var seq[TypeId]; t: typedesc[T]) =
  let me = idOf(T)
  for i in 0 ..< open.len:
    if same(open[i], me):
      s.add "^" & $(open.len - i)       # so many objects up
      return
  open.add me
  s.add "{"
  let x = default(T)
  for name, f in fieldPairs(x):
    addName s, name
    put(s, open, typeof(f))
    s.add ";"
  s.add "}"
  open.shrink(open.len - 1)

proc shapeOf*[T](t: typedesc[T]): string =
  result = ""
  var open: seq[TypeId] = @[]
  put(result, open, T)

func fingerprint*(shape: string): uint64 =
  ## FNV-1a. For lookup and logs; `compare` decides what may be read.
  result = 0xcbf29ce484222325'u64
  for c in shape: result = (result xor uint64(ord(c))) * 0x100000001b3'u64

# ------------------------------------------------------------- text -> tree --

const
  MaxDepth = 64
  MaxShape* = 1 shl 20      ## bytes of shape text that are accepted from a peer

type
  Parser = object
    s: string
    pos: int
    open: seq[int]          ## objects around the current place

func fail() {.raises.} = raise ProtocolError

func eat(p: var Parser; c: char) {.raises.} =
  if p.pos >= p.s.len or p.s[p.pos] != c: fail()
  inc p.pos

func peek(p: Parser): char =
  if p.pos < p.s.len: p.s[p.pos] else: '\0'

func number(p: var Parser): int {.raises.} =
  result = 0
  let start = p.pos
  while p.peek in {'0'..'9'}:
    if p.pos - start >= 9: fail()
    result = result * 10 + (ord(p.peek) - ord('0'))
    inc p.pos
  if p.pos == start: fail()
  if p.pos - start > 1 and p.s[start] == '0': fail()     # one way to write a number

func signed(p: var Parser): int64 {.raises.} =
  if p.peek == '-':
    inc p.pos
    result = -int64(number(p))
    if result == 0'i64: fail()
  else:
    result = int64(number(p))

func name(p: var Parser): string {.raises.} =
  let n = number(p)
  eat p, ':'
  if n > p.s.len - p.pos: fail()
  result = p.s.substr(p.pos, p.pos + n - 1)
  p.pos = p.pos + n
  eat p, '='

func parse(p: var Parser; sh: var Shape; depth: int): int {.raises.} =
  if depth > MaxDepth: fail()
  let c = p.peek
  inc p.pos
  if c == '^':
    let up = number(p)
    if up < 1 or up > p.open.len: fail()
    return p.open[p.open.len - up]
  result = sh.nodes.len
  sh.nodes.add ShapeNode(kind: skBool)
  var node = ShapeNode(kind: skBool)
  case c
  of 'b': discard
  of 'c': node.kind = skChar
  of 's': node.kind = skString
  of 'i', 'u', 'f':
    node.kind = if c == 'i': skInt elif c == 'u': skUInt else: skFloat
    node.size = number(p)
    if node.size notin [1, 2, 4, 8]: fail()
  of '<':
    node.kind = skEnum
    while p.peek != '>':
      node.names.add name(p)
      node.ords.add signed(p)
      eat p, ';'
    eat p, '>'
  of '[':
    node.kind = skSeq
    node.kids.add parse(p, sh, depth + 1)
    eat p, ']'
  of '(':
    node.kind = skArray
    node.size = number(p)
    eat p, ' '
    node.kids.add parse(p, sh, depth + 1)
    eat p, ')'
  of '{':
    node.kind = skObject
    p.open.add result
    while p.peek != '}':
      let field = name(p)
      for other in node.names:
        if other == field: fail()
      node.names.add field
      node.kids.add parse(p, sh, depth + 1)
      eat p, ';'
    eat p, '}'
    p.open.shrink(p.open.len - 1)
  else: fail()
  sh.nodes[result] = node

func parseShape*(text: string): Shape {.raises.} =
  ## Raises `ProtocolError` for anything `shapeOf` does not produce.
  if text.len > MaxShape: fail()
  var p = Parser(s: text)
  result = Shape()
  result.root = parse(p, result, 0)
  if p.pos != text.len: fail()

# ------------------------------------------------------------------ compare --

type
  FitKind* = enum
    Same       ## the same structure
    Grown      ## fields or enum values were added since; the new fields get defaults
    Differs    ## something would be lost or misread

  Fit* = object
    kind*: FitKind
    why*: string           ## for `Grown` and `Differs`: the first reason, with its path

  Pair = object
    m: TypeId
    node: int

func say(f: var Fit; kind: FitKind; path, why: string) =
  if ord(kind) > ord(f.kind):
    f.kind = kind
    f.why = (if path.len > 0: path else: "the value") & ": " & why

func describe(n: ShapeNode): string =
  case n.kind
  of skInt: "int" & $(n.size * 8)
  of skUInt: "uint" & $(n.size * 8)
  of skFloat: "float" & $(n.size * 8)
  of skBool: "bool"
  of skChar: "char"
  of skString: "string"
  of skSeq: "seq"
  of skArray: "array of " & $n.size
  of skObject: "object"
  of skEnum: "enum"

func want(f: var Fit; n: ShapeNode; path: string; kind: ShapeKind; size = 0): bool =
  result = n.kind == kind and n.size == size
  if not result:
    say f, Differs, path, "was " & describe(n) & ", is " & describe(ShapeNode(kind: kind, size: size))

proc fit(f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; t: typedesc[bool]) =
  discard want(f, sh.nodes[n], path, skBool)
proc fit(f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; t: typedesc[char]) =
  discard want(f, sh.nodes[n], path, skChar)
proc fit(f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; t: typedesc[string]) =
  discard want(f, sh.nodes[n], path, skString)
proc fit[T: SomeSignedInt](f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; t: typedesc[T]) =
  discard want(f, sh.nodes[n], path, skInt, sizeof(T))
proc fit[T: SomeUnsignedInt](f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; t: typedesc[T]) =
  discard want(f, sh.nodes[n], path, skUInt, sizeof(T))
proc fit[T: SomeFloat](f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; t: typedesc[T]) =
  discard want(f, sh.nodes[n], path, skFloat, sizeof(T))

proc fit[T: enum](f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; t: typedesc[T]) =
  let node = sh.nodes[n]
  if not want(f, node, path, skEnum): return
  var here = 0
  for v in items(T): inc here
  for i in 0 ..< node.names.len:
    var found = false
    for v in items(T):
      if $v == node.names[i]:
        found = true
        if int64(ord(v)) != node.ords[i]: say f, Grown, path, "enum value `" & node.names[i] & "` was renumbered"
    if not found: say f, Differs, path, "enum value `" & node.names[i] & "` is gone"
  if here > node.names.len: say f, Grown, path, "the enum got new values"

proc fit[T](f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; t: typedesc[seq[T]]) =
  if want(f, sh.nodes[n], path, skSeq):
    fit(f, sh, sh.nodes[n].kids[0], path & "[]", open, T)

proc fit[I, T](f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; t: typedesc[array[I, T]]) =
  if want(f, sh.nodes[n], path, skArray, len(array[I, T])):
    fit(f, sh, sh.nodes[n].kids[0], path & "[]", open, T)

proc fit[T: object | tuple](f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; t: typedesc[T]) =
  let node = sh.nodes[n]
  if not want(f, node, path, skObject): return
  let me = Pair(m: idOf(T), node: n)
  for p in open:
    if same(p.m, me.m) and p.node == me.node: return
  open.add me
  let dot = if path.len > 0: path & "." else: ""
  var seen = 0
  let x = default(T)
  for name, v in fieldPairs(x):
    var at = -1
    for i in 0 ..< node.names.len:
      if node.names[i] == name: at = i
    if at < 0:
      say f, Grown, dot & name, "new field"
    else:
      if at != seen: say f, Grown, dot & name, "the field moved"
      inc seen
      fit(f, sh, node.kids[at], dot & name, open, typeof(v))
  for i in 0 ..< node.names.len:
    var found = false
    for name, v in fieldPairs(x):
      if node.names[i] == name: found = true
    if not found: say f, Differs, dot & node.names[i], "the field is gone"
  open.shrink(open.len - 1)

proc compare*[T](theirs: Shape; t: typedesc[T]): Fit =
  ## Can a value written with the shape `theirs` be read as a `T`?
  result = Fit(kind: Same)
  var open: seq[Pair] = @[]
  fit(result, theirs, theirs.root, "", open, T)
