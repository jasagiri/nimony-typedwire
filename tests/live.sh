#!/bin/bash
# usage: tests/live.sh <bin directory with nimony, nifasm and nifexec>
# Changes the type of the state of a program while it runs. Linux x86-64 and macOS arm64.
# The counter must go on without a gap across every reload.
set -eu
bin=$1; cd "$(dirname "$0")"
w=live/run; rm -rf $w; mkdir $w; trap 'kill $pid 2>/dev/null || true' EXIT; pid=
build="$bin/nimony n --opt:none --nimcache:$w/cache --path:../src $w/prog.nim"
cp live/v1.nim $w/prog.nim; $build > $w/log 2>&1 || { cat $w/log; exit 1; }
nif=$(for f in $w/cache/n/*/*.asm.nif; do [ "$(basename $f .asm.nif)" = "$(basename "$(dirname $f)")" ] && echo $f; done | head -n 1)
"$bin/nifexec" run --build:"$build" $nif > $w/out.txt 2> $w/err.txt & pid=$!
fail() { echo "FAILURE: $*"; tail -n 3 $w/out.txt; cat $w/err.txt $w/log; exit 1; }
line() { sleep 0.2; tail -n 2 $w/out.txt | head -n 1; }
to() { # source, exit code, start of the line printed from then on, text of the answer
  cp live/$1.nim $w/prog.nim; code=0; "$bin/nifexec" reload $nif > $w/log 2>&1 || code=$?
  [ $code = $2 ] || fail "$1: exit code $code instead of $2"
  grep -qF "$4" $w/log || fail "$1: expected in the answer: $4"
  case "$(line)" in "$3"*) echo "$1: $(line)";; *) fail "$1: expected: $3";; esac
}
for _ in $(seq 100); do [ "$(wc -l < $w/out.txt)" -gt 5 ] && break; sleep 0.05; done
case "$(line)" in "v1 3 "*) ;; *) fail "v1 does not run";; esac
to v2        0 "v2 <item2> 1 "  "applied"         # through upgrade()
to v2b       0 "v2b <item2> 1 " "applied"         # same types: nothing to do
to v3        0 "v3 <item2> 2 "  "applied"         # a new field, the older types are gone
to inplace   3 "v3 <item2> 2 "  "refused: type"   # the same name for another type
to nomigrate 0 "state unreadable: BadOperation" "applied"   # the state stays as it was
to v3        0 "v3 <item2> 2 "  "applied"
kill -0 $pid || fail "the program ended"
awk '/^v/ { if ($NF != last + 1) { print "the counter went from " last " to " $NF; exit 1 } last = $NF }' $w/out.txt || fail "gap"
kill $pid; wait $pid 2>/dev/null || true; pid=

# A server that learns a new computation while a client is connected.
$bin/nimony n --nimcache:$w/cache-asker -o:$w/asker live/asker.nim > $w/log 2>&1 || { cat $w/log; exit 1; }
rm -rf $w/cache; cp ../examples/live/learns/step1.nim $w/prog.nim; $build > $w/log 2>&1 || { cat $w/log; exit 1; }
"$bin/nifexec" run --build:"$build" $nif > $w/out.txt 2> $w/err.txt & pid=$!
for _ in $(seq 100); do grep -q listening $w/out.txt && break; sleep 0.05; done
$w/asker > $w/asker.txt & asker=$!
for _ in $(seq 100); do grep -q nothing $w/asker.txt && break; sleep 0.05; done
cp ../examples/live/learns/step2.nim $w/prog.nim; "$bin/nifexec" reload $nif > $w/log 2>&1 || fail "the server was not reloaded"
wait $asker || { cat $w/asker.txt; fail "the client"; }
printf 'twice: 42\nnothing is called `square`\nsquare: 144\ntwice: 42\n' | cmp - $w/asker.txt || { cat $w/asker.txt; fail "the client"; }
echo 'server: learned `square` with a client connected'
rm -rf $w; echo "live ok"
