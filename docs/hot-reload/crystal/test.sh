#!/bin/bash
# watchexec rebuilds shop.cr and starts the program again when it is saved. Crystal has no way to
# replace code in the running process.
set -u
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
die() { echo "$*" >&2; cat watch.log >&2; exit 1; }

echo "crystal: $(crystal --version | head -n 1 | cut -d' ' -f2)"
echo "watchexec: $(watchexec --version | head -n 1 | cut -d' ' -f2)"

watchexec --restart --watch app -- 'crystal build app/shop.cr -o /tmp/shop && exec /tmp/shop' >watch.log 2>&1 &
watcher=$!
trap 'kill $watcher 2>/dev/null' EXIT

last() { tail -n 1 out 2>/dev/null; }
until_word() {
  for _ in $(seq 600); do
    [[ $(last) == *" $1 "* ]] && return 0
    sleep 0.2
  done
  return 1
}
save() { cp "$1/shop.cr" app/shop.cr; until_word "$2"; }

until_word old || die "the program does not start"
sleep 1
read -r pid before _ <<<"$(last)"

save v2 new || die "the new code did not arrive: $(last)"
sleep 1
read -r pid2 n rest <<<"$(last)"
first=$(grep -m1 " new " out | cut -d' ' -f2)
if [ "$pid" = "$pid2" ] && [ "$n" -gt "$before" ]; then say keeps-state yes "the counter went on from $before to $n"
else say keeps-state no "a new process (pid $pid then $pid2): the counter was at $before and starts again at $first"; fi
if [ "$pid" = "$pid2" ]; then say new-fields yes "the object made before has the field"
else say new-fields no "the object made before is gone with its process; the new process makes its own, $rest"; fi
if [ "$pid" = "$pid2" ] && [ "$(cat loop)" = new ]; then say loop-moves-on yes "the running loop writes new"
else say loop-moves-on no "the loop of the first process ended with it; the new process has a new loop that writes $(cat loop)"; fi

save misfit misfit || die "the misfit did not arrive: $(last)"
read -r pid3 _ rest <<<"$(last)"
if [ "$pid3" != "$pid2" ]; then say refuses-misfit yes "nothing is refused, but the program is started again, so the new code (pid $pid3, $rest) never meets the old object"
else say refuses-misfit no "accepted in the same process: $rest"; fi

sleep 1
save v1 old || die "the old source did not arrive again: $(last)"
sleep 1
read -r pid4 n _ <<<"$(last)"
say way-back no "rebuilding the older source starts another process; the counter is at $n, not the value of before"
