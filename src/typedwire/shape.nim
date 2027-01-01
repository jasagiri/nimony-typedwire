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
## array, objects and tuples of these; an object may contain a seq of itself. An
## object may have a `case`, with an enum or a bool as its selector or with none.
## Anything else (ref, ptr, proc, set, holey enums) does not compile.

{.feature: "untyped".}

import identity, variants

type
  ShapeKind* = enum
    skInt, skUInt, skFloat, skBool, skChar, skString, skSeq, skArray, skObject, skEnum,
    skVariants            ## an object with a `case`: `kids` are its variants, each an object
    skChoice              ## the selector in a variant: `names` and `ords` hold its one value

  ShapeNode* = object
    kind*: ShapeKind
    size*: int            ## bytes of a number or a choice, length of an array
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

proc putVariants[T](s: var string; open: var seq[TypeId]; t: typedesc[T]) =
  ## Every variant with all of its fields, in the order in which a value stores them. What
  ## an earlier variant described is not repeated.
  let picks = picksOf(T)
  var known: seq[string] = @[]
  s.add "?"
  for i in 0 ..< variantCount(T):
    let x = variantAt(T, i)
    s.add "{"
    for name, f in fieldPairs(x):
      addName s, name
      let at = picks[i].find(name)
      if at >= 0:
        s.add "!"
        if picks[i][at].size == 1: s.add "b"
        else: addName s, picks[i][at].value
        s.add $picks[i][at].ord
      elif contains(known, name): s.add "@"
      else:
        when name != NoName: put(s, open, typeof(f))
        known.add name
      s.add ";"
    s.add "}"
  s.add "."

proc put[T: object | tuple](s: var string; open: var seq[TypeId]; t: typedesc[T]) =
  let me = idOf(T)
  for i in 0 ..< open.len:
    if same(open[i], me):
      s.add "^" & $(open.len - i)       # so many objects up
      return
  open.add me
  when variantCount(T) > 0: putVariants(s, open, T)
  else:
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
  MaxVariants = 1024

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

func parse(p: var Parser; sh: var Shape; depth: int): int {.raises.}

func choice(p: var Parser; sh: var Shape): int {.raises.} =
  var node = ShapeNode(kind: skChoice)
  if p.peek == 'b':
    inc p.pos
    node.size = 1
    let o = number(p)
    if o > 1: fail()
    node.names.add(if o == 1: "true" else: "false")
    node.ords.add int64(o)
  else:
    node.size = 4
    node.names.add name(p)
    node.ords.add signed(p)
  result = sh.nodes.len
  sh.nodes.add node

func apart(sh: Shape; a, b: int): bool =
  ## A reader goes through the fields of two variants side by side: the first difference
  ## has to be the value of a selector, as only that tells it which one it reads.
  result = false
  for k in 0 ..< min(sh.nodes[a].kids.len, sh.nodes[b].kids.len):
    let x = sh.nodes[a].kids[k]
    let y = sh.nodes[b].kids[k]
    if sh.nodes[a].names[k] != sh.nodes[b].names[k]: return false
    if x == y: continue
    if sh.nodes[x].kind != skChoice or sh.nodes[y].kind != skChoice or sh.nodes[x].size != sh.nodes[y].size: return false
    let sameName = sh.nodes[x].names[0] == sh.nodes[y].names[0]
    let sameOrd = sh.nodes[x].ords[0] == sh.nodes[y].ords[0]
    if sameName and sameOrd: continue
    return not sameName and not sameOrd

func parseVariants(p: var Parser; sh: var Shape; depth: int): seq[int] {.raises.} =
  result = @[]
  var known: seq[string] = @[]
  var kids: seq[int] = @[]
  while p.peek == '{':
    if result.len == MaxVariants: fail()
    inc p.pos
    var node = ShapeNode(kind: skObject)
    while p.peek != '}':
      let field = name(p)
      for other in node.names:
        if other == field: fail()
      var at = -1
      for i in 0 ..< known.len:
        if known[i] == field: at = i
      var kid = -1
      case p.peek
      of '!':
        inc p.pos
        kid = choice(p, sh)
        if at >= 0 and sh.nodes[kids[at]].kind != skChoice: fail()
      of '@':
        inc p.pos
        if at < 0 or sh.nodes[kids[at]].kind == skChoice: fail()
        kid = kids[at]
      else:
        if at >= 0: fail()
        kid = parse(p, sh, depth + 1)
      if at < 0:
        known.add field
        kids.add kid
      node.names.add field
      node.kids.add kid
      eat p, ';'
    eat p, '}'
    let me = sh.nodes.len
    sh.nodes.add node
    for other in result:
      if not apart(sh, other, me): fail()
    result.add me
  eat p, '.'
  if result.len == 0: fail()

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
  of '?':
    node.kind = skVariants
    p.open.add result
    node.kids = parseVariants(p, sh, depth)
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
    Grown      ## fields, enum values or branches were added since; the new fields get defaults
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
  of skVariants: "object with a `case`"
  of skChoice: "the selector of a `case`"

func want(f: var Fit; n: ShapeNode; path: string; kind: ShapeKind; size = 0): bool =
  result = n.kind == kind and n.size == size
  if not result:
    say f, Differs, path, "was " & describe(n) & ", is " & describe(ShapeNode(kind: kind, size: size))

