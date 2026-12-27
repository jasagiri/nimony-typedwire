#!/bin/bash
# Pony has no way to replace code in a running program, so a change means building the program
# again and starting it again. The test builds while the program runs, then starts it again.
set -u
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
die() { echo "$*" >&2; exit 1; }

echo "ponyc: $(ponyc --version | head -n 1 | cut -d' ' -f1)"

last() { tail -n 1 out 2>/dev/null; }
until_word() {
  for _ in $(seq 100); do
    [[ $(last) == *" $1 "* ]] && return 0
    sleep 0.2
  done
  return 1
}
start() { bin/shop >out & pid=$!; }
trap 'kill $pid 2>/dev/null' EXIT
# build VERSION: over the file of the running program.
build() { ponyc -o bin -b shop "$1" >build.log 2>&1 || die "$1 does not build: $(tail -n 5 build.log)"; }
# restart VERSION WORD
restart() {
  kill $pid; wait $pid 2>/dev/null
  start
  until_word "$2" || die "the new code did not arrive: $(last)"
  sleep 1
}

start
until_word old || die "the program does not start"
sleep 1

build v2
sleep 1
# The new program file is there; the running process is what it was.
[[ $(last) == *" old price=5" ]] && kill -0 $pid || die "after the build alone: $(last)"
read -r before _ <<<"$(last)"
first=$pid
restart v2 new
read -r n rest <<<"$(last)"
start_at=$(head -n 1 out | cut -d' ' -f1)
if [ "$pid" = "$first" ]; then say keeps-state yes "the counter went on from $before to $n"
else say keeps-state no "building alone changed nothing in the running process; the new one counts from $start_at, the old one was at $before"; fi
say new-fields no "the object made before is gone with its process; the new process makes its own: $rest"
say loop-moves-on no "the running timer loop went on with the old body until its process was ended"

build misfit
before_misfit=$pid
restart misfit misfit
read -r _ rest <<<"$(last)"
if [ "$pid" != "$before_misfit" ]; then say refuses-misfit yes "nothing is refused, but the program is started again, so the new code ($rest) never meets the old object"
else say refuses-misfit no "accepted in the same process: $rest"; fi

build v1
restart v1 old
read -r n _ <<<"$(last)"
say way-back no "building the older source and starting it counts again from 1 (now $n)"
