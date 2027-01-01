## Plugin behind `typedwire/variants`: what `fieldPairs` cannot tell, as it follows the one
## branch that a value has.
##
## A variant is one way to choose a value for every selector, so a branch with a `case` of
## its own counts once for each of the inner values. They are numbered in the order of the
## selectors and their values. 0 variants: the type has no `case`.

import plugins

const
  MaxVariants = 1024
  NoName = "`kind"                 ## what the compiler calls a selector without a name

type
  Choice = object
    selector, value: NifCursor     ## the field, and a value of its type
  Variant = seq[Choice]
  Reader = object
    defs: NifCursor
    missing: seq[SymId]            ## declarations to ask for
    problem: string

proc bodyOf(r: var Reader; t: NifCursor): NifCursor =
  ## Follows names to what they stand for.
  result = t
  var fuel = 100
  while fuel > 0 and result.kind == Symbol:
    dec fuel
    let d = findTypeDecl(r.defs, result.symId)
    if not d.hasMore:
      r.missing.add result.symId
      return
    result = asTypeDecl(d).body

proc valuesOf(r: var Reader; t: NifCursor): seq[NifCursor] =
  ## Every value a selector of this type can have, in order.
  result = @[]
  let body = bodyOf(r, t)
  if r.missing.len > 0: return
  case body.typeKind
  of BoolT:
    for kind in [FalseX, TrueX]:
      var b = createTree()
      b.withTree kind, NoLineInfo: discard
      result.add snapshot(b)
  of EnumT, AnumT:
    for f in body.children:
      if f.otherKind == EfldU:
        var b = createTree()
        b.addSymUse firstChild(f).symId
        result.add snapshot(b)
  else: r.problem = "typedwire: a `case` needs an enum or a bool as its selector"

proc same(a, b: NifCursor): bool =
  if a.kind == Symbol: b.kind == Symbol and a.symId == b.symId
  else: b.kind != Symbol and a.exprKind == b.exprKind

proc position(values: seq[NifCursor]; v: NifCursor): int =
  result = -1
  for i in 0 ..< values.len:
    if same(values[i], v): result = i

proc takes(r: var Reader; values: seq[NifCursor]; ranges, v: NifCursor): bool =
  ## Is v one of the values of this `of`?
  result = false
  for x in ranges.children:
    if x.otherKind == RangeU:
      let first = firstChild(x)
      var last = first
      skip last
      let p = position(values, v)
      if position(values, first) <= p and p <= position(values, last): result = true
    elif same(x, v): result = true

proc variantsOf(r: var Reader; part: NifCursor): seq[Variant] =
  result = @[default(Variant)]
  for f in part.children:
    if f.otherKind == StmtsU or f.stmtKind == StmtsS:
      discard # never next to fields
    elif f.otherKind == CaseU or f.stmtKind == CaseS:
      var selector = firstChild(f)
      let field = asLocal(selector)
      let values = valuesOf(r, field.typ)
      if r.missing.len > 0 or r.problem.len > 0: return
      var next: seq[Variant] = @[]
      for v in values:
        var inner: seq[Variant] = @[]
        var found = false
        var n = selector
        skip n
        while n.hasMore:
          if not found:
            var b = firstChild(n)
            if n.otherKind == ElseU: found = true
            elif takes(r, values, b, v):
              found = true
              skip b
            if found: inner = variantsOf(r, b)
          skip n
        if r.missing.len > 0 or r.problem.len > 0: return
        for before in result:
          for after in inner:
            var x = before
            x.add Choice(selector: field.name, value: v)
            for c in after: x.add c
            var nameless = 0
            for c in x:
              if symBasename(c.selector.symId) == NoName: inc nameless
            if nameless > 1: r.problem = "typedwire: only one `case` without a selector is supported"
            next.add x
        if next.len > MaxVariants:
          r.problem = "typedwire: more than 1024 ways to choose the branches"
          return
      result = next

proc hasCase(r: var Reader; t: NifCursor): bool =
  let body = bodyOf(r, t)
  result = false
  if r.missing.len > 0 or body.typeKind != ObjectT: return
  for f in body.children:
    if f.otherKind == CaseU or f.stmtKind == CaseS: result = true
  let parent = asObjectDecl(body).parentType
  if parent.hasMore and parent.kind != DotToken and hasCase(r, parent):
    r.problem = "typedwire: a `case` in the object it inherits from is not supported"

proc branchName(v: Variant): string =
  ## The branch that v has in the `case` without a selector.
  result = ""
  for c in v:
    if symBasename(c.selector.symId) == NoName: result = symBasename(c.value.symId)

proc addVariant(b: var NifBuilder; n, t: NifCursor; v: Variant; named: bool) =
  if named: b.addStrLit branchName(v)
  else:
    b.withTree OconstrX, n.info:
      b.addSubtree t
      for c in v:
        b.withTree KvU, n.info:
          b.addSymUse c.selector.symId
          b.addSubtree c.value

proc tr(n: NifCursor; defs: NifCursor): NifBuilder =
  let args = callArgs(n)
  var t = args
  if t.typeKind == TypedescT: t = firstChild(t)
  if t.kind == Symbol and isTypevarDecl(findDecl(defs, t.symId)): return deferExpansion()
  var r = Reader(defs: defs)
  let there = hasCase(r, t)
  var all: seq[Variant] = @[]
  if r.missing.len == 0 and r.problem.len == 0 and there: all = variantsOf(r, bodyOf(r, t))
  if r.missing.len > 0: return needTypes(r.missing)
  if r.problem.len > 0: return errorTree(r.problem, n)
  result = createTree()
  if pluginName(n) == "variantCount":
    result.addIntLit all.len
  else:
    var i = args
    skip i
    if all.len == 0: return errorTree("typedwire: this type has no variants", n)
    let named = pluginName(n) == "variantName"
    if all.len == 1:               # a `case` needs an `of`
      addVariant(result, n, t, all[0], named)
      return
    result.withTree CaseS, n.info:
      result.addSubtree i
      for k in 0 ..< all.len:
        if k < all.len - 1:
          result.openTree("of", n.info)
          result.withTree RangesU, n.info: result.addIntLit k
        else: result.openTree("else", n.info)
        result.withTree StmtsS, n.info: addVariant(result, n, t, all[k], named)
        result.closeTree()

var inp = loadPluginInput()
var defs = loadTypeDefinitions()
saveTree tr(inp, defs)
