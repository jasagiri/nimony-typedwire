## What the fuzzer calls, built as a library (see tests/fuzz.sh). Each target takes
## bytes that a peer could have sent and says what is wrong with how they were
## handled, or nothing.
import std/[streamio, threadpool, atomics]
import "../../src/typedwire" / [shape, wire, slots, calls]

{.feature: "untyped".}
{.feature: "assumeSync".}

type
  Mode = enum idle, walk, run
  Vec = object
    x, y: float32
  Empty = object
  Value = object
    id: int
    small: int8
    flag: bool
    mode: Mode
    name: string
    xs: seq[int32]
    pos: seq[Vec]
    none: seq[Empty]
    pair: array[2, uint16]
    kids: seq[Value]
    arms: seq[Arm]
  Arm = object
    name: string
    case mode: Mode
    of idle: n: int = 5
    of walk:
      s: string
      case on: bool
      of true: back: seq[Arm]
      of false: discard
    of run: word: Word
  Word = object
    case
    of Num: x: int
    of Text: t: string
    of Nothing: discard
  Old = object
    id: int

# -------------------------------------------------------------------- shape --

proc text(sh: Shape; n: int; open: var seq[int]; res: var string) =
  ## The one way to write a shape.
  for i in 0 ..< open.len:
    if open[i] == n:
      res.add "^" & $(open.len - i)
      return
  let node = sh.nodes[n]
  case node.kind
  of skBool: res.add "b"
  of skChar: res.add "c"
  of skString: res.add "s"
  of skInt: res.add "i" & $node.size
  of skUInt: res.add "u" & $node.size
  of skFloat: res.add "f" & $node.size
  of skEnum:
    res.add "<"
    for i in 0 ..< node.names.len:
      res.add $node.names[i].len & ":" & node.names[i] & "=" & $node.ords[i] & ";"
    res.add ">"
  of skSeq:
    res.add "["
    text(sh, node.kids[0], open, res)
    res.add "]"
  of skArray:
    res.add "(" & $node.size & " "
    text(sh, node.kids[0], open, res)
    res.add ")"
  of skObject:
    res.add "{"
    open.add n
    for i in 0 ..< node.kids.len:
      res.add $node.names[i].len & ":" & node.names[i] & "="
      text(sh, node.kids[i], open, res)
      res.add ";"
    open.shrink(open.len - 1)
    res.add "}"
  of skVariants:
    res.add "?"
    open.add n
    var known: seq[int] = @[]
    for w in node.kids:
      res.add "{"
      for i in 0 ..< sh.nodes[w].kids.len:
        let kid = sh.nodes[w].kids[i]
        res.add $sh.nodes[w].names[i].len & ":" & sh.nodes[w].names[i] & "="
        if sh.nodes[kid].kind != skChoice and contains(known, kid): res.add "@"
        else: text(sh, kid, open, res)
        known.add kid
        res.add ";"
      res.add "}"
    open.shrink(open.len - 1)
    res.add "."
  of skChoice:
    res.add "!"
    if node.size == 1: res.add "b"
    else: res.add $node.names[0].len & ":" & node.names[0] & "="
    res.add $node.ords[0]

proc fuzzShape(input: string): string =
  result = ""
  try:
    let sh = parseShape(input)
    var open: seq[int] = @[]
    var again = ""
    text(sh, sh.root, open, again)
    if again != input: result = "accepted a second way to write a shape"
  except ErrorCode as e:
    if e != ProtocolError: result = "raised " & $e

# -------------------------------------------------------------------- value --

proc fuzzValue(input: string): string =
  result = ""
  try:
    let x = fromBytes(input, parseShape(shapeOf(Value)), Value)
    if toBytes(x) != input: result = "accepted a second way to write a value"
  except ErrorCode as e:
    if e != ProtocolError: result = "raised " & $e

# --------------------------------------------------------------------- peer --

proc fuzzPeer(input: string): string =
  ## A length byte pair, a shape of that length, and a value.
  result = ""
  if input.len < 2: return
  let n = min(ord(input[0]) + 256 * ord(input[1]), input.len - 2)
  try:
    let sh = parseShape(input.substr(2, n + 1))
    let fit = compare(sh, Value)
    if fit.kind != Same and fit.why.len == 0: return "no reason for " & $fit.kind
    let x = fromBytes(input.substr(n + 2), sh, Value)
    if fit.kind == Differs: return "read a value that differs"
    let bytes = toBytes(x)
    if toBytes(fromBytes(bytes, parseShape(shapeOf(Value)), Value)) != bytes:
      result = "what was read is not a value"
  except ErrorCode as e:
    if e != ProtocolError and e != BadOperation: result = "raised " & $e

