#!/bin/bash
# hotfpc with --no-restart answers the questions. A second run without the option shows
# what hotfpc does by default with a change that does not fit, on the lines "default:".
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
field() { tail -n 1 work/app.log 2>/dev/null | cut -d';' -f"$1"; }
lost() { echo "the new code did not arrive: $1" >&2; tail -n 30 work/hot.out >&2; tail -n 3 work/app.log >&2; kill "$run" 2>/dev/null; exit 1; }
wait_for() { # wait_for COMMAND...
    for i in $(seq 200); do "$@" && sleep 1 && return 0; sleep 0.1; done
    return 1
}
word_is() { [ "$(field 2)" = "$1" ]; }
needed() { [ "$(grep -c 'restart needed' work/hot.out)" -ge "$1" ]; }
save() { [ -n "$NOSWAP" ] || cp "$1"/*.pas work/; }
start() {
    rm -rf work && mkdir work && cp v1/*.pas host.pas state.pas work/
    (cd work && exec hotfpc "$@" > hot.out 2>&1) &
    run=$!
    wait_for word_is old || lost start
}
stop() { touch work/stop; wait "$run" 2>/dev/null; }

start --no-restart host.pas
echo "object pascal: fpc $(fpc -iV), $(hotfpc --version)"
pid=$(field 1); count=$(field 3); own=$(field 7)
save v2; wait_for word_is new || lost v2
now=$(field 3)
if [ "$(field 1)" = "$pid" ] && [ "$now" -gt "$count" ] && [ "$(field 7)" -gt "$own" ] && [ "$(field 4)" = price=5 ]; then a=yes; else a=no; fi
say keeps-state "$a" "the counter went on from $count to $now and the one of the replaced unit from $own to $(field 7), in the same process; the object has $(field 4)"
loop=$(field 6)

count=$(field 3)
save fields; wait_for needed 1 || lost fields
why=$(grep -m1 'restart needed' work/hot.out | sed 's/^.*restart needed/restart needed/')
if [ "$(field 1)" = "$pid" ] && [ "$(field 3)" -gt "$count" ] && [ "$(field 2)" = new ]; then
    say new-fields no "not swapped, the program keeps its old code: $why"
else
    say new-fields no "$(tail -n 1 work/app.log)"
fi

count=$(field 3)
save misfit; wait_for needed 2 || lost misfit
why=$(grep 'restart needed' work/hot.out | tail -n 1 | sed 's/^.*restart needed/restart needed/')
if [ "$(field 2)" = new ] && [ "$(field 3)" -gt "$count" ] && [ "$(field 4)" = price=5 ]; then
    say refuses-misfit yes "not swapped, the program goes on (without --no-restart it is started again, so new code never meets the old object): $why"
else
    say refuses-misfit no "$(tail -n 1 work/app.log)"
fi

count=$(field 3)
save v1; wait_for word_is old || lost way-back
if [ "$(field 1)" = "$pid" ] && [ "$(field 3)" -gt "$count" ]; then
    say way-back partly "no command for it: saving the old source swaps the old code in again, the counter goes on from $count to $(field 3)"
else
    say way-back no "the program was started again"
fi
stop

start host.pas
pid=$(field 1); count=$(field 3)
save fields; wait_for word_is fields || lost "default fields"
echo "default: after adding a field, process $pid with counter $count became process $(field 1) with counter $(field 3): $(grep -m1 'restart needed' work/hot.out | sed 's/^.*restart needed/restart needed/')"
stop

# the loop that calls itself: with -O2 fpc can make the call a jump
start --no-restart -O2 host.pas -- tail
save v2
if wait_for word_is new; then
    sleep 1
    mark=$(field 8)
    if [ "$mark" = new ]; then seen="moved into the new body"; else seen="went on with the old body"; fi
else
    kill -0 "$run" 2>/dev/null && lost tail
    wait "$run"; mark=; seen="ended its process with exit code $?"
fi
if [ "$loop" = new ]; then a=yes; elif [ "$mark" = new ]; then a=partly; else a=no; fi
say loop-moves-on "$a" "the running routine writes $loop; a routine that calls itself in tail position, compiled with -O2 and run on a 64 KB stack, $seen"
[ -z "$mark" ] || stop
