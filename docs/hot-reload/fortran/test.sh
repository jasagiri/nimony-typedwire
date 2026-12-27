#!/bin/bash
# One process for all questions, until the last step, which closes a library with a thread in it.
set -u
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
die() { echo "$*" >&2; exit 1; }

echo "gfortran: $(gfortran -dumpfullversion)"

coproc P { exec ./host; }
pid=$P_PID
trap 'kill $pid 2>/dev/null' EXIT

ask() { echo "$1" >&"${P[1]}"; read -r -t 20 REPLY <&"${P[0]}" || die "no answer to $1"; }
# swap VERSION: what the practice does, load the new library and close the old one.
swap() { ask "load $1"; [ "$REPLY" = loaded ] || die "load $1: $REPLY"; ask close; }

ask step; ask step
[ "$REPLY" = "2 old calls=2 price=5" ] || die "before the change: $REPLY"

swap v2
ask step
case $REPLY in *" new "*) ;; *) die "the new code did not arrive: $REPLY";; esac
seen=$REPLY n=${REPLY%% *}
calls=${seen##*calls=}; calls=${calls%% *}
if [ "$n" != 3 ] || [[ $seen != *" price=5 "* ]]; then say keeps-state no "after the reload: $seen"
elif [ "$calls" = 3 ]; then say keeps-state yes "the counter went on from 2 to 3 in the new code, price is still 5"
else say keeps-state partly "the state the host owns went on (counter 3, price 5); a variable of the library started again (it says $calls)"; fi
discount=${seen##*discount=}
if [ "$discount" = 0 ]; then say new-fields yes "the object made before has discount=0"
else say new-fields no "no field was added: the new code reads discount=$discount, the value of the variable behind the object"; fi

swap misfit
ask step
case $REPLY in *" misfit "*) say refuses-misfit no "accepted: the integer 5 is read as a real, price=${REPLY##*price=}";;
  *) die "misfit was loaded but does not run: $REPLY";; esac

swap v1
ask step
case $REPLY in *" old "*) ;; *) die "the old library did not arrive again: $REPLY";; esac
if [ "${REPLY%% *}" = 5 ]; then say way-back partly "the practice has no revert; only loading the older library, which ran the old code with the counter going on at 5"
else say way-back no "the old library ran again, but the counter did not go on: $REPLY"; fi

# The loop: a thread stays in v1 while v2 is loaded next to it.
ask start; ask loop; [ "$REPLY" = old ] || die "the loop: $REPLY"
ask "load v2"
ask step
case $REPLY in *" new "*) ;; *) die "the new code did not arrive: $REPLY";; esac
ask loop
before=$REPLY
echo close >&"${P[1]}"
if read -r -t 10 REPLY <&"${P[0]}"; then after="the process went on"
else wait $pid; after="closing the old library under it ended the process (exit code $?)"; fi
if [ "$before" = new ]; then say loop-moves-on yes "the running loop writes new"
else say loop-moves-on no "new calls run the new library, the thread in the loop still writes $before; $after"; fi
