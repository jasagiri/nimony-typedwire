## Gives a new version of a program to the machines that run it, one after the other.
##
## Before anything is changed, a machine with the old version answers the questions.
## Then each machine is replaced, asked which version it runs, and asked the same
## questions. Only when its answers agree with the old ones is the next machine
## touched. When they differ, the machines that were replaced get the old version back,
## the last one first. When something is not known, nothing more is done.
##
##   var r = newRollout(@["a:7072", "b:7072"], old = "1", new = "2")
##   roll r, "mean", 1, questions, same, change
##   case r.outcome ...
##
## Until its answers were compared, and when they differ until it has the old version
## back, a machine gives those of the new version, right or wrong, to everybody who
## calls it. So the first one should do no real work.
##
## How a machine gets its version is up to `change`, which is usually a command over
## ssh that ends in `nifexec reload` (see `changedBy`). A machine never takes code from
## a connection.
##
## Every machine tells its version itself, so its `offer` needs
##
##   of VersionCall: c.answer(1, versionHere)    # proc (q: VersionQuestion): VersionAnswer
##
## and a rollout that was interrupted is continued by starting it again.
##
## `next` and the procs that report what came of a step decide everything and do
## nothing, so that they can be tested in full; `roll` does what they say.

{.feature: "untyped".}

import std/[streamio, ioring, osproc, strutils]
import calls

const
  VersionCall* = "typedwire.version"

type
  VersionQuestion* = object
  VersionAnswer* = object
    name*: string

  Standing* = enum
    Unasked      ## nothing is known yet
    Old          ## runs the old version
    Replaced     ## said to have the new version, not asked yet
    Fresh        ## runs the new version, its answers were not compared yet
    Current      ## runs the new version, and its answers agree
    PutBack      ## said to have the old version back, not asked yet
    Declined     ## did not take a version, not asked yet whether it still runs
    Unclear      ## see `why`

  Machine* = object
    address*: string
    standing*: Standing
    version*: string       ## what it answered last, "" for nothing

  StepKind* = enum
    AskVersion, Compare, Replace, Return, Nothing

  Step* = object
    kind*: StepKind
    machine*: int          ## -1 with `Nothing`

  Outcome* = enum
    Underway
    AllNew
    AllOld                 ## the answers differed, and every machine is back
    Stopped                ## somebody has to look: see `why` and the machines

  Rollout* = object
    old*, new*: string
    machines*: seq[Machine]
    why*: string           ## of `AllOld` and `Stopped`
    back: bool
    stopped: bool

  ChangeKind* = enum
    Applied
    Refused                ## the machine runs on as it was
    Partly                 ## some of the old code still runs
    Unknown

  Change* = object
    kind*: ChangeKind
    why*: string

proc stop(r: var Rollout; why: string) =
  r.stopped = true
  r.why = if r.why.len > 0: r.why & "; then " & why else: why

proc newRollout*(addresses: seq[string]; old, new: string): Rollout =
  result = Rollout(old: old, new: new, machines: @[], why: "", back: false, stopped: false)
  for a in addresses: result.machines.add Machine(address: a, standing: Unasked, version: "")
  if addresses.len == 0: stop result, "there are no machines"
  elif old == new: stop result, "both versions are called `" & old & "`"

func next*(r: Rollout): Step =
  ## What has to be done now.
  if r.stopped: return Step(kind: Nothing, machine: -1)
  for i in 0 ..< r.machines.len:
    if r.machines[i].standing in {Unasked, Replaced, PutBack, Declined}: return Step(kind: AskVersion, machine: i)
  if r.back:
    var i = r.machines.len - 1
    while i >= 0:
      if r.machines[i].standing in {Fresh, Current}: return Step(kind: Return, machine: i)
      dec i
  else:
    for i in 0 ..< r.machines.len:
      if r.machines[i].standing == Fresh: return Step(kind: Compare, machine: i)
    for i in 0 ..< r.machines.len:
      if r.machines[i].standing == Old: return Step(kind: Replace, machine: i)
  result = Step(kind: Nothing, machine: -1)

func outcome*(r: Rollout): Outcome =
  if r.stopped: Stopped
  elif next(r).kind != Nothing: Underway
  elif r.back: AllOld
  else: AllNew

proc silent*(r: var Rollout; machine: int; why: string) =
  ## The machine did not answer. That says nothing about what it runs.
  r.machines[machine].standing = Unclear
  let address = r.machines[machine].address
  stop r, address & " does not answer: " & why

proc told*(r: var Rollout; machine: int; version: string) =
  ## The machine says that it runs this version.
  let was = r.machines[machine].standing
  let address = r.machines[machine].address
  r.machines[machine].version = version
  r.machines[machine].standing =
    if version == r.old: Old
    elif version == r.new: Fresh
    else: Unclear
  if r.machines[machine].standing == Unclear:
    let known = "`, neither `" & r.old & "` nor `" & r.new & "`"
    stop r, address & " runs version `" & version & known
  elif was == Declined: r.stopped = true      # `why` is known already
  elif was == Replaced and version != r.new or was == PutBack and version != r.old:
    r.machines[machine].standing = Unclear
    stop r, address & " was changed and still says it runs `" & version & "`"

proc compared*(r: var Rollout; machine: int; agree: bool; why = "") =
  if agree: r.machines[machine].standing = Current
  else:
    r.back = true
    r.why = r.machines[machine].address & " answers differently: " & why

