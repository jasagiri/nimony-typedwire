#!/bin/bash
# One process for all questions. got-reload installs the functions of shop.go again when it is saved.
set -u
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
die() { echo "$*" >&2; tail -n 25 /tmp/grl.log >&2; exit 1; }

echo "go: $(go env GOVERSION)"
echo "got-reload: 03e2925"

cd app
export GOPROXY=off GOFLAGS=-mod=mod
coproc P { exec got-reload run -v -p app/shop . 2>/tmp/grl.log; }
runner=$P_PID
trap 'kill $runner 2>/dev/null; pkill -f go-build 2>/dev/null' EXIT

receive() { read -r -t ${2:-20} REPLY <&"${P[0]}" || die "no answer $1"; }
ask() { echo "$1" >&"${P[1]}"; receive "to $1"; }
errors() { grep -c -e 'Eval error' -e 'Interpreter panicked' /tmp/grl.log; }

# save VERSION WORD: 0 when a new call runs it, 1 when got-reload reports an error instead.
save() {
  local seen; seen=$(errors)
  cp "../$1/shop.go" shop/shop.go
  for _ in $(seq 100); do
    sleep 0.3; ask step
    case $REPLY in *" $2 "*) return 0;; esac
    [ "$(errors)" -gt "$seen" ] && { sleep 1; ask step; case $REPLY in *" $2 "*) return 0;; esac; return 1; }
  done
  die "nothing happened after saving $1: $REPLY"
}

receive ready 300
for _ in $(seq 100); do grep -q "Reloader continuing" /tmp/grl.log && break; sleep 0.2; done
ask step; ask step
[ "$REPLY" = "2 old price=5" ] || die "before the change: $REPLY"
ask loop; [ "$REPLY" = old ] || die "the loop: $REPLY"

save v2 new || die "the new code did not arrive: $REPLY"
n=${REPLY%% *}
seen=$REPLY
ask elsewhere
if [ "$REPLY" != "$n" ] && [ "$n" -lt 3 ] && [ "$REPLY" -ge 3 ]; then say keeps-state partly "the counter of main went on, the one of the reloaded package started again: $seen"
elif [ "$n" = "$REPLY" ] && [ "$n" -ge 3 ] && [[ $seen == *" price=5" ]]; then say keeps-state yes "the counter of the reloaded package and the one of main both went on from 2 to $n in the new code, price is still 5"
else say keeps-state no "after the reload: $seen, the counter of main is $REPLY"; fi

ask loop
if [ "$REPLY" = new ]; then say loop-moves-on yes "the running loop writes new"
else say loop-moves-on no "new calls run the new code, the goroutine already in the loop still writes $REPLY"; fi

if save fields fields; then
  case $REPLY in *" discount=0") say new-fields yes "the object made before has discount=0";;
    *) say new-fields no "after the reload: $REPLY";; esac
else
  say new-fields no "the reload is refused, the type keeps its old fields: $(grep -m1 -o '[^ ]*undefined.*' /tmp/grl.log)"
fi

if save misfit misfit; then typed="accepted ($REPLY)"; refused=no; else typed="refused"; refused=yes; fi
if save misfit-print misfit-print; then
  printed="one that only prints it is accepted: ${REPLY#* }"; accepted=yes
else printed="one that only prints it is refused too"; accepted=no; fi
case $refused$accepted in
  yesno) say refuses-misfit yes "both new bodies were refused and the old code went on";;
  yesyes) say refuses-misfit partly "a new body that does not type-check against the old type is refused; $printed";;
  *) say refuses-misfit no "$typed; $printed";;
esac

before=${REPLY%% *}
save v1 old || die "the old source did not arrive again: $REPLY"
n=${REPLY%% *}
if [ "$n" -gt "$before" ]; then say way-back partly "got-reload has no revert; only loading the old source again, which ran the old code with the counter going on at $n"
else say way-back no "the old source ran again, but the counter was at $before and is now $n"; fi
