#!/bin/bash
# Idris 2 documents no way to change a running program: the REPL reloads the file, and the program is run
# anew. One REPL session does that here, while the program built from the first version goes on beside it.
# The variable NO_REPLACE=1 leaves the file alone, to see that the test then fails.
set -u
dir=${PREFIX:?}/idris
export PATH=$dir/idris2/bin:$dir/chez/bin:$PATH
export CHEZ=$dir/chez/bin/scheme

say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
fail() { echo "$1" >&2; tail -n 20 repl.out >&2; tail -n 5 app.out >&2; exit 1; }
wait_for() { # PATTERN FILE WHAT
  local i
  for i in $(seq 1200); do
    grep -qa -- "$1" "$2" 2>/dev/null && return 0
    sleep 0.1
  done
  fail "did not happen: $3"
}
save() {
  [ -n "${NO_REPLACE:-}" ] && return 0
  sleep 1 # the REPL compares times in whole seconds
  cp "$1/Main.idr" Main.idr
}
# The program in the REPL, run for three rounds; prints its last line.
exec_main() {
  local n
  n=$(grep -ac 'count=3 ' repl.out)
  printf ':exec main\n' >&3
  for i in $(seq 1200); do [ "$(grep -ac 'count=3 ' repl.out)" -gt "$n" ] && break; sleep 0.1; done
  [ "$(grep -ac 'count=3 ' repl.out)" -gt "$n" ] || fail "the program did not run in the REPL"
  grep -a 'count=3 ' repl.out | tail -n 1 | sed 's/^.*> //'
}

echo "idris2: $(idris2 --version | sed 's/^.*version //')"
echo "chez: $(scheme --version 2>&1)"
cp v1/Main.idr .
idris2 -o app Main.idr > build.out 2>&1 || { cat build.out >&2; exit 1; }
./build/exec/app > app.out 2>&1 &
APP=$!
mkfifo commands
ROUNDS=3 idris2 --no-banner Main.idr < commands > repl.out 2>&1 &
REPL=$!
exec 3> commands
trap 'kill $APP $REPL 2>/dev/null' EXIT

first=$(exec_main)
case $first in old*) ;; *) fail "v1 does not answer old: $first" ;; esac
wait_for '^old count=20 ' app.out "the running program counts"

save v2
printf ':reload\n' >&3
second=$(exec_main)
case $second in new*) ;; *) fail "the new code did not arrive: $second" ;; esac
kill -0 $APP || fail "the first program ended"
n=$(wc -l < app.out); sleep 1
[ "$(wc -l < app.out)" -gt "$n" ] || fail "the first program stands still"
running=$(tail -n 1 app.out)
count_of() { echo "$1" | sed 's/.*count=\([0-9]*\).*/\1/'; }
if [ "$(count_of "$second")" -lt "$(count_of "$running")" ]; then
  say keeps-state no "no way to hand new code to a running program: after :reload a new run started again ($second), while the first went on with the old code ($running)"
else say keeps-state yes "the new code went on with the counter: $second"; fi
case $running in
  *discount=*) say new-fields yes "the object made before has the field" ;;
  *) case $second in
       *discount=*) say new-fields no "only the new run has the field ($second); the program that holds the old record shows $running" ;;
       *) fail "the new field did not arrive: $second" ;;
     esac ;;
esac
case $running in
  old*) say loop-moves-on no "the running loop goes on with the old body after :reload" ;;
  *) say loop-moves-on yes "the running loop runs the new body" ;;
esac

save misfit
printf ':reload\n' >&3
third=$(exec_main)
case $third in misfit*) ;; *) fail "the changed type did not arrive: $third" ;; esac
running=$(tail -n 1 app.out)
case $running in
  *'price=5') say refuses-misfit yes "the new code can only run in a new program, which never meets the old record: the new run has $third, the first program still $running" ;;
  *) say refuses-misfit no "the first program shows $running" ;;
esac

save v1
printf ':reload\n' >&3
back=$(exec_main)
case $back in
  'old count=3 '*) say way-back no "reloading the old source and running again starts from nothing ($back)" ;;
  old*) say way-back partly "the old source again, with the state of before: $back" ;;
  *) fail "the version before did not arrive: $back" ;;
esac
printf ':q\n' >&3
