## Which side of a connection has to get its new types first.
##
## While machines are replaced one after the other, old and new ones talk to each
## other. A side can read more than it is sent, but not less, so for every change of
## types there is an order that never refuses a call, or there is none:
##
##   let g = growth(Range1, Found1, Range2, Found2)    # question and answer, old and new
##   if g.order == ServersFirst: ...
##
## Keep the old module next to the new one for this: `import old`, `import new` and
## `growth(old.Range, old.Found, new.Range, new.Found)`.

{.feature: "untyped".}

import shape

type
  Order* = enum
    AnyOrder       ## old and new ones understand each other both ways
    ServersFirst   ## a new server can work with old callers
    ClientsFirst   ## a new caller can work with old servers
    SideBySide     ## neither: offer both as two versions of the call, move the
                   ## callers, then drop the old one

  Growth* = object
    order*: Order
    why*: string   ## what stands against the other order; "" with `AnyOrder`

proc unread[A, B](what: string; sent: typedesc[A]; read: typedesc[B]): string {.raises.} =
  ## Why a value of the one type cannot be read as the other, "" if it can.
  let f = compare(parseShape(shapeOf(A)), B)
  result = if f.kind == Differs: what & ": " & f.why else: ""

proc growth*[A0, B0, A1, B1](oldAsk: typedesc[A0]; oldAnswer: typedesc[B0];
                             newAsk: typedesc[A1]; newAnswer: typedesc[B1]): Growth {.raises.} =
  ## Raises `ProtocolError` for a type too deep to be sent at all.
  var servers = unread("a new server cannot read the question of an old caller", A0, A1)
  if servers.len == 0: servers = unread("an old caller cannot read the answer of a new server", B1, B0)
  var clients = unread("an old server cannot read the question of a new caller", A1, A0)
  if clients.len == 0: clients = unread("a new caller cannot read the answer of an old server", B0, B1)
  if servers.len == 0 and clients.len == 0: result = Growth(order: AnyOrder, why: "")
  elif servers.len == 0: result = Growth(order: ServersFirst, why: clients)
  elif clients.len == 0: result = Growth(order: ClientsFirst, why: servers)
  else: result = Growth(order: SideBySide, why: servers & "; " & clients)
