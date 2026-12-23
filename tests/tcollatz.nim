## A range that would never end is refused before it is searched.
import std/syncio
import "../examples/collatz"

{.feature: "untyped".}

proc refused(x: Range): bool =
  result = false
  try: check x
  except ErrorCode as e: result = e == ValueError

proc expect(ok: bool; what: string) =
  if not ok: quit "FAILURE: " & what

expect refused(Range(first: 0, blocks: 1)), "0 never reaches 1"
expect refused(Range(first: -5, blocks: 1)), "nor does a negative number"
expect refused(Range(first: 1, blocks: -1)), "a negative count"
expect refused(Range(first: 1, blocks: 1_000_001)), "too much at once"
expect refused(Range(first: high(int64), blocks: 1)), "the end does not fit"
expect refused(Range(first: LastNumber - 62, blocks: 1)), "one past the last number"
expect not refused(Range(first: LastNumber - 63, blocks: 1)), "up to the last number"
expect not refused(Range(first: 1, blocks: 1_000_000)), "the largest range"
echo "collatz ok"
