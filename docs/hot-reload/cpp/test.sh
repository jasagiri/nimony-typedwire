#!/bin/bash
# One process for all questions. jet-live compiles shop.cpp when it is saved and patches the process.
set -u
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
die() { echo "$*" >&2; tail -n 15 jet.log >&2; exit 1; }

coproc P { exec app/build/shop 2>jet.log; }
pid=$P_PID
trap 'kill $pid 2>/dev/null' EXIT

receive() { read -r -t 60 REPLY <&"${P[0]}" || die "no answer $1"; }
ask() { echo "$1" >&"${P[1]}"; receive "to $1"; }

# save VERSION WORD: saves it and reloads until a new call runs it. Fails if none does.
save() {
  sleep 1; cp "$1/shop.cpp" app/shop.cpp
  for _ in $(seq 20); do
    sleep 1; ask reload; ask step
    case $REPLY in *" $2 "*) return 0;; esac
  done
  return 1
}

echo "g++: $(g++ -dumpfullversion)"
echo "jet-live: $(git -c safe.directory=/opt/jet-live -C /opt/jet-live rev-parse --short HEAD)"

receive ready
ask step; ask step
[ "$REPLY" = "2 old tally=2,2 price=7" ] || die "before the change: $REPLY"
ask loop; [ "$REPLY" = old ] || die "the loop: $REPLY"

save v2 new || die "the new code did not arrive: $REPLY"
seen=$REPLY
n=${seen%% *}
# step counts and raises the price of the object by one, so both show whether they were kept.
price=${seen##*price=}; price=${price%% *}
kept=$([ "$price" = $((n + 5)) ] && echo yes || echo no)
tally=${seen##*tally=}; tally=${tally%% *}
# The counter of main.cpp counted the same calls as the one of shop.cpp.
ask elsewhere; [ "$REPLY" = "$n" ] || die "the counter of main.cpp: $REPLY, not $n"
if [ "$n" -lt 3 ] || [ $kept = no ]; then say keeps-state no "after the reload the counter is $n and the price is $price"
elif [ "$tally" = "$n,$n" ]; then say keeps-state yes "the counter went on from 2 to $n in the new code, and the price from 7 to $price"
else say keeps-state partly "the counters of main.cpp and shop.cpp and the global object went on (price $price); of a static struct that counted the same calls only the first member did: $tally after $n calls"; fi
discount=${seen##*discount=}
if [ $kept = yes ] && [ "$discount" = 0 ]; then say new-fields yes "the object made before has price=$price and discount=0"
elif [ $kept = yes ]; then say new-fields no "no field was added: the new code reads discount=$discount, the value of the variable behind the object"
else say new-fields no "the object was not kept: price=$price, discount=$discount"; fi

ask loop
if [ "$REPLY" = new ]; then say loop-moves-on yes "the running loop writes new"
else say loop-moves-on no "new calls run the new code, the thread already in the loop still writes $REPLY"; fi

if save misfit misfit; then
  say refuses-misfit no "accepted: the int 5 is read as a float, price=${REPLY##*price=}"
else
  case $REPLY in *" new "*) say refuses-misfit yes "refused: $(grep -i error jet.log | tail -n 1)";;
    *) die "after the misfit: $REPLY";; esac
fi

before=${REPLY%% *}
save v1 old || die "the old source did not arrive again: $REPLY"
n=${REPLY%% *}
if [ "$n" -gt "$before" ]; then say way-back partly "jet-live has no revert; only loading the old source again, which ran the old code with the counter going on at $n"
else say way-back no "the old source ran again, but the counter was at $before and is now $n"; fi
