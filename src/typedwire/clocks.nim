## Whether the clocks of two programs agree. To be asked before they work together,
## and again while they do: a clock can be set at any time.
##
## This only judges. Setting a clock is the business of a time service.

import std/[times, monotimes]

const
  ClockCall* = "typedwire.clock"
    ## The computation every `serveCalls` offers, unless its `offer` does.
  Millisecond* = 1_000_000'i64

type
  ClockQuestion* = object
  ClockReading* = object
    wall*: int64               ## nanoseconds since 1970, by the clock that gets set
    steady*: int64             ## nanoseconds by one that nobody sets
  Clocks* = object
    ## What the clock here and the one of a peer are held to.
    limit*: int64              ## how far apart they may be, in nanoseconds
    known: bool
    here, there: int64         ## `wall - steady` when they were last found to agree

proc readClock*(): ClockReading =
  let now = getTime()
  result = ClockReading(wall: toUnix(now) * 1_000_000_000'i64 + int64(nanosecond(now)),
                        steady: getMonoTime().ticks)

func ms(ns: int64): string = $(ns div Millisecond) & " ms"

func sensible(r: ClockReading): bool =
  # Leaves room for the sums below.
  const most = high(int64) div 4
  r.wall >= 0 and r.wall < most and r.steady >= 0 and r.steady < most

func judge*(c: var Clocks; before, there, after: ClockReading): string =
  ## Why the two must not work together, "" if their clocks agree. `there` was read
  ## somewhen between `before` and `after`, so it is only known up to half of that
  ## time; what cannot be told for sure is no agreement.
  if not sensible(before) or not sensible(there) or not sensible(after) or after.steady < before.steady:
    return "there is a clock that tells no sensible time"
  let unsure = (after.steady - before.steady) div 2 + 1
  let offset = there.wall - before.wall - unsure
  let hereNow = after.wall - after.steady
  let thereNow = there.wall - there.steady
  let hereWas = if c.known: c.here else: before.wall - before.steady
  if abs(hereNow - hereWas) > c.limit:
    return "the clock here jumped by " & ms(hereNow - hereWas)
  if c.known and abs(thereNow - c.there) > c.limit:
    return "the clock of the peer jumped by " & ms(thereNow - c.there)
  if abs(offset) - unsure > c.limit:
    return "the clock of the peer is " & ms(abs(offset)) & (if offset > 0: " ahead" else: " behind") &
           ", more than the " & ms(c.limit) & " allowed"
  if abs(offset) + unsure > c.limit:
    return "cannot tell whether the clocks agree up to " & ms(c.limit) & ": the answer took " & ms(2 * unsure)
  c.known = true
  c.here = hereNow
  c.there = thereNow
  result = ""
