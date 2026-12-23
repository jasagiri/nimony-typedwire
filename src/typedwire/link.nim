## A connection between two programs that agree on types before the first value.
##
## Both ends call `openLink` with what they send and what they expect. Each shows
## the shape of what it sends; each decides whether it can read the other's, and
## tells. Either both can go on or both know why not, and no value was sent.
##
## No encryption and no authentication: open the streams with TLS, or run it over
## a tunnel, wherever others can reach the port.

{.feature: "untyped".}

import std/streamio
import shape, wire

export shape, wire

const
  Hello = "TWR1"
  MaxReason = 4096

type
  Link*[Out, In, Old] = object
    ## Sends `Out`, receives `In`. `Old` is what the peer really sends when a
    ## `migrate` was given, else it is `In`. Move-only, like its streams.
    r: Reader
    w: Writer
    theirs: Shape
    fit: Fit
    viaOld: bool
    migrate: proc (old: Old): In {.nimcall.}
    refusal: string
    maxFrame: int

func fit*[Out, In, Old](k: Link[Out, In, Old]): Fit = k.fit
  ## What the peer sends, compared with `In` (or `Old`, see `migrates`).
func migrates*[Out, In, Old](k: Link[Out, In, Old]): bool = k.viaOld
func refusal*[Out, In, Old](k: Link[Out, In, Old]): string = k.refusal
  ## Empty when both ends can go on, else why not. `send` and `recv` raise
  ## `BadOperation` then.

proc need(r: var Reader; n: int): bool {.passive, raises.} =
  ## False when the data ends before its first byte; an end in the middle raises.
  while r.buffered < n:
    if fill(r) == 0:
      if r.buffered == 0: return false
      raise ProtocolError
  result = true

proc take(r: var Reader; n: int): string {.raises.} =
  ## `n` bytes that `need` has seen.
  if n < 0 or n > r.buffered: raise ProtocolError
  result = newStringOfCap(n)
  for i in 0 ..< n: result.add peek(r)[i]
  consume r, n

proc getFrame(r: var Reader; max: int; dest: var string): bool {.passive, raises.} =
  if not need(r, 4): return false
  let head = take(r, 4)
  var n = 0
  for i in 0 .. 3: n = n or (ord(head[i]) shl (8 * i))
  if n > max: raise ProtocolError
  if n == 0:
    dest = ""
  else:
    if not need(r, n): raise ProtocolError
    dest = take(r, n)
  result = true

proc putFrame(w: var Writer; bytes: string) {.passive, raises.} =
  var head = ""
  for i in 0 .. 3: head.add char((bytes.len shr (8 * i)) and 0xFF)
  write w, head
  write w, bytes
  flush w

proc shakeShapes(r: var Reader; w: var Writer; mine: string): string {.passive, raises.} =
  putFrame w, Hello & mine
  result = ""
  if not getFrame(r, MaxShape, result): raise ProtocolError
  if result.len < Hello.len or result.substr(0, Hello.len - 1) != Hello: raise ProtocolError
  result = result.substr(Hello.len)

proc shakeVerdict(r: var Reader; w: var Writer; mine: string): string {.passive, raises.} =
  putFrame w, mine
  var theirs = ""
  if not getFrame(r, MaxReason, theirs): raise ProtocolError
  result = ""
  if mine.len > 0: result.add "cannot read what the peer sends: " & mine
  if theirs.len > 0:
    if result.len > 0: result.add "; "
    result.add "the peer cannot read what we send: " & theirs

func short(s: string): string =
  if s.len <= MaxReason: s else: s.substr(0, MaxReason - 1)

proc openLink*[Out, In, Old](r: sink Reader; w: sink Writer;
                             migrate: proc (old: Old): In {.nimcall.};
                             maxFrame = 16 * 1024 * 1024): Link[Out, In, Old] {.passive, raises.} =
  ## Like the one below, but a peer that still sends `Old` is served too: its
  ## values go through `migrate`. The compiler checks that `migrate` makes an
  ## `In` of an `Old`.
  var rr = r
  var ww = w
  let shown = shakeShapes(rr, ww, shapeOf(Out))
  let theirs = parseShape(shown)
  var f = compare(theirs, In)
  var viaOld = false
  if f.kind == Differs:
    let g = compare(theirs, Old)
    if g.kind != Differs:
      f = g
      viaOld = true
  let refusal = shakeVerdict(rr, ww, if f.kind == Differs: short(f.why) else: "")
  result = Link[Out, In, Old](r: rr, w: ww, theirs: theirs, fit: f, viaOld: viaOld,
                              migrate: migrate, refusal: refusal, maxFrame: maxFrame)

proc unchanged[T](x: T): T {.nimcall.} = x

proc openLink*[Out, In](r: sink Reader; w: sink Writer;
                        maxFrame = 16 * 1024 * 1024): Link[Out, In, In] {.passive, raises.} =
  ## Exchange shapes and verdicts. Raises `ProtocolError` when the peer does not
  ## speak this protocol; types that do not fit are no error but a `refusal`.
  result = openLink[Out, In, In](r, w, unchanged[In], maxFrame)

proc send*[Out, In, Old](k: var Link[Out, In, Old]; x: Out) {.passive, raises.} =
  if k.refusal.len > 0: raise BadOperation
  let bytes = toBytes(x)
  if bytes.len > k.maxFrame: raise ValueError
  putFrame k.w, bytes

proc recv*[Out, In, Old](k: var Link[Out, In, Old]; dest: var In): bool {.passive, raises.} =
  ## False when the peer has closed; `dest` is then untouched.
  if k.refusal.len > 0: raise BadOperation
  var bytes = ""
  if not getFrame(k.r, k.maxFrame, bytes): return false
  if k.viaOld:
    let f = k.migrate
    dest = f(fromBytes(bytes, k.theirs, Old))
  else:
    dest = fromBytes(bytes, k.theirs, In)
  result = true

proc close*[Out, In, Old](k: var Link[Out, In, Old]) {.passive, raises.} =
  close k.w
