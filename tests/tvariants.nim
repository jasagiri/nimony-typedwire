# Objects with a `case`: every branch is described, sent and read, also by another version.
import std/[syncio, assertions]
import "../src/typedwire" / [shape, wire, slots, clstruct]

{.feature: "untyped".}

type
  Kind = enum circle, square, line
  KindMore = enum dot, circle, square, line       # a value more, and renumbered
  KindLess = enum circle, square
  Fig = object
    name: string
    case kind: Kind
    of circle: r: int = 5                         # not zero: no other branch may see it
    of square:
      w: string
      case filled: bool
      of true: color: seq[int]
      of false: discard
    of line: discard
    last: int8
  FigMore = object
    name: string
    case kind: KindMore
    of dot: size: float
    of circle:
      r: int
      unit: string = "cm"
    of square:
      w: string
      case filled: bool
      of true: color: seq[int]
      of false: discard
    of line: discard
    last: int8
  FigLess = object
    name: string
    case kind: KindLess
    of circle: r: int
    of square:
      w: string
      case filled: bool
      of true: color: seq[int]
      of false: discard
    last: int8
  FigType = object
    name: string
    case kind: Kind
    of circle: r: string
    of square:
      w: string
      case filled: bool
      of true: color: seq[int]
      of false: discard
    of line: discard
    last: int8
  Tagged = object                                 # a field where others have a selector
    kind: Kind
    name: string
  Cased = object
    case kind: Kind
    of circle: r: int = 3
    else: discard
    name: string

  Val = object
    case
    of Num: n: int
    of Text: s: string
    of Nothing: discard
  Word = object
    case
    of Num: n: int
    of Text: s: string
    of Nothing: discard
    of Pair:
      a: int
      b: seq[Word]
  Opt[T] = object
    case
    of Some: val: T
    of None: discard

  Tree = object
    kids: seq[Tree]                               # what follows decides how to read it
    case leaf: bool
    of true: v: int
    of false: label: string

  Lone = object
    case
    of Only: x: int
  Plain = object
    x: int

func show(f: Fig): string =
  result = f.name & " "
  case f.kind
  of circle: result.add "circle " & $f.r
  of square:
    result.add "square " & f.w
    case f.filled
    of true: result.add " " & $f.color.len & " colors"
    of false: result.add " empty"
  of line: result.add "line"
  result.add " " & $f.last

func show(f: FigMore): string =
  result = f.name & " "
  case f.kind
  of dot: result.add "dot"
  of circle: result.add "circle " & $f.r & f.unit
  of square:
    result.add "square " & f.w
    case f.filled
    of true: result.add " " & $f.color.len & " colors"
    of false: result.add " empty"
  of line: result.add "line"
  result.add " " & $f.last

func show(v: Word): string =
  case v
  of Num(n): "num " & $n
  of Text(s): "text " & s
  of Nothing(): "nothing"
  of Pair(a, b): "pair " & $a & " " & $b.len

func show(t: Tree): string =
  result = "("
  for k in t.kids: result.add show(k)
  case t.leaf
  of true: result.add $t.v
  of false: result.add t.label
  result.add ")"

proc expect(got, want: string) =
  if got != want: quit "got:      " & got & "|expected: " & want

proc fit[A, B](a: typedesc[A]; b: typedesc[B]): string {.raises.} =
  let f = compare(parseShape(shapeOf(A)), B)
  result = $f.kind & " " & f.why

proc over[A, B](x: A; b: typedesc[B]): B {.raises.} =
  result = fromBytes(toBytes(x), parseShape(shapeOf(A)), B)

proc rejects(text: string) =
  try: discard parseShape(text)
  except ErrorCode as e:
    assert e == ProtocolError
    return
  quit "accepted the shape " & text

proc cut[T](x: T) {.raises.} =
  # every prefix, and every byte replaced, is a value or an error, never a crash
  let sh = parseShape(shapeOf(T))
  let good = toBytes(x)
  assert toBytes(fromBytes(good, sh, T)) == good
  for n in 0 ..< good.len:
    var ok = false
    try: discard fromBytes(good.substr(0, n - 1), sh, T)
    except ErrorCode as e: ok = e == ProtocolError
    assert ok, "a value cut to " & $n & " bytes was accepted"
  for n in 0 ..< good.len:
    for c in 0 .. 255:
      var bad = good
      bad[n] = char(c)
      try:
        let y = fromBytes(bad, sh, T)
        assert toBytes(y) == bad, "a second way to write a value"
      except ErrorCode as e: assert e == ProtocolError

proc deep(n: int): Tree =
  result = Tree(leaf: true, v: n)
  for i in 1 ..< n: result = Tree(kids: @[result], leaf: false, label: "")

proc newer(old: Fig): FigMore =
  case old.kind
  of circle: FigMore(name: old.name, kind: circle, r: old.r * 10, unit: "mm", last: old.last)
  of square, line: FigMore(name: old.name, kind: dot, last: old.last)

proc older(new: FigMore): Fig =
  ## Back to the version before: the `case` does not compile until the new branch has an answer.
  case new.kind
  of dot: Fig(name: new.name & " (was a dot)", kind: line, last: new.last)
  of circle: Fig(name: new.name, kind: circle, r: new.r div 10, last: new.last)
  of square, line: Fig(name: new.name, kind: line, last: new.last)

proc up(place: var Slot): string {.raises.} = show(current(place, newer).v)
proc down(place: var Slot): string {.raises.} = show(current(place, older).v)

