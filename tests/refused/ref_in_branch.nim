# expected: does not match constraint
import "../../src/typedwire"
type T = object
  case on: bool
  of true: a: ref int
  of false: b: string
discard shapeOf(T)
