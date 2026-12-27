#!/bin/bash
# One process for all questions. The program calls performCodeReload() when told to.
set -u
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
die() { echo "$*" >&2; cat run.log build.log >&2; exit 1; }

echo "nim: $(nim --version | head -n 1 | grep -o '[0-9]*\.[0-9]*\.[0-9]*')"

# The running program file is removed first, or the linker cannot write it (ETXTBSY).
build() { (rm -f app/main && cd app && nim c --hints:off --hotCodeReloading:on --mm:orc --threads:off main.nim) >build.log 2>&1; }

start() {
  coproc P { cd app && LD_LIBRARY_PATH=. exec ./main 2>../run.log; }
  pid=$P_PID
}
trap 'kill $pid 2>/dev/null' EXIT

receive() { read -r -t 30 REPLY <&"${P[0]}"; }
send() { echo "$1" >&"${P[1]}"; }
ask() { send "$1"; receive || die "no answer to $1"; }
# save VERSION: rebuild from that version while the program runs.
save() { sleep 1; cp "$1/logic.nim" app/logic.nim; build || die "$1 does not build"; }
# stops VERSION: saves it and reloads. 0 when the program ends instead of taking it over.
stops() {
  save "$1"; send reload
  if receive; then return 1; fi
  wait $pid 2>/dev/null
  why=$(grep -o 'the type of global.*' run.log | sed "s/'shop_[^']*'/shop/; s/ in module '[^']*'//")
  return 0
}

start
ask step; ask step
[ "$REPLY" = "2 old held=3 price=5 stock=7" ] || die "before the change: $REPLY"

save v2
ask reload; ask step
case $REPLY in *" new "*) ;; *) die "the new code did not arrive: $REPLY";; esac
seen=$REPLY
ask elsewhere
if [ "$REPLY" != 3 ]; then die "the counter of main: $REPLY"
elif [[ $seen == "3 new held=3 price=5 stock=7" ]]; then say keeps-state yes "the counter of the reloaded module and the one of main both went on from 2 to 3 in the new code, price is still 5"
elif [[ $seen != 3\ * ]]; then say keeps-state partly "the counter of main went on, the one of the reloaded module did not: $seen"
else say keeps-state no "after the reload: $seen"; fi

save v1
ask reload; ask step
[[ $REPLY == "4 old "* ]] || die "the old source did not arrive again: $REPLY"
say way-back partly "there is no revert; only loading the old source again, which ran the old code with the counter going on at 4"

# A loop that is on the stack while its body is reloaded.
send loop; send x
receive || die "no answer from the loop"
[[ $REPLY == "body=old called=old round=1" ]] || die "the loop: $REPLY"
save loop
send reload
if receive; then
  case $REPLY in
    "body=third "*) say loop-moves-on yes "the running loop runs the new body";;
    *) say loop-moves-on no "a loop that reloads from inside keeps its old body, and a proc it calls is old too: $REPLY";;
  esac
  send end; receive; ask step
  case $REPLY in *" third "*) ;; *) die "after the loop: $REPLY";; esac
else
  say loop-moves-on no "the program ended when it reloaded from inside the loop: $(tail -n 1 run.log)"
  die "no process left for the next question"
fi

# The changes of a type come last, because the program ends.
if stops fields; then
  say new-fields no "the program ends at the reload: $why"
else
  ask step
  case $REPLY in *" discount=0") say new-fields yes "the object made before has discount=0";;
    *) say new-fields no "after the reload: $REPLY";; esac
fi

cp v1/logic.nim app/logic.nim; build || die "v1 does not build"
start
ask step
# First the type of an object that only a RootRef global refers to.
save misfit-base
send reload
if receive && send step && receive; then
  case $REPLY in *" base "*) base="an object that only a RootRef refers to is not checked: its int32 3 is read as a float32, ${REPLY#* base }"; baseRefused=no;;
    *) die "misfit-base: $REPLY";; esac
  cp v1/logic.nim app/logic.nim
  kill $pid; wait $pid 2>/dev/null
  build || die "v1 does not build"
  start
  ask step
else
  base="an object that only a RootRef refers to is checked too"; baseRefused=yes
  wait $pid 2>/dev/null
  cp v1/logic.nim app/logic.nim; build || die "v1 does not build"
  start
  ask step
fi
# Then the type of an object behind a global of a ref type.
if stops misfit; then
  if [ $baseRefused = yes ]; then say refuses-misfit yes "the new code never meets the old object, because the program ends: $why"
  else say refuses-misfit partly "a changed type that a global shows ends the program ($why); $base"; fi
else
  ask step
  case $REPLY in *" misfit "*) say refuses-misfit no "accepted: ${REPLY#* misfit }; $base";;
    *) say refuses-misfit partly "refused behind the global, the old code goes on: $REPLY; $base";; esac
fi
