#!/bin/bash
# Compose Hot Reload (explicit mode) answers the questions: the program is started with hotRun
# and each new version of Shop.kt is brought in with the reload task.
set -e
# The first run is made while the image is built and fills the caches; later runs need no network.
net=; [ -d "$HOME/.gradle/caches" ] && [ -f .built ] && net=--offline
rm -rf stop app.log src build/classes
mkdir -p src/main/kotlin && cp Main.kt v1/Shop.kt src/main/kotlin/

last() { tail -n 1 app.log 2>/dev/null; }
field() { last | cut -d';' -f"$1"; }
until_word() {
    for i in $(seq ${WAIT:-600}); do
        [ "$(field 2)" = "$1" ] && sleep 1 && return
        sleep 0.2
    done
    echo "the new code did not arrive: $1" >&2; tail -n 40 gradle.log reload.log >&2; exit 1
}
reload() {
    [ -n "$NOSWAP" ] && return
    cp "$1/Shop.kt" src/main/kotlin/
    gradle $net -q reload > reload.log 2>&1 || true
}
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }

gradle $net -q compileKotlin > gradle.log 2>&1
gradle $net -q hotRun --mainClass MainKt >> gradle.log 2>&1 &
WAIT=3000 until_word old
pid=$(field 1); count=$(field 3); total=$(field 4)
echo "kotlin: 2.5.0, Compose Hot Reload 1.3.0, $(java -version 2>&1 | tail -n 1)"

reload v2
until_word new
now=$(field 3); tot=$(field 4); obj=$(field 5); fresh=$(field 6)
if [ "$(field 1)" = "$pid" ] && [ "$now" -gt "$count" ] && [[ $obj == *price=5* ]]; then a=yes; else a=no; fi
say keeps-state "$a" "the counter went on from $count to $now, a top-level value of the replaced file from $total to $tot, the old object has $obj"
[[ $fresh == *discount=1* ]] || { echo "a new object has no discount: $fresh" >&2; exit 1; }
if [[ $obj == *discount=* ]]; then
    say new-fields yes "the old object has $obj, a new one $fresh"
else
    say new-fields no "the old object has $obj, a new one $fresh"
fi
loop=$(field 7)
if [ "$loop" = new ]; then a=yes; else a=no; fi
say loop-moves-on "$a" "the running loop writes $loop"

count=$(field 3)
reload misfit
for i in $(seq 100); do [ "$(field 2)" = misfit ] && break; sleep 0.2; done
sleep 1
word=$(field 2)
if [ "$word" = misfit ]; then
    say refuses-misfit no "accepted: the old object has $(field 5), a new one $(field 6)"
elif [ "$word" = new ] && [ "$(field 3)" -gt "$count" ]; then
    say refuses-misfit yes "refused, the program goes on with the version before"
else
    say refuses-misfit partly "not applied, the program is now at: $(last)"
fi

count=$(field 3)
reload v1
until_word old
now=$(field 3)
if [ "$(field 1)" = "$pid" ] && [ "$now" -gt "$count" ]; then
    say way-back partly "no rollback of its own: restoring the source and reloading runs the old code, the counter goes on from $count to $now"
else
    say way-back no "the counter did not go on: $count, $now"
fi
touch stop
wait || true
touch .built
