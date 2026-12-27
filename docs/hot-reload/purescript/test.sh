#!/bin/bash
# One process. A saved Shop.purs is compiled with purs, and Vite HMR replaces the module that came out.
# The variable NO_REPLACE=1 leaves the file alone, to see that the test then fails.
set -u
export PREFIX=${PREFIX:-$HOME/.cache/hot-reload}
export PATH=$PREFIX/purescript/node-26.15.1/bin:$PATH
ln -s "$PREFIX/purescript/modules/node_modules" node_modules
purs=$PREFIX/purescript/purs/purs
compile() { "$purs" compile Shop.purs Host.purs -o output > build.out 2>&1 || { cat build.out >&2; exit 1; }; }
echo "purs: $("$purs" --version)"
cp v1/Shop.purs . && compile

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
  cp "$1/Shop.purs" Shop.purs && compile
}

node run.mjs > out 2>&1 &
NODE=$!
trap 'kill $NODE 2>/dev/null' EXIT
wait_for 'word=old .*loop=old' "the program starts"
sed -n '/^node:\|^vite:/p' out
sleep 3
a=$(last); pid=$(of pid "$a")

save v2
wait_for 'word=new' "the new code arrives"
sleep 3
b=$(last)
if [ "$(of pid "$b")" = "$pid" ] && [ "$(of count "$b")" -gt "$(of count "$a")" ] && [ "$(of price "$b")" = 5 ]; then
  # Each counter is raised once in each round, so one that was kept is level with the counter of store.js.
  if [ "$(of kept "$b")" -ge "$(of count "$b")" ] || [ "$(of own "$b")" -ge "$(of count "$b")" ]; then k=yes; else k=partly; fi
else k=no; fi
if [ "$(of own "$b")" -ge "$(of count "$b")" ]; then plain="went on"; else plain="started again, from $(of own "$a") to $(of own "$b")"; fi
say keeps-state $k "the counter in store.js went on from $(of count "$a") to $(of count "$b"); a counter that Shop.purs hands on through import.meta.hot.data, with a foreign function of its own, went from $(of kept "$a") to $(of kept "$b"); a plain top level value $plain"
case ",$(of fresh "$b")," in *,discount,*) ;; *) fail "a new object has no new field" ;; esac
case ",$(of old "$b")," in
  *,discount,*) say new-fields yes "the object made before has the field" ;;
  *) say new-fields no "a new object has the field discount, the object made before has only $(of old "$b")" ;;
esac
if [ "$(of loop "$b")" = new ]; then say loop-moves-on yes "the running loop runs the new body"
else say loop-moves-on no "the running loop goes on with the old body"; fi

save misfit
wait_for 'word=misfit' "the changed type is answered"
m=$(last)
if [ "$(of type "$m")" = "$(of freshtype "$m")" ]; then
  say refuses-misfit yes "refused"
else
  say refuses-misfit no "accepted without a message: price is a $(of type "$m") in the object made before and a $(of freshtype "$m") in a new one"
fi

before=$(of count "$(last)")
save v1
wait_for 'word=old' "the version before arrives"
c=$(last)
[ "$(of pid "$c")" = "$pid" ] && [ "$(of count "$c")" -gt "$before" ] || fail "the counter started again"
say way-back partly "no command: saving the old file is one more update, the counter in store.js at $(of count "$c")"
