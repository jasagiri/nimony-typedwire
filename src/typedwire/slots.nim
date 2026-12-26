## State that outlives the code that made it: a place for ONE value whose type may
## be another one in the next version of the program.
##
## A reload of running code (nifexec) refuses a type that changed, as values of it
## may be anywhere. So a version of the state gets a type of its own, and only a
## `Slot` stays in the global variable:
##
##   type State = StateV2                       # was StateV1
##   var slot: Slot
##   proc step() =
##     let s = current(slot, upgrade)           # upgrade: proc (old: StateV1): StateV2
##     inc s.v.ticks
##
## The first `current` of the new version turns the value into the new type, all
## later ones find it done. The value itself never leaves the program.
##
## A value of the very type that `upgrade` takes always goes through `upgrade`, also
## when it could be read as the new type without it.
##
## What somebody writes to a box after its value was turned into another type would be
## lost. So nothing is converted while anybody else still has the box: take it anew in
## every step and do not keep it. A `Slot` has no lock: guard it like any other global.

{.feature: "untyped".}

import shape, wire

type
  AnyBox = ref object of RootObj
    shape: string
    pack: proc (b: AnyBox): string {.nimcall.}   ## of the version that made the box
  Box*[T] = ref object of AnyBox
    v*: T

  Slot* = object
    box: nil AnyBox
    moved: int

func isHeld(s: Slot): bool =
  ## Somebody other than the slot has the box.
  # The cast is for the count of a ref, which nimony puts first and has no routine for:
  # 0 stands for one owner. tests/tslot.nim fails if that changes.
  result = s.box != nil and cast[ptr int](s.box)[] != 0

proc packed[T](b: AnyBox): string {.nimcall.} = toBytes(Box[T](b).v)

func isEmpty*(s: Slot): bool = s.box == nil
func migrations*(s: Slot): int = s.moved
  ## How often the value was turned into another type.

proc boxed[T](x: sink T): Box[T] = Box[T](v: x, shape: shapeOf(T), pack: packed[T])

proc put*[T](s: var Slot; x: sink T) = s.box = boxed(x)

proc become[T](s: var Slot; x: sink T): Box[T] =
  result = boxed(x)
  s.box = result
  inc s.moved

proc current*[T, Old](s: var Slot; migrate: proc (old: Old): T {.nimcall.}): Box[T] {.raises.} =
  ## The state as a `T`. An `Old` goes through `migrate`. A value of any other version
  ## is read as a `T` if it fits, else as an `Old` that goes through `migrate`. Raises
  ## `BadOperation` if it is neither, if the slot is empty, or if the value has to be
  ## turned into a `T` while somebody else has its box; the slot is unchanged then.
  let held = isHeld(s)
  let box = s.box
  if box == nil: raise BadOperation
  if box of Box[T]: return Box[T](box)
  if held: raise BadOperation
  if box of Box[Old]: return become(s, migrate(Box[Old](box).v))
  let theirs = parseShape(box.shape)
  let f = box.pack
  let bytes = f(box)
  if compare(theirs, T).kind != Differs:
    result = become(s, fromBytes(bytes, theirs, T))
  else:
    result = become(s, migrate(fromBytes(bytes, theirs, Old)))

proc unchanged[T](x: T): T {.nimcall.} = x

proc current*[T](s: var Slot; t: typedesc[T]): Box[T] {.raises.} =
  result = current[T, T](s, unchanged[T])

# ------------------------------------------------- to another process and back --

proc save*(s: Slot): string {.raises.} =
  ## The value with its shape, for a file or a successor process.
  let box = s.box
  if box == nil: raise BadOperation
  let f = box.pack
  result = toBytes((box.shape, f(box)))

proc restore*[T, Old](s: var Slot; saved: string; migrate: proc (old: Old): T {.nimcall.}) {.raises.} =
  ## The counterpart, in a program that may be another version. Same rules and
  ## errors as `current`; also `ProtocolError` when `saved` is damaged.
  let form = parseShape(shapeOf((string, string)))
  let (shape, bytes) = fromBytes(saved, form, (string, string))
  let theirs = parseShape(shape)
  if compare(theirs, T).kind != Differs: put s, fromBytes(bytes, theirs, T)
  else: put s, migrate(fromBytes(bytes, theirs, Old))
