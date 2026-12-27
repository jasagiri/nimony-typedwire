#!/bin/bash
# The program runs under "dotnet watch run". The test saves other versions of Shop.cs and reads what
# it prints. A second process is used for the way back, because a refused change suspends hot reload.
# The variable NO_REPLACE=1 leaves the file alone, to see that the test then fails.
set -u
HERE=$(pwd)
export PREFIX=${PREFIX:-$HOME/.cache/hot-reload}
export DOTNET_ROOT=$PREFIX/c-sharp/dotnet-11.0.101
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
  (cd "$HERE" && cp app.csproj nuget.config Program.cs v1/Shop.cs "$1/")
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
  [ -n "${NO_REPLACE:-}" ] || cp "$HERE/$1/Shop.cs" Shop.cs
}

echo "dotnet: $(dotnet --version)"
start one
wait_for 'T pid=.* word=old .*loop=old' "the program starts"
sleep 3
a=$(last); pid=$(of pid "$a")

save v2
wait_for 'T pid=.* word=new ' "the new code arrives"
sleep 3
b=$(last)
# A counter raised as often as the one elsewhere was kept only if it is level with it: one that started
# again stays behind, however long the test waits.
if [ "$(of pid "$b")" = "$pid" ] && [ "$(of count "$b")" -ge "$(of outside "$b")" ] && [ "$(of outside "$b")" -gt "$(of outside "$a")" ] && [ "$(of price "$b")" = 5 ]; then k=yes; else k=no; fi
say keeps-state $k "in the same process the counter that Shop.cs starts at 0 went on from $(of count "$a") to $(of count "$b") and the one of Program.cs from $(of outside "$a") to $(of outside "$b"), price $(of price "$b")"
if [ -n "$(of discount "$b")" ]; then
  say new-fields yes "the old object has the field, with the value $(of discount "$b"); an object made after the change has $(of fresh "$b")"
else
  say new-fields no "the old object does not have the field"
fi
sleep 3
l=$(of loop "$(last)")
if [ "$l" = new ]; then say loop-moves-on yes "the running loop runs the new body"
else say loop-moves-on no "the running loop goes on with the $l body (no debugger is attached)"; fi

save misfit
wait_for 'error ENC[0-9]*: \|word=misfit' "the changed type is answered"
if grep -qa 'word=misfit' "$HERE/watch.out"; then
  say refuses-misfit no "the change was accepted"
else
  why=$(grep -ao 'error ENC[0-9]*: .*' "$HERE/watch.out" | tail -n 1 | tr -d '\033\r' | sed 's/\[[0-9;]*m//g')
  printf n >&7
  wait_for 'Hot reload suspended' "the answer No is read"
  MARK=$(wc -l < "$HERE/watch.out")
  wait_for "T pid=$pid word=new " "the program goes on after No"
  say refuses-misfit yes "refused ($why), a restart is offered; after No the program goes on, and hot reload stays suspended until a restart"
fi

# A second process, because a refused change suspends hot reload.
start two
wait_for 'T pid=.* word=old ' "the second process starts"
sleep 3
pid=$(of pid "$(last)")
save v2
wait_for "T pid=$pid word=new " "the new code arrives again"
sleep 1
before=$(of count "$(last)")
# The old bodies, with the added field left in the type.
save back
wait_for "T pid=$pid word=old " "the old bodies arrive"
sleep 1
c=$(last)
[ "$(of count "$c")" -gt "$before" ] && [ "$(of count "$c")" -ge "$(of outside "$c")" ] || fail "the counter started again"
save v2
wait_for "T pid=$pid word=new " "the new code arrives a third time"
# The whole version before: it does not have the added field.
save v1
wait_for 'error ENC[0-9]*: \|word=old' "the version before is answered"
if tail -n +$((MARK + 1)) "$HERE/watch.out" | grep -qa 'error ENC[0-9]*: '; then
  why=$(grep -ao 'error ENC[0-9]*: .*' "$HERE/watch.out" | tail -n 1 | tr -d '\033\r' | sed 's/\[[0-9;]*m//g')
  say way-back partly "no command: saving the old bodies with the added field left in runs them again with the state of now; saving the whole version before is refused ($why)"
else
  wait_for "T pid=$pid word=old " "the version before arrives"
  say way-back partly "no command: saving the version before is one more hot reload, the counter went on to $(of count "$(last)")"
fi