# -------------------------------------------------------------------- saved --

proc upgrade(old: Old): Value = Value(id: old.id)

proc fuzzSaved(input: string): string =
  result = ""
  var place = Slot()
  put place, Value(id: 77, name: "before")
  try:
    restore place, input, upgrade
  except ErrorCode as e:
    if e != ProtocolError and e != BadOperation: return "raised " & $e
    try:
      if current(place, Value).v.name != "before": result = "lost the state"
    except ErrorCode as e2: result = "lost the state: " & $e2

# ------------------------------------------------------------------- stream --

proc total(x: Value): Old {.nimcall, raises.} = Old(id: x.xs.len)
proc offer(c: var Call) {.nimcall.} =
  if c.name == "total": c.answer(1, total)

var left = 0
var outcome = ""

proc serve(r: sink Reader; w: sink Writer) {.passive.} =
  try: serveCalls(r, w, offer, 1 shl 16)
  except ErrorCode as e:
    if e != ProtocolError and e != BadOperation: outcome = "raised " & $e
  discard atomicFetchSub(left, 1)

proc send(w: sink Writer; bytes: string) {.passive.} =
  try:
    var ww = w
    write ww, bytes
    close ww
  except ErrorCode: discard "the server gave up before the end, as it may"
  discard atomicFetchSub(left, 1)

proc drain(r: sink Reader) {.passive.} =
  try:
    var rr = r
    discard readAll(rr)
  except ErrorCode as e: outcome = "the answers broke off: " & $e
  discard atomicFetchSub(left, 1)

proc fuzzStream(input: string): string =
  outcome = ""
  left = 3
  try:
    var (r1, w1) = pipe()
    var (r2, w2) = pipe()
    submit(delay(serve(r1, w2)))
    submit(delay(send(w1, "\4\0\0\0TWC1" & input)))
    submit(delay(drain(r2)))
  except ErrorCode as e: return "no pipe: " & $e
  while atomicLoad(left, moAcquire) > 0:
    if not poolHelp(): discard reactorPoll(1)
  result = outcome

# -------------------------------------------------------------------- entry --

proc example(which: int): string =
  ## A valid input for each target, to start from.
  let v = Value(id: -3, small: -1, flag: true, mode: run, name: "abc", xs: @[1'i32, -2'i32],
                pos: @[Vec(x: 1.5'f32, y: 0.0'f32)], none: @[Empty()], pair: [1'u16, 2'u16],
                kids: @[Value(id: 4)],
                arms: @[Arm(name: "i", mode: idle, n: 1), Arm(name: "r", mode: run, word: Word.Text(t: "w")),
                        Arm(name: "w", mode: walk, s: "s", on: true, back: @[Arm(mode: run, word: Word.Nothing())])])
  let shape = shapeOf(Value)
  case which
  of 0: result = shape
  of 1: result = toBytes(v)
  of 2: result = char(shape.len and 0xFF) & "" & char(shape.len shr 8) & shape & toBytes(v)
  of 3:
    var place = Slot()
    put place, v
    result = try: save(place) except ErrorCode: ""
  else:
    result = ""

proc nimMain() {.importc: "NimMain".}
proc twStart() {.exportc: "tw_start".} = nimMain()
  ## Runs the top-level code of this library. The program has a `NimMain` too.

proc copyOut(s: string; dest: ptr UncheckedArray[char]; cap: cint): cint =
  let n = min(s.len, int(cap))
  for i in 0 ..< n: dest[i] = s[i]
  result = cint(n)

proc twFuzz(which: cint; data: ptr UncheckedArray[char]; len: cint;
            reason: ptr UncheckedArray[char]; cap: cint): cint {.exportc: "tw_fuzz".} =
  var input = newStringOfCap(int(len))
  for i in 0 ..< int(len): input.add data[i]
  let r =
    case int(which)
    of 0: fuzzShape(input)
    of 1: fuzzValue(input)
    of 2: fuzzPeer(input)
    of 3: fuzzSaved(input)
    else: fuzzStream(input)
  result = copyOut(r, reason, cap)

proc twExample(which: cint; dest: ptr UncheckedArray[char]; cap: cint): cint {.exportc: "tw_example".} =
  result = copyOut(example(int(which)), dest, cap)
