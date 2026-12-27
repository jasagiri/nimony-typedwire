#!/bin/bash
# One process. The host puts the functions of a new instance into its table and keeps the memory. The
# variable NO_REPLACE=1 leaves the module alone, to see that the test then fails.
set -u
export PREFIX=${PREFIX:-$HOME/.cache/hot-reload}
export PATH=$PREFIX/webassembly/node-26.15.1/bin:$PATH
ln -s "$PREFIX/webassembly/modules/node_modules" node_modules
node compile.mjs || exit 1
cp v1/shop.wasm .

say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
fail() { echo "$1" >&2; tail -n 20 out >&2; exit 1; }
of() { echo "$2" | tr ' ' '\n' | sed -n "s/^$1=//p"; }
last() { grep -a '^T ' out | tail -n 1; }
wait_for() {
  local i
  for i in $(seq 300); do
    last | grep -q "$1" && return 0
    sleep 0.1
  done
  fail "did not happen: $2"
}
save() {
  [ -n "${NO_REPLACE:-}" ] && return 0
  cp "$1/shop.wasm" next && mv next shop.wasm
}

node host.mjs > out 2>&1 &
NODE=$!
trap 'kill $NODE 2>/dev/null' EXIT
wait_for 'word=1 .*loop=1' "the program starts"
sed -n '/^node:/p' out
sleep 3
a=$(last); pid=$(of pid "$a")

save v2
wait_for 'word=2' "the new code arrives"
sleep 2
b=$(last)
if [ "$(of pid "$b")" = "$pid" ] && [ "$(of count "$b")" -gt "$(of count "$a")" ] && [ "$(of price "$b")" = 5 ]; then
  # A counter raised as often as the one elsewhere was kept only if it is level with it: one that started
  # again stays behind, however long the test waits.
  if [ "$(of own "$b")" -ge "$(of count "$b")" ]; then k=yes; else k=partly; fi
else k=no; fi
[ "$(of kept "$b")" -ge "$(of count "$b")" ] || fail "the counter in the memory of the host started again"
say keeps-state $k "only what is in the memory of the host goes on: its counter from $(of count "$a") to $(of count "$b"), also one that the module starts there once, from $(of kept "$a") to $(of kept "$b"); a global of the module starts again ($(of own "$a") to $(of own "$b"))"
d=$(of discount "$b")
case $d in
  9) say new-fields no "the new field of the old object reads 9, which is the price of the object behind it" ;;
  0) say new-fields yes "the object made before has the field" ;;
  *) fail "unexpected discount $d" ;;
esac
if [ "$(of loop "$b")" = 2 ]; then say loop-moves-on yes "the running loop runs the new body"
else say loop-moves-on no "the running loop goes on with the old body; its thread is not reached"; fi

save misfit
wait_for 'word=3\|^never' "the changed type is answered"
m=$(last)
if grep -q '^refused' out; then say refuses-misfit yes "$(grep '^refused' out | head -n 1)"
else say refuses-misfit no "accepted without a message: the bits of the integer 5 are read as the float $(of price "$m")"; fi

before=$(of count "$(last)")
save v1
wait_for 'word=1' "the version before arrives"
c=$(last)
[ "$(of pid "$c")" = "$pid" ] && [ "$(of count "$c")" -gt "$before" ] && [ "$(of price "$c")" = 5 ] || fail "the state was lost"
say way-back partly "no command: instantiating the old module again puts the old functions back, the counter at $(of count "$c")"
