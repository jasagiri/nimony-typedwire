## load HOST:PORT echo|grown|spin|local SIZE MILLISECONDS
## One connection, one call at a time, for that long. Prints the number of calls
## and the 50th, 99th and 100th percentile of their duration in microseconds.
## `local` does the work of `spin` here, without a call.
import std/[syncio, cmdline, strutils, streamio, ioring, monotimes, algorithm]
import "../src/typedwire/calls"
import work

{.feature: "untyped".}
{.feature: "assumeSync".}

proc main(address, what: string; size, ms: int) {.passive.} =
  var took: seq[int64] = @[]
  try:
    var blob = Blob(id: 1, data: "")
    for i in 0 ..< (if what == "spin" or what == "local": 0 else: size): blob.data.add char(i and 0x7F)
    let more = BlobMore(id: 1, data: blob.data, more: 0)
    let stop = getMonoTime().ticks + int64(ms) * 1000000'i64
    if what == "local":
      while getMonoTime().ticks < stop:
        let t = getMonoTime().ticks
        if burn(Load(rounds: size)).sum == 0'u64: echo "zero"
        took.add getMonoTime().ticks - t
    else:
      let (r, w) = connect(address, dl = afterMs(5000))
      var k = openCalls(r, w, 1 shl 30)
      while getMonoTime().ticks < stop:
        let t = getMonoTime().ticks
        case what
        of "echo":
          var b = Blob()
          call k, "echo", 1, blob, b
          if b.data.len != size: quit "wrong answer"
        of "grown":
          var b = BlobMore()
          call k, "echo", 1, Blob(id: 1, data: more.data), b
          if b.data.len != size: quit "wrong answer"
        else:
          var s = Sum()
          call k, "spin", 1, Load(rounds: size), s
        took.add getMonoTime().ticks - t
      close k
  except ErrorCode as e: quit "failed after " & $took.len & " calls: " & $e
  sort took, cmp[int64]
  echo took.len, " ", took[took.len div 2] div 1000, " ", took[took.len * 99 div 100] div 1000, " ", took[took.len - 1] div 1000

try: main(paramStr(1), paramStr(2), parseInt(paramStr(3)), parseInt(paramStr(4)))
except ErrorCode: quit "usage: load HOST:PORT echo|grown|spin|local SIZE MILLISECONDS"
