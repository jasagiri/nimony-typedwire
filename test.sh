#!/bin/sh
# usage: test.sh <nimony> [c|n]
# Builds and runs the tests, then lets the example programs of different versions
# talk to each other over TCP. Exits with 1 at the first difference.
set -eu
nimony=$1; mode=${2:-c}
cd "$(dirname "$0")"
out=$(mktemp -d); trap 'kill $server 2>/dev/null || true; rm -rf "$out"' EXIT; server=
build() { "$nimony" "$mode" --nimcache:"$out/cache" -o:"$out/$1" "$2" > "$out/log" 2>&1 || { cat "$out/log"; exit 1; }; }
# not `| tail`: the exit code would be the one of `tail`
run() { "$out/$1" > "$out/log" 2>&1 || { cat "$out/log"; echo "FAILURE: $1"; exit 1; }; tail -n 1 "$out/log"; }
for t in tformat tcore tversions tslot tlink tcalls tidle tclocks tcollatz tclstruct tgrowth trollout; do build $t tests/$t.nim; run $t; done
if [ "$mode" = c ]; then
  if [ "$(uname)" = Darwin ] || ls /etc/OpenCL/vendors/*.icd > /dev/null 2>&1; then
    build tdevice tests/tdevice.nim; run tdevice
    if [ "$(uname)" = Linux ] && [ "$(tail -n 1 "$out/log")" = "device ok" ]; then # a platform without a GPU comes first
      cc -shared -fPIC -o "$out/two.so" tests/two_platforms.c -ldl
      LD_PRELOAD="$out/two.so" "$out/tdevice" > "$out/log" 2>&1 && grep -qx "device ok" "$out/log" ||
        { cat "$out/log"; echo "FAILURE: tdevice, two platforms"; exit 1; }
      echo "device ok behind a platform without a GPU"
    fi
  else echo "SKIPPED: tdevice, there is no OpenCL driver"; fi
fi
build worker examples/spread_worker.nim; build spread examples/spread.nim
a=$((20000 + $$ % 20000)); "$out/worker" $a > "$out/a.txt" & server=$!; "$out/worker" $((a+1)) > "$out/b.txt" & server="$server $!"
n=0; while ! grep -q "on port" "$out/a.txt" || ! grep -q "on port" "$out/b.txt"; do n=$((n+1)); [ $n -lt 100 ] || exit 1; sleep 0.05; done
# the last address is nobody's: its part goes to the others
"$out/spread" 10 127.0.0.1:$a 127.0.0.1:$((a+1)) 127.0.0.1:1 > "$out/log" || { cat "$out/log"; exit 1; }; kill $server
grep -F "1 to 10000000: 8400511 takes the most steps, 685" "$out/log" || { cat "$out/log"; echo "FAILURE: spread"; exit 1; }
build server examples/server.nim; build client examples/client.nim
talk() { # server version, client version, expected text on the client, expected text on the server
  "$out/server" "$1" 0 > "$out/server.txt" & server=$!
  n=0; while ! grep -q "on port" "$out/server.txt"; do n=$((n+1)); [ $n -lt 100 ] || exit 1; sleep 0.05; done
  port=$(sed -n 's/.*on port //p' "$out/server.txt")
  "$out/client" "$2" "127.0.0.1:$port" > "$out/client.txt" || true
  sleep 0.1; kill $server; wait $server 2>/dev/null || true; server=
  echo "== server $1, client $2"; cat "$out/client.txt"; sed 1d "$out/server.txt"
  grep -qF "$3" "$out/client.txt" && grep -qF "$4" "$out/server.txt" || { echo "FAILURE: expected \"$3\" and \"$4\""; exit 1; }
}
talk 1 1 "server 1: job 3 of client 1 = 333" "connected: Same"
talk 2 1 "server 2: job 3 of client 1 = 333" "connected: Grown (priority: new field)"
talk 2 2 "server 2: job 3 of client 2 = 333" "connected: Same"
talk 1 2 "refused: the peer cannot read what we send: priority: the field is gone" "refused: cannot read what the peer sends"
talk 3 2 "server 3: job 3 of client 2 = 333" "through upgrade()"
talk 3 1 "server 3: job 3 of client 1 = 333" "through upgrade()"
talk 3only 1 "refused: the peer cannot read what we send: id: was int64, is string" "refused: cannot read"
echo "all ok"
