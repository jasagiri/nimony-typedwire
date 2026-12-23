## The C declaration of a Nim type, for code that runs on a GPU.
##
## Both sides of a buffer are declared by one type, so they cannot drift apart.
## The declaration ends in a check of the size: a compiler that lays the fields
## out differently rejects the kernel instead of reading the wrong bytes.
##
## Only what means the same on both sides is allowed: integers, floats, arrays
## and objects of these. A string or seq is a pointer into this program's memory,
## and OpenCL leaves the size of a `bool` open.

{.feature: "untyped".}

import shape

func number(n: ShapeNode): string =
  case n.kind
  of skFloat: (if n.size == 4: "float" else: "double")
  else:
    (if n.kind == skUInt: "u" else: "") &
      (case n.size
       of 1: "char"
       of 2: "short"
       of 4: "int"
       else: "long")

func declare(sh: Shape; n: int; name, path: string; res, why: var string) =
  ## Appends `TYPE name`.
  let node = sh.nodes[n]
  let place = if path.len == 0: "the value" else: path
  case node.kind
  of skInt, skUInt, skFloat:
    res.add number(node)
    res.add " "
    res.add name
  of skArray:
    declare(sh, node.kids[0], name & "[" & $node.size & "]", path & "[]", res, why)
  of skObject:
    if node.kids.len == 0 and why.len == 0: why = place & ": an object without fields"
    res.add "struct { "
    for i in 0 ..< node.kids.len:
      declare(sh, node.kids[i], node.names[i],
              (if path.len == 0: "" else: path & ".") & node.names[i], res, why)
      res.add "; "
    res.add "} "
    res.add name
  else:
    if why.len == 0:
      why = place & ": only numbers, arrays and objects can be passed"

proc clStruct*[T](t: typedesc[T]; name: string; why: var string): string {.raises.} =
  ## Empty, with the reason in `why`, if a `T` cannot be passed.
  why = ""
  result = "typedef "
  let sh = parseShape(shapeOf(T))
  declare(sh, sh.root, name, "", result, why)
  if why.len > 0: return ""
  result.add ";\ntypedef char " & name & "_has_another_size[sizeof(" & name & ") == " &
             $sizeof(T) & " ? 1 : -1];\n"
