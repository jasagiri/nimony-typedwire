#!/bin/bash
# One process. "rescript watch" compiles src/Counter.res when it is saved, and Vite HMR with React
# Fast Refresh replaces the module. The variable NO_REPLACE=1 leaves the
# file alone, to see that the test then fails.
set -u
export PREFIX=${PREFIX:-$HOME/.cache/hot-reload}
export PATH=$PREFIX/rescript/node-26.15.1/bin:$PATH
ln -s "$PREFIX/rescript/modules/node_modules" node_modules
cp v1/Counter.res src/
rescript=$PWD/node_modules/.bin/rescript
echo "rescript: $(node -p 'require("./node_modules/rescript/package.json").version')"
$rescript build > build.out 2>&1 || { cat build.out >&2; exit 1; }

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
  cp "$1/Counter.res" src/Counter.res
}

$rescript watch > build.out 2>&1 &
BUILD=$!
node run.mjs > out 2>&1 &
NODE=$!
trap 'kill $NODE $BUILD 2>/dev/null' EXIT
wait_for 'word=old .*loop=old' "the program starts"
sed -n '/^node:\|^vite:/p' out
sleep 3
a=$(last); pid=$(of page "$a")

save v2
wait_for 'word=new' "the new code arrives"
sleep 3
b=$(last)
[ "$(of page "$b")" = "$(of page "$a")" ] || fail "the page was loaded again: not a hot update"
if [ "$(of page "$b")" = "$pid" ] && [ "$(of count "$b")" -gt "$(of count "$a")" ] && [ "$(of price "$b")" = 5 ]; then
  # A counter raised as often as the one elsewhere was kept only if it is level with it: one that started
  # again stays behind, however long the test waits.
  if [ "$(of handed "$b")" -ge "$(of count "$b")" ]; then k=yes; else k=partly; fi
else k=no; fi
say keeps-state $k "when the module hands its value on in import.meta.hot.data (through %raw): that counter went on from $(of handed "$a") to $(of handed "$b") and the one in React state from $(of count "$a") to $(of count "$b"); a plain ref of the module starts again ($(of own "$a") to $(of own "$b"))"
case ",$(of fresh "$b")," in *,discount,*) ;; *) fail "a new object has no new field" ;; esac
case ",$(of old "$b")," in
  *,discount,*) say new-fields yes "the object made before has the field" ;;
  *) say new-fields no "a new object has the field discount, the object made before has only $(of old "$b")" ;;
esac
if [ "$(of loop "$b")" = new ]; then say loop-moves-on yes "the running loop runs the new body"
elif [ "$(of again "$b")" = new ]; then say loop-moves-on no "a running while loop goes on with the old body; a loop that calls itself by name again after an await (globalThis.again()) does get the new one, but the event loop starts that round, so it does not count"
else say loop-moves-on no "the running async loop goes on with the old body"; fi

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
[ "$(of page "$c")" = "$pid" ] && [ "$(of count "$c")" -gt "$before" ] && [ "$(of handed "$c")" -ge "$(of count "$c")" ] || fail "the counter started again"
say way-back partly "no command: saving the old file is one more update, the counter in React state at $(of count "$c")"