proc main() {.raises.} =
  # the format; it must not change by accident
  expect shapeOf(Fig), "?{4:name=s;4:kind=!6:circle=0;1:r=i8;4:last=i1;}" &
    "{4:name=@;4:kind=!6:square=1;1:w=s;6:filled=!b0;4:last=@;}" &
    "{4:name=@;4:kind=!6:square=1;1:w=@;6:filled=!b1;5:color=[i8];4:last=@;}" &
    "{4:name=@;4:kind=!4:line=2;4:last=@;}."
  expect shapeOf(Word), "?{5:`kind=!3:Num=0;1:n=i8;}{5:`kind=!4:Text=1;1:s=s;}{5:`kind=!7:Nothing=2;}" &
    "{5:`kind=!4:Pair=3;1:a=i8;1:b=[^1];}."
  expect shapeOf(Plain), "{1:x=i8;}"
  assert toBytes(Word.Num(n: 2)).len == 12 and toBytes(Tree(leaf: true, v: 1)).len == 13

  # the same type
  let figs = [Fig(name: "a", kind: circle, r: 7, last: 1), Fig(name: "b", kind: square, w: "x", filled: true, color: @[1, 2], last: 2),
              Fig(name: "c", kind: square, w: "y", filled: false, last: 3), Fig(name: "d", kind: line, last: 4)]
  let shown = ["a circle 7 1", "b square x 2 colors 2", "c square y empty 3", "d line 4"]
  expect fit(Fig, Fig), "Same "
  expect fit(Word, Word), "Same "
  expect fit(Tree, Tree), "Same "
  expect fit(Opt[int], Opt[int]), "Same "
  for i in 0 ..< figs.len:
    expect show(over(figs[i], Fig)), shown[i]
    cut figs[i]
  let words = [Word.Num(n: 1), Word.Text(s: "t"), Word.Nothing(), Word.Pair(a: 2, b: @[Word.Num(n: 3), Word.Nothing()])]
  let wordsShown = ["num 1", "text t", "nothing", "pair 2 2"]
  for i in 0 ..< words.len:
    expect show(over(words[i], Word)), wordsShown[i]
    cut words[i]
  let t = Tree(kids: @[Tree(leaf: true, v: 1), Tree(kids: @[Tree(leaf: true, v: 2)], leaf: false, label: "l")], leaf: false, label: "top")
  expect show(over(t, Tree)), "((1)((2)l)top)"
  cut t
  let big = deep(1000)
  assert toBytes(over(big, Tree)) == toBytes(big)
  var refused = false
  try: discard over(deep(1001), Tree)
  except ErrorCode as e: refused = e == ProtocolError
  assert refused
  assert over(Lone.Only(x: 4), Lone) is Lone

  # a version with more
  expect fit(Fig, FigMore), "Grown kind: enum value `circle` was renumbered"
  expect fit(Val, Word), "Grown the value: the `case` got new branches"
  let moreShown = ["a circle 7cm 1", "b square x 2 colors 2", "c square y empty 3", "d line 4"]
  for i in 0 ..< figs.len: expect show(over(figs[i], FigMore)), moreShown[i]
  expect show(over(Val.Text(s: "v"), Word)), "text v"
  expect show(over(Val.Nothing(), Word)), "nothing"

  # and one with less: refused before a value is sent, whatever branch it has
  expect fit(FigMore, Fig), "Differs kind: branch `dot` is gone"
  expect fit(Fig, FigLess), "Differs kind: branch `line` is gone"
  expect fit(Word, Val), "Differs the value: branch `Pair` is gone"
  expect fit(Fig, FigType), "Differs r: was int64, is string"
  refused = false
  try: discard over(Word.Num(n: 1), Val)
  except ErrorCode as e: refused = e == BadOperation
  assert refused

  # a field becomes a selector, and back
  expect fit(Tagged, Cased), "Grown r: new field"
  expect fit(Tagged, Fig), "Grown name: the field moved"
  let c = over(Tagged(kind: circle, name: "n"), Cased)
  assert c.kind == circle and c.name == "n" and c.r == 3
  let l = over(Tagged(kind: line, name: "m"), Cased)
  assert l.kind == line and l.name == "m"
  expect show(over(Tagged(kind: line, name: "m"), Fig)), "m line 0"
  expect fit(Cased, Tagged), "Differs r: the field is gone"
  expect fit(Plain, Lone), "Grown `kind: new field"
  assert toBytes(over(Plain(x: 9), Lone)) == toBytes(Lone.Only(x: 9))

  # a conversion of one's own, in both directions
  var place = Slot()
  put place, figs[0]
  expect up(place), "a circle 70mm 1"
  expect down(place), "a circle 7 1"
  put place, FigMore(name: "p", kind: dot, size: 1.0, last: 9)
  expect down(place), "p (was a dot) line 9"

  # a GPU gets no branches
  var why = ""
  assert clStruct(Opt[int], "O", why).len == 0 and why.len > 0

  # shapes that no type has
  for s in ["?", "?.", "?{}", "?{}{}.", "?{1:a=b;}{1:a=@;}.", "?{1:a=!b0;}{1:a=!b0;}.", "?{1:a=!b2;}.", "{1:a=!b0;}",
            "{1:a=@;}", "?{1:a=@;}.", "?{1:a=!b0;}{1:a=@;}.", "?{1:a=b;}{1:a=!b0;}.", "?{1:k=!b0;1:a=b;}{1:k=!b1;1:a=b;}.",
            "?{1:k=!b0;}{1:k=!1:x=1;}.", "?{1:k=!1:x=1;}{1:k=!1:y=1;}.", "?{1:k=!1:x=1;}{1:k=!1:x=2;}.",
            "?{1:k=!1:x=1;}{1:k=!1:y=2;}", "?{1:a=b;1:k=!b0;}{1:k=!b1;1:a=@;}.", "!b0", "@"]: rejects s
  discard parseShape("?{1:k=!1:x=1;}{1:k=!1:y=2;}.")
  echo "variants ok"
try: main()
except ErrorCode as e: quit "raised " & $e