proc fit(f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; t: typedesc[bool]) =
  if sh.nodes[n].kind != skChoice or sh.nodes[n].size != 1: discard want(f, sh.nodes[n], path, skBool)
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
  let chosen = node.kind == skChoice and node.size == 4
  if not chosen and not want(f, node, path, skEnum): return
  var here = 0
  for v in items(T): inc here
  for i in 0 ..< node.names.len:
    var found = false
    for v in items(T):
      if $v == node.names[i]:
        found = true
        if int64(ord(v)) != node.ords[i]: say f, Grown, path, "enum value `" & node.names[i] & "` was renumbered"
    if not found: say f, Differs, path, "enum value `" & node.names[i] & "` is gone"
  if here > node.names.len and not chosen: say f, Grown, path, "the enum got new values"

proc fit[T](f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; t: typedesc[seq[T]]) =
  if want(f, sh.nodes[n], path, skSeq):
    fit(f, sh, sh.nodes[n].kids[0], path & "[]", open, T)

proc fit[I, T](f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; t: typedesc[array[I, T]]) =
  if want(f, sh.nodes[n], path, skArray, len(array[I, T])):
    fit(f, sh, sh.nodes[n].kids[0], path & "[]", open, T)

proc fitFields[T](f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; x: T; picks: Picks) =
  ## The fields of an object, or of one variant on either side.
  let node = sh.nodes[n]
  let dot = if path.len > 0: path & "." else: ""
  var seen = 0
  for name, v in fieldPairs(x):
    var at = -1
    for i in 0 ..< node.names.len:
      if node.names[i] == name: at = i
    if at < 0:
      say f, Grown, dot & name, "new field"
    else:
      if at != seen: say f, Grown, dot & name, "the field moved"
      inc seen
      let kid = node.kids[at]
      let pick = picks.find(name)
      if pick >= 0 and sh.nodes[kid].kind == skChoice:
        # the names of the values are equal, or this would not be the variant
        if picks[pick].size != sh.nodes[kid].size: say f, Differs, dot & name, "the selector has another type"
        elif picks[pick].ord != sh.nodes[kid].ords[0]:
          say f, Grown, dot & name, "enum value `" & picks[pick].value & "` was renumbered"
      else:
        when name == NoName: say f, Differs, dot & name, "was " & describe(sh.nodes[kid]) & ", is a `case`"
        else: fit(f, sh, kid, dot & name, open, typeof(v))
  for i in 0 ..< node.names.len:
    var found = false
    for name, v in fieldPairs(x):
      if node.names[i] == name: found = true
    if not found: say f, Differs, dot & node.names[i], "the field is gone"

func leadsTo*(sh: Shape; n: int; picks, usual: Picks): bool =
  ## May a value of the object or variant `n` be read as the variant with these picks? A
  ## selector that the writer does not have gets its usual value.
  result = true
  for p in picks:
    var value = usual[usual.find(p.name)].value
    for i in 0 ..< sh.nodes[n].names.len:
      if sh.nodes[n].names[i] == p.name:
        let kid = sh.nodes[n].kids[i]
        # a field that was no selector decides only when a value is read
        value = if sh.nodes[kid].kind == skChoice: sh.nodes[kid].names[0] else: p.value
    if value != p.value: return false

proc fitVariants[T](f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; t: typedesc[T]) =
  let all = picksOf(T)
  let usual = usualPicks(T, all)
  var reached = newSeq[bool](all.len)
  let theirs = if sh.nodes[n].kind == skVariants: sh.nodes[n].kids else: @[n]
  for w in theirs:
    var any = false
    for i in 0 ..< all.len:
      if leadsTo(sh, w, all[i], usual):
        any = true
        reached[i] = true
        fitFields(f, sh, w, path, open, variantAt(T, i), all[i])
    if not any:
      var gone = "a branch"
      var place = path
      for k in 0 ..< sh.nodes[w].kids.len:
        let kid = sh.nodes[w].kids[k]
        if sh.nodes[kid].kind == skChoice:
          var known = usual.find(sh.nodes[w].names[k]) < 0
          for picks in all:
            let at = picks.find(sh.nodes[w].names[k])
            if at >= 0 and picks[at].value == sh.nodes[kid].names[0]: known = true
          if not known:
            gone = "branch `" & sh.nodes[kid].names[0] & "`"
            if sh.nodes[w].names[k] != NoName: place = (if path.len > 0: path & "." else: "") & sh.nodes[w].names[k]
      say f, Differs, place, gone & " is gone"
  for i in 0 ..< all.len:
    if not reached[i]:
      say f, Grown, path, "the `case` got new branches"
      break

proc fit[T: object | tuple](f: var Fit; sh: Shape; n: int; path: string; open: var seq[Pair]; t: typedesc[T]) =
  let kind = sh.nodes[n].kind
  if kind != skVariants and not want(f, sh.nodes[n], path, skObject): return
  let me = Pair(m: idOf(T), node: n)
  for p in open:
    if same(p.m, me.m) and p.node == me.node: return
  open.add me
  when variantCount(T) > 0: fitVariants(f, sh, n, path, open, T)
  else:
    let x = default(T)
    if kind == skObject: fitFields(f, sh, n, path, open, x, default(Picks))
    else:
      for w in sh.nodes[n].kids: fitFields(f, sh, w, path, open, x, default(Picks))
  open.shrink(open.len - 1)

proc compare*[T](theirs: Shape; t: typedesc[T]): Fit =
  ## Can a value written with the shape `theirs` be read as a `T`?
  result = Fit(kind: Same)
  var open: seq[Pair] = @[]
  fit(result, theirs, theirs.root, "", open, T)