proc changed*(r: var Rollout; machine: int; c: Change) =
  ## What came of a `Replace` or a `Return`.
  let address = r.machines[machine].address
  case c.kind
  of Applied: r.machines[machine].standing = if r.back: PutBack else: Replaced
  of Refused:
    r.machines[machine].standing = Declined
    r.why = (if r.why.len > 0: r.why & "; then " else: "") & address & " did not take the version: " & c.why
  of Partly:
    r.machines[machine].standing = Unclear
    stop r, address & " still runs some of its old code: " & c.why
  of Unknown:
    r.machines[machine].standing = Unclear
    stop r, "nobody knows what became of " & address & ": " & c.why

func goesOn(line: string): string =
  ## The proc whose old code can go on after a reload, by one line of what `nifexec`
  ## says, "" for none. It has the name in back quotes, a number and the module follow.
  result = ""
  for start in ["NOT in effect yet: `", "note: passive proc `", "note: proc `"]:
    if startsWith(line, start):
      for i in start.len ..< line.len:
        if line[i] in {'.', '`'}: break
        result.add line[i]

func judge*(exitCode: int; output: string; brief: seq[string] = @[]): Change =
  ## What `nifexec reload` said. Anything else that ends with 1 or 3 passes for a
  ## refusal, which is why the machine is asked for its version after one.
  ##
  ## `brief` are procs that are known to return soon. `nifexec` cannot tell old code
  ## that runs from an address that a proc left on a stack when it returned, and says
  ## that both are still executing. For a loop that never returns that is so, and the
  ## machine goes on with half of each version. So only what is named here is ignored.
  let why = strip(output)
  case exitCode
  of 0:
    result = Change(kind: Applied, why: "")
    for line in splitLines(output):
      let name = goesOn(line)
      if name.len == 0: continue
      var known = false
      for b in brief:
        if b == name: known = true
      if not known: result = Change(kind: Partly, why: line)
  of 1, 3: result = Change(kind: Refused, why: why)
  else: result = Change(kind: Unknown, why: "exit code " & $exitCode & " " & why)

proc changedBy*(command: string; brief: seq[string] = @[]): Change =
  ## Runs a shell command that ends with the answer and the exit code of
  ## `nifexec reload`. ssh passes both on, and has 255 for its own failures.
  try:
    let (output, code) = execCmdEx(command)
    result = judge(code, output, brief)
  except ErrorCode as e: result = Change(kind: Unknown, why: "the command was not run: " & $e)

# ------------------------------------------------------------ doing the steps --

proc versionOf(address: string; dest: var string; why: var string; withinMs: int): bool {.passive.} =
  result = false
  try:
    let (r, w) = connect(address, dl = afterMs(withinMs))
    var k = openCalls(r, w)
    var a = VersionAnswer(name: "")
    try:
      call k, VersionCall, 1, VersionQuestion(), a
      dest = a.name
      result = true
    except ErrorCode as e: why = $e & " " & reason(k)
    close k
  except ErrorCode as e:
    if why.len == 0: why = $e

proc askAll[A, B](address, name: string; version: int; asks: seq[A]; dest: var seq[B];
                  why: var string; refused: var bool; withinMs: int): bool {.passive.} =
  ## `refused`: the machine is there and says no, or its proc failed.
  result = false
  refused = false
  dest = @[]
  try:
    let (r, w) = connect(address, dl = afterMs(withinMs))
    var k = openCalls(r, w)
    try:
      for i in 0 ..< asks.len:
        var answer = default(B)
        call k, name, version, asks[i], answer
        dest.add answer
      result = true
    except ErrorCode as e:
      refused = (e == BadOperation or e == Failure) and reason(k).len > 0
      why = $e & " " & reason(k)
    close k
  except ErrorCode as e:
    if why.len == 0: why = $e

proc roll*[A, B](r: var Rollout; name: string; version: int; asks: seq[A];
                 agree: proc (ask: A; old, new: B): bool {.nimcall.};
                 change: proc (address, version: string): Change {.nimcall.};
                 withinMs = 10_000) {.passive.} =
  ## Until `outcome` is no longer `Underway`. The questions are asked once with the old
  ## version, before anything is changed, and once of every machine that got the new
  ## one. So the computation must not mind being run more than once, its answer must
  ## depend on the question only, and what the questions do not show stays unseen.
  ## `withinMs` is for one machine to answer all of them.
  if asks.len == 0:
    stop r, "there are no questions to compare the versions with"
    return
  var before: seq[B] = @[]
  while true:
    let s = next(r)
    var why = ""
    if s.kind == Nothing: break
    if before.len == 0 and s.kind in {Compare, Replace}:
      var from0 = -1
      for i in 0 ..< r.machines.len:
        if from0 < 0 and r.machines[i].standing == Old: from0 = i
      if from0 < 0:
        stop r, "no machine runs the old version any more, so the answers cannot be compared"
        break
      var no = false
      if not askAll(r.machines[from0].address, name, version, asks, before, why, no, withinMs):
        let address = r.machines[from0].address
        if no: stop r, address & " does not answer the questions with the old version: " & why
        else: silent r, from0, why
        break
    let address = r.machines[s.machine].address
    case s.kind
    of AskVersion:
      var v = ""
      if versionOf(address, v, why, withinMs): told r, s.machine, v
      else: silent r, s.machine, why
    of Compare:
      var after: seq[B] = @[]
      var no = false
      if askAll(address, name, version, asks, after, why, no, withinMs):
        var differs = -1
        for i in 0 ..< asks.len:
          if differs < 0 and not agree(asks[i], before[i], after[i]): differs = i
        compared r, s.machine, differs < 0, "question " & $(differs + 1) & " of " & $asks.len
      elif no: compared r, s.machine, false, why
      else: silent r, s.machine, why
    of Replace: changed r, s.machine, change(address, r.new)
    of Return: changed r, s.machine, change(address, r.old)
    of Nothing: discard
