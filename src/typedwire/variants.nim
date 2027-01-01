## The branches of an object with a `case`.
##
## `fieldPairs` follows the branch that a value has, so it shows one of them. This lists all:
## a variant is one way to choose a value for every selector. `kind: Kind` with three values
## makes three variants, and a `case` inside one branch counts once for each of its values.
##
## Only types are asked, by a plugin while the program is compiled; nothing looks into memory.

{.feature: "untyped".}

const NoName* = "`kind"
  ## What `fieldPairs` calls the selector of a `case` that has none of its own.

template variantCount*[T](t: typedesc[T]): int {.plugin: "deps/variants".}
  ## 0: the type has no `case`. Does not compile for a `case` whose selector is neither an
  ## enum nor a bool, and for one in the object that `T` inherits from.
template variantAt*[T](t: typedesc[T]; i: int): T {.plugin: "deps/variants".}
  ## A value of variant `i`, with the defaults of that branch.
template variantName*[T](t: typedesc[T]; i: int): string {.plugin: "deps/variants".}
  ## The branch that variant `i` has in the `case` without a name, "" if there is none.

type
  Pick* = object
    ## A selector and its value.
    name*, value*: string
    ord*: int64
    size*: int            ## bytes of the value when it is stored
  Picks* = seq[Pick]

func find*(picks: Picks; name: string): int =
  result = -1
  for i in 0 ..< picks.len:
    if picks[i].name == name: return i

proc candidates[T](x: T; branch: string): Picks =
  ## The fields that could be selectors.
  result = @[]
  for field, f in fieldPairs(x):       # it replaces the identifier, so not `name`, which Pick has
    when field == NoName: result.add Pick(name: field, value: branch, ord: int64(ord(f)), size: 4)
    elif typeof(f) is bool: result.add Pick(name: field, value: (if f: "true" else: "false"), ord: int64(ord(f)), size: 1)
    elif typeof(f) is enum: result.add Pick(name: field, value: $f, ord: int64(ord(f)), size: 4)

proc picksOf*[T](t: typedesc[T]): seq[Picks] =
  ## What is chosen in each variant; empty for a type without a `case`. A selector with a
  ## single value chooses nothing and is a field like any other.
  result = @[]
  when variantCount(T) > 0:
    var all: seq[Picks] = @[]
    for i in 0 ..< variantCount(T): all.add candidates(variantAt(T, i), variantName(T, i))
    for picks in all:
      var chosen: Picks = @[]
      for p in picks:
        var differs = p.name == NoName
        for other in all:
          let at = other.find(p.name)
          if at >= 0 and other[at].ord != p.ord: differs = true
        if differs: chosen.add p
      result.add chosen

proc usualPicks*[T](t: typedesc[T]; all: seq[Picks]): Picks =
  ## For each selector the value it gets when nobody says one: that of `default(T)`, or the
  ## first one where the default has another branch.
  result = @[]
  when variantCount(T) > 0:
    let x = default(T)
    var first = ""
    for p in all[0]:
      if p.name == NoName: first = p.value
    for p in candidates(x, first):
      for picks in all:
        if picks.find(p.name) >= 0:
          result.add p
          break
    for picks in all:
      for p in picks:
        if result.find(p.name) < 0: result.add p
