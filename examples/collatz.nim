## What the spread example computes: how many steps n -> n/2 or 3n+1 takes to
## reach 1, and which start takes the most. Whole numbers only, so every machine
## has to give exactly the same answer.

const PerBlock* = 64          ## numbers per work item

type
  Range* = object
    first*, blocks*: int64    ## `blocks` times `PerBlock` numbers from `first` on, which is at least 1
  Longest* = object
    start*, steps*: int64     ## the smallest start with the most steps
    total*: int64             ## the steps of all numbers together
  Found* = object
    by*: string               ## what did the work
    longest*: Longest

const LastNumber* = 8_528_817_510'i64
  ## The way of the next one goes through a number that int64 cannot hold.

proc check*(x: Range) {.raises.} =
  ## To be called before a range from elsewhere is searched: the way from 0 or from
  ## a negative number never reaches 1, and whoever searches it never returns.
  if x.blocks < 0'i64 or x.blocks > 1_000_000'i64 or x.first < 1'i64 or
      x.first > LastNumber - x.blocks * PerBlock + 1'i64: raise ValueError

func add*(a: var Longest; b: Longest) =
  a.total += b.total
  if b.steps > a.steps or (b.steps == a.steps and b.start < a.start):
    a.start = b.start
    a.steps = b.steps

func nothing*(): Longest = Longest(start: 0, steps: -1, total: 0)

func search*(x: Range): Longest =
  result = nothing()
  for i in x.first ..< x.first + x.blocks * PerBlock:
    var n = uint64(i)
    var steps = 0'i64
    while n != 1'u64:
      n = if (n and 1'u64) != 0'u64: 3'u64 * n + 1'u64 else: n shr 1
      inc steps
    result.add Longest(start: i, steps: steps, total: steps)
