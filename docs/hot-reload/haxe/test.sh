#!/bin/bash
# hl --hot-reload with hl.Api.checkReload() answers the questions, with HashLink 1.16.
# The same test with the VM of the master branch follows, on lines that start with "master:".
run() {
    vm=$1; lib=$2
    rm -rf stop app.log app.hl work && mkdir work
    build() { cp "$1"/*.hx Main.hx Probe.hx work/ && haxe -cp work -main Main -hl next.hl && sleep 1.1 && mv next.hl app.hl; }
    build v1 || exit 1
    LD_LIBRARY_PATH=$lib "$vm" --hot-reload app.hl > vm.log 2>&1 &
    vmpid=$!
    field() { tail -n 1 app.log 2>/dev/null | cut -d';' -f"$1"; }
    until_word() {
        for i in $(seq 100); do
            [ "$(field 2)" = "$1" ] && sleep 1 && return 0
            kill -0 $vmpid 2>/dev/null || return 1
            sleep 0.2
        done
        return 1
    }
    reload() { [ -n "$NOSWAP" ] || build "$1"; }
    lost() { echo "the new code did not arrive: $1" >&2; tail -n 2 app.log >&2; head -n 20 vm.log >&2; kill $vmpid 2>/dev/null; exit 1; }
    say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }

    until_word old || lost start
    count=$(field 3); total=$(field 4)
    reload v2; until_word new || lost v2
    now=$(field 3); obj=$(field 5); fresh=$(field 6)
    if [ "$now" -gt "$count" ] && [[ $obj == *price=5* ]]; then a=yes; else a=no; fi
    say keeps-state "$a" "the counter went on from $count to $now, a static of the replaced class from $total to $(field 4), the old object has $obj"
    [[ $fresh == *discount=1* ]] || echo "note: a new object has $fresh"
    if [[ $obj == *discount=* ]]; then say new-fields yes "the old object has $obj, a new one $fresh"
    else say new-fields no "the reload is taken without an error, but the old object has $obj, a new one $fresh"; fi
    if [ "$(field 7)" = new ]; then a=yes; else a=no; fi
    say loop-moves-on "$a" "the running loop writes $(field 7)"

    count=$(field 3)
    reload misfit; until_word misfit
    sleep 1
    if ! kill -0 $vmpid 2>/dev/null; then
        say refuses-misfit no "the VM ended after the reload: $(grep -m1 . <(tail -n 3 vm.log))"
        say way-back no "the VM ended with the change of the type, nothing to go back to"
        return
    fi
    word=$(field 2)
    said=$(grep -i -m1 -E "changed|cannot|fail|error" vm.log)
    if [ "$word" = misfit ]; then say refuses-misfit no "not refused, the new code runs: the old object has $(field 5), a new one $(field 6); the VM says: ${said:-nothing}"
    elif [ "$word" = new ] && [ "$(field 3)" -gt "$count" ]; then say refuses-misfit yes "refused, the program goes on; the VM says: ${said:-nothing}"
    else say refuses-misfit partly "the program is at: $(tail -n 1 app.log); the VM says: ${said:-nothing}"; fi

    count=$(field 3)
    reload v1
    if until_word old && [ "$(field 3)" -gt "$count" ]; then
        say way-back partly "no rollback of its own: compiling the first version again and reloading runs the old code, the counter goes on from $count to $(field 3)"
    else
        say way-back no "the old code did not come back: $(tail -n 1 app.log)"
    fi
    touch stop; wait $vmpid
}
echo "haxe: $(haxe --version), HashLink $(/opt/hl/hl --version)"
run /opt/hl/hl /opt/hl
(run /opt/hlsrc/hl /opt/hlsrc) | sed 's/^/master: /'
exit ${PIPESTATUS[0]}
