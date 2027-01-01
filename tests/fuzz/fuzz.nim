## Nim 2, not nimony: drives the library made from entry.nim with nim-fuzz-inprocess.
##
##   fuzz replay            the saved inputs, and every short shape
##   fuzz RUNS [TARGET]     a fuzzing run; findings go to corpus/
##
## Exits with 1 if anything was found.
import std/[os, strutils]
import nim_fuzz_inprocess

proc start() {.importc: "tw_start", cdecl.}
proc run(which: cint; data: cstring; len: cint; reason: ptr char; cap: cint): cint {.
  importc: "tw_fuzz", cdecl, gcsafe, raises: [].}
proc example(which: cint; dest: ptr char; cap: cint): cint {.importc: "tw_example", cdecl.}

const Names = ["shape", "value", "peer", "saved", "stream"]

proc check(which: int; input: string): string =
  var buf = newString(200)
  let n = run(cint(which), cstring(input), cint(input.len), addr buf[0], cint(buf.len))
  buf[0 ..< n]

proc shapes(input: string): string {.raises: [CatchableError].} = check(0, input)
proc values(input: string): string {.raises: [CatchableError].} = check(1, input)
proc peers(input: string): string {.raises: [CatchableError].} = check(2, input)
proc saveds(input: string): string {.raises: [CatchableError].} = check(3, input)
proc streams(input: string): string {.raises: [CatchableError].} = check(4, input)
let targets = [FuzzTarget(shapes), values, peers, saveds, streams]

start()
serveIfChild({"shape": targets[0], "value": targets[1], "peer": targets[2], "saved": targets[3], "stream": targets[4]})
let args = commandLineParams()
if args.len < 1: quit "usage: fuzz replay | fuzz RUNS [TARGET]"
let corpus = currentSourcePath().parentDir / "corpus"

proc everyShortShape(longest: int): int =
  ## All texts up to a length over the letters that mean something.
  const Letters = "bsi148u[](<>){}:=;^0 -a?!@."
  var found = 0
  proc go(s: string) =
    let r = check(0, s)
    if r.len > 0:
      inc found
      if found <= 10: echo "  shape ", s.escape, ": ", r
    if s.len < longest:
      for c in Letters: go(s & c)
  go("")
  found

if args[0] == "replay":
  var bad = 0
  for i, name in Names:
    for f in walkFiles(corpus / name / "*"):
      let r = check(i, readFile(f))
      if r.len > 0:
        inc bad
        echo name, " ", f.extractFilename, ": ", r
  bad += everyShortShape(5)
  quit(if bad == 0: 0 else: 1)

var found = 0
for i, name in Names:
  if args.len > 1 and args[1] != name: continue
  var buf = newString(1 shl 16)
  buf.setLen example(cint(i), addr buf[0], cint(buf.len))
  let config = FuzzConfig(runs: parseInt(args[0]), seed: 1, maxLen: 1200, slowAfterMs: 500,
    dictionary: @["1:a=", "i8", "{", "}", ";", "[", "]", "^1", "^2", "<1:a=0;>", "(2 b)", "?{", "}.", "!b0", "!b1", "!1:x=1", "@", "2:id=i8;",
                  "\0\0\0\0", "\1\0\0\0", "\xFF\xFF\xFF\xFF", "\xFF\xFF\xFF\x7F", "total"])
  let report = fuzzIsolated(name, [buf, ""], config, hangAfterMs = 3000)
  echo name, ": ", report.runs, " inputs, ", report.corpusSize, " kept, ", report.edges, " edges, ",
       report.findings.len, " findings", (if report.coverageGuided: "" else: " (no coverage signal)")
  for finding in report.findings:
    inc found
    echo "  ", finding.kind, " | ", finding.reason, " | ", finding.input.escape
    echo "  saved: ", saveInput(corpus / name, finding.input)
quit(if found == 0: 0 else: 1)
