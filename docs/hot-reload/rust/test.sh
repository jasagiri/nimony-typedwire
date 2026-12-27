#!/bin/bash
# One process for all questions. dx builds a patch when main.rs is saved and subsecond jumps to it.
set -u
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
die() { echo "$*" >&2; tail -n 30 /tmp/dx.log >&2; exit 1; }

echo "rustc: $(rustc --version | cut -d' ' -f2)"
echo "dx: $(dx --version | cut -d' ' -f2)"
echo "subsecond: 0.7.10"

cd app
dx serve --hot-patch --linux --interactive false --open false --offline >/tmp/dx.log 2>&1 &
dx=$!
trap 'kill $dx 2>/dev/null' EXIT

last() { tail -n 1 /tmp/out 2>/dev/null; }
# until_line PATTERN SECONDS
until_line() {
  for _ in $(seq $(($2 * 5))); do
    [[ $(last) == $1 ]] && return 0
    sleep 0.2
  done
  return 1
}
count() { local l; l=$(last); echo "${l%% *}"; }
# save VERSION WORD: saves it and waits until a new call runs it.
save() { cp "../$1/main.rs" src/main.rs; until_line "* $2 *" $3; }

until_line "* old * plain=old boundary=old inside=old inner=old bare=old" 300 || die "the program does not start"
app() { pgrep -n -f 'linux/app/shop'; }
pid=$(app) || die "no process"
sleep 1
before=$(count)

save v2 new 200 || die "the new code did not arrive: $(last)"
sleep 1
[ "$(app)" = "$pid" ] || die "the program was started again"
seen=$(last)
n=$(count)
global=${seen##*global=}; global=${global%% *}
if [ "$n" -le "$before" ] || [[ $seen != *" price=5 "* ]]; then say keeps-state no "after the patch: $seen"
elif [ "$global" = "$n" ]; then say keeps-state yes "the counter went on from $before to $n in the new code, price is still 5"
else say keeps-state partly "the object and a counter on the heap went on ($before to $n, price 5); a static that counted the same calls started again: $global"; fi
discount=${seen##*discount=}; discount=${discount%% *}
if [ "$discount" = 0 ]; then say new-fields yes "the object made before has discount=0"
else say new-fields no "no field was added: the new code reads discount=$discount, the value of the variable behind the object"; fi

# inside and bare are loops that are as a whole inside subsecond::call, with and without a call
# through HotFn in their body. inner is what that call ran: it shows that the patch reached the loop.
sleep 3
loops=$(last)
case $loops in *" inner=new "*) ;; *) die "the call inside the loop did not get the new code: $loops";; esac
case $loops in
  *"plain=new "*) say loop-moves-on yes "a plain running loop runs the new body";;
  *"inside=new "*|*"bare=new") say loop-moves-on partly "only a loop that is as a whole inside subsecond::call starts again from its top with the new body: ${loops##*plain=}";;
  *"plain=old boundary=new inside=old inner=new bare=old") say loop-moves-on no "the loop keeps its old body, also when it is as a whole inside subsecond::call, with or without a call through HotFn in it; only the function it calls that way is new";;
  *) die "the loops: $loops";;
esac

if save misfit misfit 100; then
  sleep 1
  say refuses-misfit no "accepted: the i32 5 is read as an f32, $(last | grep -o 'price=[^ ]*')"
else
  case $(last) in *" new "*) say refuses-misfit yes "refused: $(grep -i error /tmp/dx.log | tail -n 1)";;
    *) die "after the misfit: $(last)";; esac
fi

before=$(count)
save v1 old 100 || die "the old source did not arrive again: $(last)"
n=$(count)
[ "$n" -gt "$before" ] && [ "$(app)" = "$pid" ] || die "the program was started again"
say way-back partly "no revert is offered; only loading the old source again, which ran the old code with the counter on the heap going on at $n"
