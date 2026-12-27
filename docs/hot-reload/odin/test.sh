#!/bin/bash
# One process for all questions. The host of the hot reload template watches build/hot_reload/game.so.
set -u
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
die() { echo "$*" >&2; cat host.log >&2; exit 1; }

echo "odin: $(odin version | awk '{print $NF}')"
echo "template: odin-raylib-hot-reload-game-template 901bb85"

# The host writes its own messages to stdout too; only answers of the game start with a digit or a word below.
coproc P { exec ./host.bin 2>host.log; }
pid=$P_PID
trap 'kill $pid 2>/dev/null' EXIT

ask() { echo "$1" >&"${P[1]}"; read -r -t 20 REPLY <&"${P[0]}" || die "no answer to $1"; }
# swap VERSION: put the library where the host watches, and let one update pass so that it looks.
swap() { sleep 1; cp "variants/$1.so" build/hot_reload/tmp.so && mv build/hot_reload/tmp.so build/hot_reload/game.so; ask tick; }

ask step; ask step
[ "$REPLY" = "2 old calls=2 price=5" ] || die "before the change: $REPLY"
ask start; ask loop; [ "$REPLY" = old ] || die "the loop: $REPLY"

swap v2
ask step
case $REPLY in *" new "*) ;; *) die "the new code did not arrive: $REPLY";; esac
calls=${REPLY##*calls=}; calls=${calls%% *}
if [[ $REPLY != "3 new "*" price=5" ]]; then say keeps-state no "after the reload: $REPLY"
elif [ "$calls" = 3 ]; then say keeps-state yes "the counter went on from 2 to 3 in the new code, price is still 5"
else say keeps-state partly "the game memory went on (counter 3, price 5); a global of the library started again (it says $calls)"; fi

ask loop
if [ "$REPLY" = new ]; then say loop-moves-on yes "the running loop writes new"
else say loop-moves-on no "new calls run the new library, the thread in the loop still writes $REPLY"; fi

swap misfit
ask step
case $REPLY in *" misfit "*) misfit="an i32 changed to f32 is accepted and 5 reads as ${REPLY##*price=}";;
  *) die "misfit: $REPLY";; esac
# Answered below, after the change that changes the size.

swap v1
ask step
case $REPLY in *" old "*) ;; *) die "the old library did not arrive again: $REPLY";; esac
if [ "${REPLY%% *}" = 5 ]; then say way-back partly "the template has no revert; only loading the older library, which ran the old code with the counter going on at 5"
else say way-back no "the old library ran again, but the counter did not go on: $REPLY"; fi

swap padded
ask step
case $REPLY in "6 padded "*" price=5 discount="*) padded=${REPLY##*discount=};; *) die "padded: $REPLY";; esac

# A change of size restarts the state.
swap grown
ask step
case $REPLY in *" grown "*) ;; *) die "the new code did not arrive: $REPLY";; esac
if [ "$padded" = 0 ] || [[ $REPLY == "7 grown "*" price=5 discount=0" ]]; then
  say new-fields yes "the object made before has discount=0"
else
  say new-fields no "a field that fits in the padding reads the variable behind the object ($padded); one that makes the game memory grow starts the state again ($REPLY)"
fi

# A changed type that also changes the size, in a new process without the loop thread.
kill $pid; wait $pid 2>/dev/null
cp variants/v1.so build/hot_reload/game.so
coproc P { exec ./host.bin 2>>host.log; }
pid=$P_PID
ask step; ask step
[ "$REPLY" = "2 old calls=2 price=5" ] || die "the second process: $REPLY"
swap wider
ask step
case $REPLY in "1 wider "*) say refuses-misfit partly "refused only when the size of the game memory changes (i32 to i64: the state starts again, so the new code never meets it); $misfit";;
  *" wider "*) say refuses-misfit no "$misfit; an i64 is accepted too: $REPLY";;
  *) die "wider: $REPLY";; esac
