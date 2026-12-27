#!/bin/bash
# One process for all questions. libpulp patches it while it runs.
set -u
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
die() { echo "$*" >&2; exit 1; }

coproc P { LD_PRELOAD=/usr/lib64/libpulp.so.0 exec ./main; }
pid=$P_PID
trap 'kill $pid 2>/dev/null' EXIT

# ask WHAT: the answer is in $REPLY
ask() { echo "$1" >&"${P[1]}"; read -r -t 20 REPLY <&"${P[0]}" || die "no answer to $1"; }
trigger() { ulp trigger -p $pid "$@" >ulp.log 2>&1; }

echo "gcc: $(gcc -dumpfullversion)"
echo "libpulp: $(rpm -q --qf '%{VERSION}-%{RELEASE}' libpulp-tools)"

ask step; ask step
case $REPLY in "2 old") ;; *) die "before the patch: $REPLY";; esac
ask loop; [ "$REPLY" = old ] || die "the loop: $REPLY"

trigger v2.so || die "v2 was not applied: $(cat ulp.log)"
ask step; seen=$REPLY
case $seen in *" new "*) ;; *) die "the new code did not arrive: $seen";; esac
ask elsewhere; outside=$REPLY
if [ "$outside" != 3 ] || [[ $seen != *" price=5 "* ]]; then say keeps-state no "after the patch: $seen, the counter of main.c is $outside"
elif [ "${seen%% *}" = 3 ]; then say keeps-state yes "the counter of the patched library and the one of main.c both went on from 2 to 3 in the new code, price is still 5"
else say keeps-state partly "the counter of main.c went on, the one of the patched library did not: $seen"; fi
discount=${seen##*discount=}
if [ "$discount" = 0 ]; then say new-fields yes "the object made before has discount=0"
else say new-fields no "no field was added: the new code reads discount=$discount, the value of the variable behind the object"; fi

ask loop
if [ "$REPLY" = new ]; then say loop-moves-on yes "the running loop writes new"
else say loop-moves-on no "new calls run the new code, the thread already in the loop still writes $REPLY"; fi

if trigger misfit.so; then
  ask step
  case $REPLY in *" misfit "*) say refuses-misfit no "accepted: the int 5 is read as a float, ${REPLY#* misfit }";;
    *) die "misfit was applied but does not run: $REPLY";; esac
else
  ask step
  case $REPLY in *" new "*) say refuses-misfit yes "refused: $(tail -n 1 ulp.log)";;
    *) die "after the refusal: $REPLY";; esac
fi

trigger --revert-all=libshop.so || die "revert failed: $(cat ulp.log)"
ask step
n=${REPLY%% *}
if [ "${REPLY#* }" = old ] && [ "$n" = 5 ]; then say way-back yes "ulp trigger --revert-all: the old code runs again, the counter is at $n"
else say way-back no "after the revert: $REPLY"; fi
