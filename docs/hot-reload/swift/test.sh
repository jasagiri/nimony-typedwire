#!/bin/bash
# Dynamic replacement (@_dynamicReplacement): each new version is compiled to a library
# against the running program's module and loaded with dlopen.
set -u
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
rm -rf work && mkdir work && cp -r main.swift v1 v2 back fields misfit work/ && cd work
swiftc -emit-library -emit-module -module-name Shop -O v1/Shop.swift -o libShop.so || exit 1
swiftc main.swift -I . -L . -lShop -o host -Xlinker -rpath -Xlinker "$PWD" || exit 1
compile() { swiftc -emit-library -module-name "Patch_$1" "$1/Patch.swift" -O -I . -L . -lShop -o "lib$1.so" > "$1.log" 2>&1; }
./host > app.log 2>&1 &
run=$!
field() { tail -n 1 app.log 2>/dev/null | cut -d';' -f"$1"; }
lost() { echo "the new code did not arrive: $1" >&2; tail -n 5 app.log >&2; cat ./*.log | head -n 30 >&2; kill $run; exit 1; }
until_word() {
    for i in $(seq 200); do [ "$(field 2)" = "$1" ] && sleep 1 && return 0; sleep 0.1; done
    return 1
}
load() {
    [ -n "${NOSWAP:-}" ] && return
    compile "$1" || lost "$1"
    echo "./lib$1.so" > load
}
until_word old || lost start
echo "swift: $(swiftc --version 2>&1 | grep -m1 'Swift version')"

pid=$(field 1); count=$(field 3); ticks=$(field 6)
load v2; until_word new || lost v2
now=$(field 3)
if [ "$(field 1)" = "$pid" ] && [ "$now" -gt "$count" ] && [ "$(field 6)" -gt "$ticks" ] && [ "$(field 4)" = 5 ]; then a=yes; else a=no; fi
say keeps-state "$a" "the counter of the replaced file went on from $count to $now and the one of the program from $ticks to $(field 6), in the same process; the object has price $(field 4)"
loop=$(field 5)
./host tail > tail.log 2>&1
rc=$?
mark=$(tail -n 1 tail.log)
if [ "$loop" = new ]; then a=yes; elif [ $rc = 0 ] && [ "$mark" = 2 ]; then a=partly; else a=no; fi
case "$rc:$mark" in
    0:2) seen="moved into the new body and kept running" ;;
    0:1) seen="went on with the old body" ;;
    *) seen="ended its process with exit code $rc" ;;
esac
say loop-moves-on "$a" "the running while loop writes $loop; a loop written as a call of itself, compiled with -O and run on a 64 KB stack, $seen"

count=$(field 3)
if compile fields; then
    say new-fields partly "the patch compiled: inspect it"
else
    say new-fields no "a patch cannot add a stored property: $(grep -m1 'error:' fields.log | sed 's/^.*error: //')"
fi
if compile misfit; then
    echo "./libmisfit.so" > load
    sleep 1
    if [ ! -e load ] && ! grep -q dlopen: app.log && [ "$(field 3)" -gt "$count" ] && [ "$(field 4)" = 5 ]; then
        say refuses-misfit partly "a patch cannot change a stored property, but nothing says so: a patch that declares price as a String compiled and loaded without a message, and the program goes on with price $(field 4)"
    else
        say refuses-misfit no "after loading the patch with another type of price: $(tail -n 1 app.log)"
    fi
else
    say refuses-misfit yes "the patch does not compile and the program goes on: $(grep -m1 'error:' misfit.log | sed 's/^.*error: //')"
fi

count=$(field 3)
load back; until_word old || lost back
now=$(field 3)
if [ "$(field 1)" = "$pid" ] && [ "$now" -gt "$count" ]; then
    say way-back partly "no command for it: a further replacement with the old body runs the old code, the counter goes on from $count to $now"
else
    say way-back no "the program did not go on"
fi
touch stop; wait $run
