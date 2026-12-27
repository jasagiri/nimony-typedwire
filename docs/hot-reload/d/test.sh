#!/bin/bash
# One process for all questions, until the last step, where the library under a running loop is unloaded.
set -u
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
die() { echo "$*" >&2; cat host.log >&2; exit 1; }

echo "ldc: $(ldc2 --version | head -n 1 | grep -o '1\.[0-9]*\.[0-9]*')"
echo "reloaded: 8752638"

coproc P { exec bin/host 2>host.log; }
pid=$P_PID
trap 'kill $pid 2>/dev/null' EXIT

ask() { echo "$1" >&"${P[1]}"; read -r -t 20 REPLY <&"${P[0]}" || die "no answer to $1"; }
save() { sleep 1; cp "variants/$1.so" lib/game.so; sleep 1; }
# step, without what ReloadeD itself prints
step() { ask step; }

step; step
[ "$REPLY" = "2 old calls=2 price=5" ] || die "before the change: $REPLY"

save v2; step
case $REPLY in *" new "*) ;; *) die "the new code did not arrive: $REPLY";; esac
calls=${REPLY##*calls=}; calls=${calls%% *}
if [[ $REPLY != "3 new "*" price=5 "* ]]; then say keeps-state no "after the reload: $REPLY"
elif [ "$calls" = 3 ]; then say keeps-state yes "the counter went on from 2 to 3 in the new code, price is still 5"
else say keeps-state partly "the data the host owns went on (counter 3, price 5); a global of the library started again (it says $calls)"; fi
discount=${REPLY##*discount=}
if [ "$discount" = 0 ]; then say new-fields yes "the object made before has discount=0"
else say new-fields no "no field was added: the new code reads discount=$discount, the value of the variable behind the object"; fi

save misfit; step
case $REPLY in *" misfit "*) say refuses-misfit no "accepted: the int 5 is read as a float, ${REPLY##* }";;
  *) die "misfit: $REPLY";; esac

save v1; step
case $REPLY in *" old "*) ;; *) die "the old library did not arrive again: $REPLY";; esac
if [ "${REPLY%% *}" = 5 ]; then say way-back partly "ReloadeD has no revert; only loading the older library, which ran the old code with the counter going on at 5"
else say way-back no "the old library ran again, but the counter did not go on: $REPLY"; fi

# The loop.
ask start; ask loop; [ "$REPLY" = old ] || die "the loop: $REPLY"
save v2
# try WHAT: ask, but the process may be gone.
try() { echo "$1" >&"${P[1]}" 2>/dev/null && read -r -t 10 REPLY <&"${P[0]}"; }
if try step; then
  case $REPLY in *" new "*) ;; *) die "the new code did not arrive: $REPLY";; esac
  arrived="the new library was loaded"
else die "the new code did not arrive"; fi
if try loop; then
  if [ "$REPLY" = new ]; then say loop-moves-on yes "the running loop writes new"
  else say loop-moves-on no "new calls run the new library, the thread in the loop still writes $REPLY"; fi
else
  wait $pid; code=$?
  say loop-moves-on no "new calls ran the new library, then the thread in the loop, whose library ReloadeD had unloaded, ended the process (exit code $code)"
fi
