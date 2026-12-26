#!/bin/bash
# usage: tests/roll.sh <bin directory with nimony, nifasm and nifexec>
# Three workers that run get new versions while a client is connected to all of them.
# No call may fail, no connection may end, no worker may be another process afterwards.
set -eu
bin=$1; cd "$(dirname "$0")/.."; root=$PWD
w=$(mktemp -d); pids=
trap 'for p in $pids; do kill $p 2>/dev/null || true; done; rm -rf "$w"' EXIT
fail() { echo "FAILURE: $*"; tail -n 5 "$w"/*.txt "$w"/*/err.txt; exit 1; }
nif() { for f in "$1"/cache/n/*/*.asm.nif; do [ "$(basename "$f" .asm.nif)" = "$(basename "$(dirname "$f")")" ] && echo "$f"; done | head -n 1; }
start() { # directory, arguments of the program
  local d=$1; shift
  local build="$bin/nimony n --opt:none --nimcache:$d/cache $d/prog.nim"
  $build > "$d/log" 2>&1 || { cat "$d/log"; exit 1; }
  : > "$d/out.txt"
  "$bin/nifexec" run --build:"$build" "$(nif "$d")" -- "$@" > "$d/out.txt" 2> "$d/err.txt" & pids="$pids $!"
}
expect() { # file, text
  for _ in $(seq 200); do grep -qF -- "$2" "$1" && return; sleep 0.05; done
  cat "$1"; fail "expected: $2"
}

# the versions of the worker
mkdir "$w/v"; src() { sed "s|\.\./src/|$root/src/|" examples/roll_worker.nim; }
v() { sed "s/name: \"1\"/name: \"$1\"/"; }
tax() { sed "s/p\.cents \* 110 div 100/$1/"; }
src > "$w/v/1"
src | v 2 | tax "p.cents + p.cents div 10" > "$w/v/2"                 # the same
src | v 3 | tax "p.cents + (p.cents + 5) div 10" > "$w/v/3"           # rounds differently
src | v 4 | tax "p.cents + nothing" > "$w/v/4"                        # does not compile
src | v 7 | sed 's/if fd < 0: quit "accept failed"/if fd < 0: quit "cannot accept"/' > "$w/v/7"  # changes the loop
src | v 5 | sed 's/^proc tax.*/proc tax(p: Price): Total {.nimcall, raises.} = quit "gone"/' > "$w/v/5"
kept() { # fields of a global variable, their values. Only a computation that nobody asks for uses it:
  # nifexec does not move a global while an address on a stack seems to be in a proc that uses it.
  sed -e "s/^proc offer(/var kept: tuple[$1] = ($2)\\
proc keptHere(p: Price): Total {.nimcall, raises.} = Total(cents: int64(kept.n))\\
&/" -e "s/^  else: discard/  of \"kept\": c.answer(1, keptHere)\\
&/"
}
src | v 8 | kept "n: int" "n: 0" > "$w/v/8"
src | v 9 | kept "n: int, more: int" "n: 0, more: 0" | tax "p.cents + (p.cents + 5) div 10" > "$w/v/9"
src | v 10 | kept "n: int, more: int" "n: 0, more: 0" > "$w/v/10"
src | v 6 | sed -e 's/Price/Price2/g' \
  -e '/^  Price2 = object/a\
    reduced: bool' -e 's/= Total(cents: .*/= Total(cents: p.cents + p.cents div (if p.reduced: 20 else: 10))/' > "$w/v/6"

base=$((20000 + $$ % 20000)); all=
for i in 1 2 3; do mkdir "$w/$i"; cp "$w/v/1" "$w/$i/prog.nim"; start "$w/$i" $((base+i)); all="$all 127.0.0.1:$((base+i))"; done
for i in 1 2 3; do expect "$w/$i/out.txt" "on port"; done
workers=$pids

# what a command over ssh would do
cat > "$w/change" <<END
#!/bin/bash
i=\$((\${1#*:} - $base)); cp "$w/v/\$2" "$w/\$i/prog.nim"
exec "$bin/nifexec" reload "\$(cat "$w/\$i/nif")"
END
chmod +x "$w/change"; for i in 1 2 3; do nif "$w/$i" > "$w/$i/nif"; done
"$bin/nimony" c --nimcache:"$w/nc" -o:"$w/roll" examples/roll.nim > "$w/log" 2>&1 || { cat "$w/log"; exit 1; }

mkdir "$w/c"; sed "s|\.\./\.\./src/|$root/src/|" tests/live/rolling.nim > "$w/c/prog.nim"
start "$w/c" $((base+1)) $((base+2)) $((base+3)); expect "$w/c/out.txt" "v1 30 3300"

roll() { # old, new, exit code, texts of the answer
  local code=0; "$w/roll" "$1" "$2" "$w/change" $all > "$w/roll.txt" 2>&1 || code=$?
  [ $code = $3 ] || { cat "$w/roll.txt"; fail "$1 to $2: exit code $code instead of $3"; }
  local want; for want in "${@:4}"; do grep -qF -- "$want" "$w/roll.txt" || { cat "$w/roll.txt"; fail "$1 to $2: expected: $want"; }; done
  local n; n=$(wc -l < "$w/c/out.txt"); sleep 0.3
  [ "$(wc -l < "$w/c/out.txt")" -gt "$n" ] || fail "$1 to $2: the client stands still"
  for p in $pids; do kill -0 $p || fail "$1 to $2: a program ended"; done
  echo "$1 to $2: $(tail -n 1 "$w/roll.txt")"
}
gets() { [ "$(grep -c gets "$w/roll.txt")" = "$1" ] || { cat "$w/roll.txt"; fail "expected $1 changes"; }; }

# a loop that never returns keeps its old code, so the machine has half of each version
roll 1 7 3 "still runs some of its old code" "main"; gets 1
"$w/change" 127.0.0.1:$((base+1)) 1 > /dev/null
roll 1 4 3 "Stopped" "did not take the version" "Old, version 1"; gets 1       # ROL-03
roll 1 3 2 "995 cents: 1094 before, 1095 now" "AllOld" "Old, version 1"; gets 2  # ROL-02
"$w/change" 127.0.0.1:$((base+1)) 2 > /dev/null                                # as if roll had ended here
roll 1 2 0 "AllNew" "Current, version 2"; gets 2                              # ROL-01, ROL-06
roll 1 2 3 "cannot be compared"; gets 0                                       # nothing old to compare with

# The type of a global variable got a field. Is there a way back?
roll 2 8 0 "AllNew"
# No: the field would be lost. So the one machine stays with version 9, and what helps is
# a version that keeps the field and computes as before.
roll 8 9 3 "Stopped" "is gone" "Fresh, version 9"; gets 2
"$w/change" 127.0.0.1:$((base+1)) 10 > /dev/null
roll 8 10 0 "AllNew"; gets 2
roll 10 2 0 "AllNew"

# ROL-07: a field more in the question. growth says that the servers go first.
roll 2 6 0 "AllNew"; gets 3
sed -e 's/Price/Price2/g' -e '/^  Price2 = object/a\
    reduced: bool' -e 's/cents: 1000.i64/reduced: true, &/' -e 's/"v1 "/"v2 "/' "$w/c/prog.nim" > "$w/c/new"; mv "$w/c/new" "$w/c/prog.nim"
"$bin/nifexec" reload "$(nif "$w/c")" > "$w/log" 2>&1 || { cat "$w/log"; fail "the client was not replaced"; }
expect "$w/c/out.txt" "3150"
! grep -q FAILED "$w/c/err.txt" "$w/c/out.txt" || fail "a call failed"
awk '{ if ($2 != last + 3) { print "the client went from " last " to " $2; exit 1 } last = $2 }' "$w/c/out.txt" || fail "a call is missing"
echo "both sides got the new types over one connection, $(tail -n 1 "$w/c/out.txt" | cut -d' ' -f2) calls and none failed"

# ROL-04: it ends when it is asked, so nobody knows, and the others are left alone
kill ${pids##* }; pids=$workers
code=0; "$w/roll" 6 5 "$w/change" $all > "$w/roll.txt" 2>&1 || code=$?
[ $code = 3 ] && grep -qF "does not answer" "$w/roll.txt" && gets 1 || { cat "$w/roll.txt"; fail "6 to 5"; }
grep -F "Old, version 6" "$w/roll.txt" | wc -l | grep -q 2 || { cat "$w/roll.txt"; fail "the others"; }
echo "6 to 5: $(tail -n 1 "$w/roll.txt")"
echo "roll ok"
