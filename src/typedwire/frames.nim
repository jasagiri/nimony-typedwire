## Length-prefixed messages on a stream (internal to typedwire).

import std/streamio

proc need(r: var Reader; n: int): bool {.passive, raises.} =
  ## False when the data ends before its first byte; an end in the middle raises.
  while r.buffered < n:
    if fill(r) == 0:
      if r.buffered == 0: return false
      raise ProtocolError
  result = true

proc take(r: var Reader; n: int; dest: var string) {.raises.} =
  ## Appends the next `n` bytes, which must be buffered.
  if n < 0 or n > r.buffered: raise ProtocolError
  if n == 0: return
  let old = dest.len
  let p = beginStore(dest, old + n, old)
  if p == nil: raise OutOfMemError
  copyMem(p, addr peek(r)[0], n)
  endStore(dest)
  consume r, n

proc getFrame*(r: var Reader; max: int; dest: var string): bool {.passive, raises.} =
  ## False when the data ends before a frame. A length costs the peer nothing to
  ## claim, so memory is only taken for bytes that have arrived.
  dest = ""
  if not need(r, 4): return false
  var head = ""
  take r, 4, head
  var n = 0
  for i in 0 .. 3: n = n or (ord(head[i]) shl (8 * i))
  if n > max: raise ProtocolError
  while dest.len < n:
    if not need(r, 1): raise ProtocolError
    take r, min(n - dest.len, r.buffered), dest
  result = true

proc putFrame*(w: var Writer; bytes: string) {.passive, raises.} =
  var head = ""
  for i in 0 .. 3: head.add char((bytes.len shr (8 * i)) and 0xFF)
  write w, head
  write w, bytes
  flush w
