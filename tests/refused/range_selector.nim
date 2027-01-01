# expected: needs an enum or a bool as its selector
import "../../src/typedwire"
type T = object
  case n: range[0..3]
  of 0: a: int
  else: b: string
discard shapeOf(T)
