#!/bin/bash
# The compiled program Shop.fs runs inside FsiX.Daemon. The test evaluates other definitions of its
# functions, which FsiX patches in, and reads what the program writes. The variable NO_REPLACE=1
# evaluates nothing, to see that the test then fails.
set -u
HERE=$(pwd)
export PREFIX=${PREFIX:-$HOME/.cache/hot-reload}
export DOTNET_ROOT=$PREFIX/f-sharp/dotnet-10.0.405
export PATH=$DOTNET_ROOT:$PATH DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_CLI_HOME=$HERE/home
export NUGET_PACKAGES=$HERE/packages SEEN=$HERE/seen
: > seen
echo "dotnet: $(dotnet --version)"
echo "FsiX.Daemon: 0.1.4"
dotnet build > build.out 2>&1 || { cat build.out >&2; exit 1; }

setsid "$PREFIX/f-sharp/fsix-daemon-0.1.4/fsix-daemon" 127.0.0.1:0 > daemon.out 2>&1 &
DAEMON=$!
trap 'kill -TERM -- -$DAEMON 2>/dev/null; sleep 1; kill -KILL -- -$DAEMON 2>/dev/null' EXIT

say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
fail() { echo "$1" >&2; tail -n 5 seen >&2; tail -n 20 daemon.out >&2; exit 1; }
of() { echo "$2" | tr ' ' '\n' | sed -n "s/^$1=//p"; }
last() { tail -n 1 seen; }
wait_for() {
  local i
  for i in $(seq 300); do
    last | grep -q "$1" && return 0
    sleep 0.1
  done
  fail "did not happen: $2"
}

for i in $(seq 200); do grep -q 'Listening on' daemon.out && break; sleep 0.3; done
port=$(sed -n 's/^Listening on: 127.0.0.1:\([0-9]*\).*/\1/p' daemon.out)
[ -n "$port" ] || fail "the daemon does not listen"
. ./client.sh
exec 9<> "/dev/tcp/127.0.0.1/$port"
# change FILE: evaluates it; the reply is in $REPLY_TEXT.
change() {
  [ -n "${NO_REPLACE:-}" ] && { REPLY_TEXT=; return 0; }
  REPLY_TEXT=$(rpc_eval "$1") || fail "no reply for $1"
}

echo 'Shop.start ()' > start.fsx
REPLY_TEXT=$(rpc_eval start.fsx) || fail "the program does not start"
wait_for 'word=old .*loop=old' "the program starts"
sleep 2
a=$(last); pid=$(of pid "$a")

change v2/change.fsx
wait_for 'word=new' "the new code arrives"
sleep 3
b=$(last)
# A counter raised as often as the one elsewhere was kept only if it is level with it: one that started
# again stays behind, however long the test waits.
if [ "$(of pid "$b")" = "$pid" ] && [ "$(of count "$b")" -ge "$(of outside "$b")" ] && [ "$(of outside "$b")" -gt "$(of outside "$a")" ] && [ "$(of price "$b")" = 5 ]; then k=yes; else k=no; fi
say keeps-state $k "in the same process the counter of the replaced file went on from $(of count "$a") to $(of count "$b") and the one of Outside.fs from $(of outside "$a") to $(of outside "$b"), price $(of price "$b"); only the changed functions are evaluated"
patched=$(echo "$REPLY_TEXT" | grep -o '"reloadedMethods":\[[^]]*\]' | grep -c 'Shop.loop')
[ "$patched" = 1 ] || fail "FsiX did not say that it patched the loop"
echo 'printfn "%s" (Shop.down 10_000_000)' > deep.fsx
deep=$(rpc_eval deep.fsx) || fail "no reply about the deep recursion"
echo "$deep" | grep -q 'no stack overflow' || fail "two functions that call each other overflow: $deep"
if [ "$(of loop "$b")" = new ]; then l="yes"; lw="the running loop runs the new body"
elif [ "$(of again "$b")" = new ]; then l=partly; lw="only a loop made of functions that call each other by name, with tail calls on; a running while loop goes on with the old body although FsiX reports it as reloaded"
else l=no; lw="FsiX reports Shop.loop as reloaded, and the running loop goes on with the old body"; fi

change new-field/change.fsx
echo 'Shop.cart.discount' > q.fsx
q=$(rpc_eval q.fsx) || fail "no reply about the field"
if echo "$q" | grep -q 'does not define the field'; then
  say new-fields no "a type declared again is another type; the object made before has no field discount"
else
  echo "$q" | grep -q '"case":"ok"' || fail "unexpected reply: $q"
  say new-fields yes "the object made before has the field"
fi
say loop-moves-on $l "$lw"

before=$(of count "$(last)")
change v1/change.fsx
wait_for 'word=old' "the version before arrives"
sleep 1
c=$(last)
[ "$(of pid "$c")" = "$pid" ] && [ "$(of count "$c")" -gt "$before" ] && [ "$(of count "$c")" -ge "$(of outside "$c")" ] || fail "the counter started again"
way="no command: evaluating the old definitions again patches them in, the counter at $(of count "$c")"

change misfit/change.fsx
sleep 2
if echo "$REPLY_TEXT" | grep -q '"case":"error"' && echo "$REPLY_TEXT" | grep -q 'Shop\.Cart'; then
  now=$(of count "$(last)")
  sleep 1
  [ "$(of count "$(last)")" -gt "$now" ] || fail "the program stopped"
  say refuses-misfit yes "a type declared again is another type: a function that takes it does not compile against the object made before, and the program goes on"
else
  say refuses-misfit no "the function on the new type was accepted for the object made before"
fi
say way-back partly "$way"
