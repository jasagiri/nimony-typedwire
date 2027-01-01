# expected: in the object it inherits from is not supported
import "../../src/typedwire"
type
  Base = object of RootObj
    case on: bool
    of true: a: int
    of false: b: string
  T = object of Base
    c: int
discard shapeOf(T)
