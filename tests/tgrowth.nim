# Which side has to go first, for every kind of change on either side of a call.
import std/syncio
import "../src/typedwire/growth"

{.feature: "untyped".}

type
  Ask1 = object
    n: int
  Ask2 = object
    n: int
    unit: string
  AskOther = object
    n: string
  Answer1 = object
    sum: int
  Answer2 = object
    sum: int
    by: string
  AnswerMoved = object            # another order of fields is no obstacle
    by: string
    sum: int

proc expect[A0, B0, A1, B1](a0: typedesc[A0]; b0: typedesc[B0]; a1: typedesc[A1]; b1: typedesc[B1];
                            order: Order; why: string) {.raises.} =
  let g = growth(A0, B0, A1, B1)
  if g.order != order or g.why != why:
    quit "got: " & $g.order & " \"" & g.why & "\"\nexpected: " & $order & " \"" & why & "\""

proc main() {.raises.} =
  expect Ask1, Answer1, Ask1, Answer1, AnyOrder, ""
  expect Ask1, Answer2, Ask1, AnswerMoved, AnyOrder, ""
  # a field more in the question: whoever reads it has to know it first
  expect Ask1, Answer1, Ask2, Answer1, ServersFirst,
    "an old server cannot read the question of a new caller: unit: the field is gone"
  expect Ask2, Answer1, Ask1, Answer1, ClientsFirst,
    "a new server cannot read the question of an old caller: unit: the field is gone"
  # in the answer it is the caller that reads
  expect Ask1, Answer1, Ask1, Answer2, ClientsFirst,
    "an old caller cannot read the answer of a new server: by: the field is gone"
  expect Ask1, Answer2, Ask1, Answer1, ServersFirst,
    "a new caller cannot read the answer of an old server: by: the field is gone"
  # each is fine alone, but they ask for opposite orders
  expect Ask1, Answer1, Ask2, Answer2, SideBySide,
    "an old caller cannot read the answer of a new server: by: the field is gone; " &
    "an old server cannot read the question of a new caller: unit: the field is gone"
  expect Ask2, Answer1, Ask1, Answer2, ClientsFirst,
    "a new server cannot read the question of an old caller: unit: the field is gone"
  expect Ask1, Answer1, AskOther, Answer1, SideBySide,
    "a new server cannot read the question of an old caller: n: was int64, is string; " &
    "an old server cannot read the question of a new caller: n: was string, is int64"

try: main()
except ErrorCode as e: quit "raised " & $e
echo "growth ok"
