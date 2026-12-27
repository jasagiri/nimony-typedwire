#!/bin/bash
# The program is compiled from the codebase and left running while the codebase
# is changed with "update". NO_SWAP=1 leaves the codebase as it is: the test
# has to fail then.
set -u

say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
fail() { echo "$*" >&2; exit 1; }

# ucm_on FROM TO COMMAND...: runs the commands on a copy of the codebase FROM
# and keeps the result as TO. The output is left in /tmp/TO.output.md.
ucm_on() {
  local from=$1 to=$2; shift 2
  { echo '``` ucm'; printf 'scratch/main> %s\n' "$@"; echo '```'; } > "/tmp/$to.md"
  ucm transcript.fork -c "$from" -S "/tmp/$to" "/tmp/$to.md" > "/tmp/$to.log" 2>&1
}

# the first line that a newly started program prints
first() { timeout 20 ucm run.compiled "$1.uc" 2>/dev/null | { read -r line; echo "$line"; }; }

echo "$(ucm version 2>&1 | head -1)"
ucm_on /opt/base cb1 "load v1/shop.u" "add" "compile main p1" || { cat /tmp/cb1.output.md >&2; fail "v1 does not build"; }
ucm run.compiled p1.uc > out1.txt 2>&1 &
pid=$!
trap 'kill $pid 2>/dev/null' EXIT
for _ in $(seq 100); do grep -q '^old' out1.txt && break; sleep 0.1; done
grep -q '^old' out1.txt || { cat out1.txt >&2; fail "v1 does not run"; }

update=update
[ -n "${NO_SWAP:-}" ] && update=ls
ucm_on /tmp/cb1 cb2 "load v2/shop.u" "$update" "compile main p2" || { cat /tmp/cb2.output.md >&2; fail "v2 does not build"; }
new=$(first p2)
case $new in new*) ;; *) fail "the new code did not arrive: v2 ($new)";; esac
before=$(tail -n 1 out1.txt); sleep 1; after=$(tail -n 1 out1.txt)
read -r word count price <<< "$after"
read -r _ newcount _ <<< "$new"

if [ "$word" = new ]; then
  say keeps-state yes "the running program says new at $count"
  say new-fields "not tested" "the running program changed; this test does not expect that"
  say loop-moves-on yes "the running loop says new"
else
  say keeps-state no "update changes the codebase: the running program went on with $word (${before% *} to ${after% *}), a program started afterwards says new and counts from $newcount"
  say new-fields no "the object made before is in the running program, which keeps the old type; a program started afterwards makes a new object"
  say loop-moves-on no "the running loop went on with $word; only a program started afterwards runs the new body"
fi

# a changed field type: first the type alone, then with the code that uses it
ucm_on /tmp/cb1 cb3 "load misfit-type-only/shop.u" "update"
if grep -q 'no longer typecheck' /tmp/cb3.output.md; then alone=refused; else alone=accepted; fi
ucm_on /tmp/cb1 cb4 "load misfit/shop.u" "update" "compile main p3" || { cat /tmp/cb4.output.md >&2; fail "misfit does not build"; }
with=$(first p3)
case $with in misfit*) with=accepted;; *) fail "the new code did not arrive: misfit ($with)";; esac
kill -0 $pid || fail "the first program stopped"
first_word=$(tail -n 1 out1.txt | cut -d' ' -f1)
# the running program never gets the new code, so no new code meets its object
if [ "$first_word" = old ]; then answer=yes; else answer=no; fi
say refuses-misfit "$answer" "the new code runs only in programs that are started afterwards; the running one still says $first_word. Of the type alone, update says: $alone; with the code that uses it changed too: $with"

ucm_on /tmp/cb2 cb5 "undo" "compile main p4" || { cat /tmp/cb5.output.md >&2; fail "undo does not work"; }
back=$(first p4)
read -r word count _ <<< "$back"
if [ "$word" = old ] && [ "$count" -gt 1 ]; then
  say way-back partly "undo takes the codebase back and the state goes on at $count"
elif [ "$word" = old ]; then
  say way-back no "there is a command, undo, which takes the codebase back; the program that then has the old code is a new one and counts from $count, the state is lost"
else
  say way-back no "after undo a new program says $word"
fi
