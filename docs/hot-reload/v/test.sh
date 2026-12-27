#!/bin/bash
# One process for all questions. v -live rebuilds the @[live] functions when shop.v is saved.
set -u
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
die() { echo "$*" >&2; cat shop.log >&2; exit 1; }

echo "v: $(v version | cut -d' ' -f2-)"

coproc P { exec app/shop 2>shop.log; }
pid=$P_PID
trap 'kill $pid 2>/dev/null' EXIT

ask() { echo "$1" >&"${P[1]}"; read -r -t 30 REPLY <&"${P[0]}" || die "no answer to $1"; }
# save VERSION WORD: saves it and asks until a new call runs it. Fails if none does.
save() {
  sleep 1; cp "$1/shop.v" app/shop.v
  for _ in $(seq ${3:-120}); do
    sleep 0.5; ask step
    case $REPLY in *" $2 "*) return 0;; esac
  done
  return 1
}

sleep 1
ask step; ask step
[ "$REPLY" = "2 old calls=2 price=5" ] || die "before the change: $REPLY"
ask start; ask loop; [ "$REPLY" = old ] || die "the loop: $REPLY"

save v2 new || die "the new code did not arrive: $REPLY"
n=${REPLY%% *}
calls=${REPLY##*calls=}; calls=${calls%% *}
if [ "$n" -lt 3 ] || [[ $REPLY != *" price=5 "* ]]; then say keeps-state no "after the reload: $REPLY"
elif [ "$calls" = "$n" ]; then say keeps-state yes "the counter went on from 2 to $n in the new code, price is still 5"
else say keeps-state partly "the object on the heap went on (counter $n, price 5); a global that counted the same calls says $calls"; fi
discount=${REPLY##*discount=}
if [ "$discount" = 0 ]; then say new-fields yes "the object made before has discount=0"
else say new-fields no "no field was added: the new code reads discount=$discount, the value of the variable behind the object"; fi

ask loop
case $REPLY in
  new) loop="a loop that calls a live function runs the new body of that function";;
  *) loop="a loop that calls a live function still writes $REPLY";;
esac
outer=$REPLY

if save misfit misfit; then
  say refuses-misfit no "accepted: the int 5 is read as an f32, price=${REPLY##*price=}"
else
  case $REPLY in *" new "*) say refuses-misfit yes "refused: $(tail -n 1 shop.log)";;
    *) die "after the misfit: $REPLY";; esac
fi

before=${REPLY%% *}
save v1 old || die "the old source did not arrive again: $REPLY"
n=${REPLY%% *}
[ "$n" -gt "$before" ] || die "the counter started again: $REPLY"
say way-back partly "v -live has no revert; only loading the old source again, which ran the old code with the counter going on at $n"

# Last: a live function that never returns.
ask start-live; sleep 1
cp v3/shop.v app/shop.v; sleep 10
echo step >&"${P[1]}"
if read -r -t 10 REPLY <&"${P[0]}"; then
  case $REPLY in *" third "*) inside="a save made while a live function loops forever is still applied";;
    *) inside="while a live function loops forever, a later save is not applied ($REPLY)";; esac
else
  inside="while a live function loops forever, the next call of a live function never returns"
fi
# What a loop calls does not count; the body of the loop itself is in no live function, or in one that never returns.
say loop-moves-on no "$loop, but not a body of its own; $inside"
