# Every way a rollout to three machines can go: all answers to all steps are tried, and
# what must never happen is checked at every one.
import std/[syncio, assertions]
import "../src/typedwire/rollout"

{.feature: "untyped".}
{.feature: "assumeSync".}

var
  ways = 0
  ends: array[Outcome, int] = [0, 0, 0, 0]

proc count(r: Rollout; s: Standing): int =
  result = 0
  for i in 0 ..< r.machines.len:
    if r.machines[i].standing == s: inc result

proc explore(r: Rollout; differed: bool; depth: int) =
  assert depth < 40, "it does not end"
  let s = next(r)
  if s.kind != Nothing: assert outcome(r) == Underway
  case s.kind
  of Nothing:
    inc ways
    let o = outcome(r)
    ends[o] = ends[o] + 1
    case o
    of AllNew: assert count(r, Current) == 3 and not differed
    of AllOld: assert count(r, Old) == 3 and differed and r.why.len > 0
    of Stopped: assert r.why.len > 0
    of Underway: assert false
  of AskVersion:
    for v in ["1", "2", "3"]:
      var x = r
      told x, s.machine, v
      explore x, differed, depth + 1
    var x = r
    silent x, s.machine, "gone"
    assert next(x).kind == Nothing             # what is not known stops everything
    explore x, differed, depth + 1
  of Compare:
    assert r.machines[s.machine].standing == Fresh and not differed
    var x = r
    compared x, s.machine, true
    explore x, false, depth + 1
    x = r
    compared x, s.machine, false, "question 1"
    explore x, true, depth + 1
    x = r
    silent x, s.machine, "gone"
    explore x, differed, depth + 1
  of Replace, Return:
    if s.kind == Replace:
      # nobody gets the new version while one that has it was not compared, or after one differed
      assert r.machines[s.machine].standing == Old and not differed
      assert count(r, Old) + count(r, Current) == 3
    else:
      assert differed
      for i in s.machine + 1 ..< 3: assert r.machines[i].standing == Old    # the last one first
    for kind in ChangeKind:
      var x = r
      changed x, s.machine, Change(kind: kind, why: "because")
      if kind == Refused: assert next(x).kind == AskVersion    # it may have ended
      explore x, differed, depth + 1

explore newRollout(@["a", "b", "c"], "1", "2"), false, 0
for o in [AllNew, AllOld, Stopped]: assert ends[o] > 0
assert ends[Underway] == 0

assert outcome(newRollout(@[], "1", "2")) == Stopped
assert outcome(newRollout(@["a"], "2", "2")) == Stopped

# one that refused is asked, runs on with the old version, and the others are left alone
block:
  var r = newRollout(@["a", "b"], "1", "2")
  told r, 0, "1"
  told r, 1, "1"
  changed r, 0, Change(kind: Refused, why: "refused: type")
  told r, 0, "1"
  assert outcome(r) == Stopped and r.machines[0].standing == Old and r.machines[1].standing == Old
  assert r.why == "a did not take the version: refused: type", r.why

# a machine that got the new version before the interruption is compared, not replaced again
block:
  var r = newRollout(@["a", "b"], "1", "2")
  told r, 0, "2"
  told r, 1, "1"
  assert next(r).kind == Compare and next(r).machine == 0

assert judge(0, "applied in 3 ms\n").kind == Applied
const waits = "applied in 3 ms\nNOT in effect yet: `tax.0.prog1` is still\nNOT in effect yet: `main.0.prog1` is still\n"
assert judge(0, waits).kind == Partly
assert judge(0, waits, @["tax"]).kind == Partly
assert judge(0, waits, @["tax", "main"]).kind == Applied
assert judge(0, waits, @["ta", "mai", "main.0"]).kind == Partly      # the whole name
for line in ["note: passive proc `serve.0.prog1` changed: calls that are suspended now finish in the old version",
             "note: proc `serve.0.prog1` changed its signature: code that is already running keeps calling the old one"]:
  assert judge(0, "applied\n" & line & "\n").why == line
  assert judge(0, "applied\n" & line & "\n", @["serve"]).kind == Applied
assert judge(0, "applied\nnote: new global variable `n.0.prog1` starts zeroed\n").kind == Applied
assert judge(1, "the build failed\n").kind == Refused
assert judge(3, "refused: type\n").why == "refused: type"
assert judge(255, "").kind == Unknown
assert changedBy("echo hello; exit 3").why == "hello"
echo "rollout ok, ", ways, " ways"
