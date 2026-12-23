## Which type is it, at run time. (Without the `untyped` feature: it would become
## part of the proc type.)

type
  TypeId* = object
    ## One value per type of the program.
    p: proc () {.nimcall.}

proc marker[T]() {.nimcall.} = discard

proc idOf*[T](t: typedesc[T]): TypeId = TypeId(p: marker[T])

func same*(a, b: TypeId): bool = a.p == b.p
