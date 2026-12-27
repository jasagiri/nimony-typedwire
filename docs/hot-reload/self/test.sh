#!/bin/bash
# Builds a Self world without its user interface and types into its prompt: the program runs
# as Self processes while the slots of its objects are replaced.
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
here=$PWD
fifo=$(mktemp -u) && mkfifo "$fifo"
(cd /opt/self/objects && exec Self -f worldBuilder.self -b . -o none < "$fifo" > "$here/self.log" 2>&1) &
run=$!
exec 3> "$fifo"
lost() { echo "the new code did not arrive: $1" >&2; tail -n 30 self.log >&2; kill $run; exit 1; }
wait_log() { for i in $(seq 600); do grep -q -a -- "$1" self.log && return 0; sleep 0.2; done; return 1; }
wait_log 'Scheduler started' || lost "the world does not start"
send() { printf '%s\n' "$1" >&3; sleep "${2:-1}"; }
n=0
# ask: one line with the state, fields separated by ";": marker, word of step, counter of the
# replaced file, counter outside, old object, new object, word of the loop, word of the tail call
ask() {
    n=$((n + 1))
    send "driver count: driver count succ. ('R$n;', shopT step, ';', shopT fileCount printString, ';', driver count printString, ';', driver cart price printString, ' ', ((reflect: driver cart) includesKey: 'discount') printString, ';', cartProto clone price printString, ' ', ((reflect: cartProto clone) includesKey: 'discount') printString, ';', driver loopWord, ';', driver tailWord) printLine" 0
    wait_log "> R$n;" || lost "no answer $n"
    line=$(grep -a -o "> R$n;.*" self.log | head -n 1)
}
field() { echo "$line" | cut -d';' -f"$1"; }
load() {
    [ -n "$NOSWAP" ] && return
    send "'$here/$1/shop.self' _RunScript" 2
}

send "'$here/v1/shop.self' _RunScript"
send "'$here/main.self' _RunScript"
send "(message copy receiver: shopT Selector: 'loop') fork resume"
send "(message copy receiver: shopT Selector: 'tail') fork resume" 2
ask; ask; ask
[ "$(field 2)" = old ] || lost start
echo "self: VM and world of the release 2024.1"
own=$(field 3); outside=$(field 4)

load v2
ask
[ "$(field 2)" = new ] || lost v2
if [ "$(field 3)" -gt "$own" ] && [ "$(field 4)" -gt "$outside" ]; then a=yes; else a=no; fi
say keeps-state "$a" "the change names only the slots that change; the counter declared in the replaced file went on from $own to $(field 3), the one outside it from $outside to $(field 4)"
[[ $(field 6) == *true ]] || lost "a new clone has no discount: $(field 6)"
if [[ $(field 5) == *true ]]; then a=yes; else a=no; fi
say new-fields "$a" "a data slot added to the prototype: the object cloned before reads (price, has discount) $(field 5), a new clone $(field 6)"
loop=$(field 7); tail=$(field 8)

load misfit
ask
[ "$(field 2)" = misfit ] || lost misfit
say refuses-misfit no "accepted without a message: the old object keeps $(field 5), a new clone has $(field 6)"

own=$(field 3)
load back
ask
if [ "$(field 2)" = old ] && [ "$(field 3)" -gt "$own" ]; then
    say way-back partly "no command for it: the old method slots are added again, the counter goes on from $own to $(field 3)"
else
    say way-back no "after adding the old methods: $line"
fi

# the loop that calls itself takes up a new body; does its stack grow?
send "shopT down: 100000" 0
if wait_log 'stack has grown too big'; then deep="but each call grows the stack: a method that calls itself 100000 deep ends with \"the stack has grown too big\""; grows=1; else deep="and 100000 calls deep still run"; grows=; fi
if [ "$loop" = new ]; then a=yes; elif [ "$tail" = new ] && [ -z "$grows" ]; then a=partly; else a=no; fi
say loop-moves-on "$a" "the running [ ] loop writes $loop; a method that calls itself writes $tail, $deep"
send "_Quit"
exec 3>&-
wait $run
rm -f "$fifo"
exit 0
