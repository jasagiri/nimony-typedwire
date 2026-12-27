#!/bin/bash
# One process. "elm-watch hot" compiles src/Main.elm when it is saved and its client in the program swaps
# the code. The variable NO_REPLACE=1 leaves the file alone, to see that the test then fails.
set -u
export PREFIX=${PREFIX:-$HOME/.cache/hot-reload}
export PATH=$PREFIX/elm/node-26.15.1/bin:$PREFIX/elm/bin:$PATH
export ELM_HOME=$PREFIX/elm/home
ln -s "$PREFIX/elm/modules/node_modules" node_modules
mkdir -p src && cp v1/Main.elm src/
echo "elm: $(elm --version)"
echo "elm-watch: $(node -p 'require("./node_modules/elm-watch/package.json").version')"
echo "node: $(node -p process.versions.node)"

say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
fail() { echo "$1" >&2; tail -n 20 watch.out >&2; tail -n 20 "${OUT:-out}" >&2; exit 1; }
of() { echo "$2" | tr ' ' '\n' | sed -n "s/^$1=//p"; }
last() { grep -a '^T pid' out | tail -n 1; }
# wait_for PATTERN WHAT [FILE]: a line of the file, among the newest ones, has to match.
wait_for() {
  local i
  for i in $(seq 600); do
    tail -n 6 "${3:-out}" 2>/dev/null | grep -qa "$1" && return 0
    sleep 0.1
  done
  fail "did not happen: $2"
}
reloads() { grep -ac '^T reload' "$1"; }
save() {
  [ -n "${NO_REPLACE:-}" ] && return 0
  cp "$1/Main.elm" src/Main.elm
}

node node_modules/elm-watch/index.js hot > watch.out 2>&1 &
WATCH=$!
NODE=
trap 'kill $WATCH $NODE 2>/dev/null' EXIT
for i in $(seq 600); do [ -s build/main.js ] && break; sleep 0.1; done
# Compiles the source that is there now: a connected program makes elm-watch do it.
prime() {
  node prime.js > prime.out 2>&1 &
  NODE=$!
  local i
  for i in $(seq 600); do
    grep -qa "string('old')" build/main.js && ! grep -qa 'elmWatchProxy' build/main.js && break
    sleep 0.1
  done
  grep -qa "string('old')" build/main.js || { cat prime.out >&2; fail "elm-watch did not compile"; }
  kill $NODE; wait $NODE 2>/dev/null
}
prime
node run.js > out 2>&1 &
NODE=$!
wait_for 'word=old' "the program starts"
sleep 3
a=$(last); pid=$(of pid "$a")

save v2
wait_for 'word=new' "the new code arrives"
sleep 3
b=$(last)
if [ "$(of pid "$b")" = "$pid" ] && [ "$(of host "$b")" -gt "$(of host "$a")" ] && [ "$(of price "$b")" = 5 ]; then
  # Both are raised once for each report, so a counter that was kept stays level with the other one.
  if [ "$(of count "$b")" -ge "$(of host "$b")" ]; then k=yes; else k=partly; fi
else k=no; fi
say keeps-state $k "while init gives the same value: the counter elsewhere went on from $(of host "$a") to $(of host "$b"), the one that the program starts at 0 from $(of count "$a") to $(of count "$b")"
loop=$(grep -a '^loop: ' out | tail -n 1)
case $loop in
  *new*) say loop-moves-on yes "the running loop of tasks runs the new body" ;;
  *old*) say loop-moves-on no "the running loop of tasks goes on with the old body, while update is the new one" ;;
  *) fail "the loop does not run" ;;
esac

before=$(of count "$(last)")
save v1
wait_for 'word=old' "the version before arrives"
sleep 1
c=$(last)
[ "$(of pid "$c")" = "$pid" ] && [ "$(of count "$c")" -gt "$before" ] || fail "the counter started again"
say way-back partly "no command: saving the old file is one more swap, the counter at $(of count "$c")"

# A field that was Nothing in init and was filled later: its type changes from Maybe Int to Maybe String.
save note
wait_for 'word=note\|^T reload' "the changed type is answered"
sleep 2
if [ "$(reloads out)" = 0 ]; then slipped=yes; else slipped=no; fi
note=$(of note "$(last)")
if [ $slipped = yes ]; then save v1; wait_for 'word=old' "the version before arrives"; fi

# A new field: init gives another value.
n=$(reloads out)
save fields
for i in $(seq 600); do
  [ "$(reloads out)" -gt "$n" ] && break
  tail -n 6 out | grep -qa 'word=fields' && break
  sleep 0.1
done
if [ "$(reloads out)" -gt "$n" ]; then
  say new-fields no "a full reload is asked for, which in a browser starts the model anew"
elif tail -n 6 out | grep -qa 'word=fields'; then
  case ",$(of fields "$(last)")," in
    *,discount,*) say new-fields yes "the object made before has the field" ;;
    *) say new-fields no "the new code was swapped in and the object made before has no discount" ;;
  esac
else fail "the new field is not answered"; fi

# The type of a field that init sets. The first process waits for its reload, so this is a second one.
kill $NODE; wait $NODE 2>/dev/null
save v1
sleep 1
OUT=out2
prime
node run.js > out2 2>&1 &
NODE=$!
wait_for 'word=old' "the second program starts" out2
save misfit
for i in $(seq 600); do grep -qa '^T reload\|word=misfit' out2 && break; sleep 0.1; done
if grep -qa '^T reload' out2; then seen=reload; elif grep -qa 'word=misfit' out2; then seen=swapped; else fail "the changed type is not answered"; fi
if [ $seen = reload ] && [ $slipped = no ]; then m=yes; elif [ $seen = reload ]; then m=partly; else m=no; fi
if [ $slipped = yes ]; then other="a Maybe Int that init left Nothing, changed to Maybe String, was swapped in without a word, and the new code met the old number $note"
else other="a change that init does not show asked for a reload too"; fi
if [ $seen = reload ]; then first="asked for a full reload"; else first="was swapped in"; fi
say refuses-misfit $m "only where the value of init shows the change: price from Int to String $first; $other"
