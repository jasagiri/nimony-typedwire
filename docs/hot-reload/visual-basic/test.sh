#!/bin/bash
# One process under "dotnet watch run". The test saves other versions of Shop.vb and reads what the
# program prints. The variable NO_REPLACE=1 leaves the file alone, to see that the test then fails.
set -u
HERE=$(pwd)
export PREFIX=${PREFIX:-$HOME/.cache/hot-reload}
export DOTNET_ROOT=$PREFIX/visual-basic/dotnet-11.0.101
export PATH=$DOTNET_ROOT:$PATH DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_CLI_HOME=$HERE/home DOTNET_GENERATE_ASPNET_CERTIFICATE=false

mkfifo keys
exec 7<>keys
WATCH=
stop() { [ -z "$WATCH" ] || { kill -TERM -- -$WATCH 2>/dev/null; sleep 1; kill -KILL -- -$WATCH 2>/dev/null; wait $WATCH 2>/dev/null; WATCH=; }; }
trap stop EXIT
# start DIR: a new process with the first version. A terminal from "script": without one
# dotnet watch never reads the answer to its question.
start() {
  stop
  mkdir "$HERE/$1"
  (cd "$HERE" && cp app.vbproj nuget.config Program.vb v1/Shop.vb "$1/")
  cd "$HERE/$1"
  : > "$HERE/watch.out"
  MARK=0
  setsid script -qfec "dotnet watch run" /dev/null <&7 >> "$HERE/watch.out" 2>&1 &
  WATCH=$!
}

say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
fail() { echo "$1" >&2; tail -n 30 "$HERE/watch.out" >&2; exit 1; }
# The last line that the program printed, and one value of it.
last() { grep -ao 'T pid=.*' "$HERE/watch.out" | tail -n 1 | tr -d '\r'; }
of() { echo "$2" | tr ' ' '\n' | sed -n "s/^$1=//p"; }
# wait_for PATTERN WHAT: until the output has a new line with the pattern.
wait_for() {
  local i
  for i in $(seq 600); do
    tail -n +$((MARK + 1)) "$HERE/watch.out" | grep -qa "$1" && return 0
    sleep 0.1
  done
  fail "did not happen: $2"
}
save() {
  MARK=$(wc -l < "$HERE/watch.out")
  [ -n "${NO_REPLACE:-}" ] || cp "$HERE/$1/Shop.vb" Shop.vb
}

echo "dotnet: $(dotnet --version)"
start one
wait_for 'T pid=.* word=old .*loop=old' "the program starts"
sleep 3
a=$(last); pid=$(of pid "$a")

save v2
wait_for 'error ENC[0-9]*: \|word=new' "the change is answered"
why=$(grep -ao 'error ENC[0-9]*: .*' "$HERE/watch.out" | tail -n 1 | tr -d '\033\r' | sed 's/\[[0-9;]*m//g')
if [ -z "$why" ]; then
  fail "the change was applied without a restart: this test expects the refusal, write the other tests"
fi
# The only way on: a restart. The new code has to arrive, or this is no answer.
# restart VERSION WORD: saves the version, says yes to the question and waits for the new process.
restart() {
  [ "$1" = - ] || save "$1"
  wait_for 'error ENC[0-9]*: ' "the change to $2 is answered"
  MARK=$(wc -l < "$HERE/watch.out")
  printf y >&7
  wait_for "T pid=.* word=$2 " "the code of $2 arrives after the restart"
  sleep 2
}
restart - new
b=$(last)
[ "$(of pid "$b")" != "$pid" ] || fail "the same process after a restart"
say keeps-state no "dotnet watch cannot apply a change to a .vb file ($(echo "$why" | grep -o 'error ENC[0-9]*'): Visual Basic does not support Hot Reload); the restarted process has another id and its counter is at $(of count "$b") after $(of count "$a")"
say new-fields no "the object made before is gone with its process; the new process makes its object with the field (discount $(of discount "$b"))"
say loop-moves-on no "the running loop ends with its process; a new process runs the new loop (loop=$(of loop "$b"))"

pid=$(of pid "$b")
restart misfit misfit
m=$(last)
[ "$(of pid "$m")" != "$pid" ] || fail "the same process after a restart"
say refuses-misfit yes "the new code never meets the object made before: the program is restarted, and the price of its new object is a $(of price "$m")"

pid=$(of pid "$m")
sleep 4
m=$(last)
before=$(of count "$m")
restart v1 old
c=$(last)
[ "$(of pid "$c")" != "$pid" ] && [ "$(of count "$c")" -lt "$before" ] || fail "the state was not lost: write this answer again"
say way-back no "saving the version before restarts the program: its counter is at $(of count "$c") after $before"
