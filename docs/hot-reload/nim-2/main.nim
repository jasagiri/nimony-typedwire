## The main module, which hot code reloading does not replace: it takes commands on stdin.
import std/hotcodereloading
import logic

var line: string
var asked = 0  # a counter outside the reloaded module: calls of step, as main sees them
while readLine(stdin, line):
  case line
  of "step":
    echo step()
    inc asked
  of "elsewhere": echo asked
  of "reload":
    performCodeReload()
    echo "reloaded"
  of "loop": forever()
  else: break
  flushFile(stdout)
