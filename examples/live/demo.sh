#!/bin/bash
# usage: examples/live/demo.sh <bin directory with nimony, nifasm and nifexec> [upgrade|learns|rollout]...
# Starts the programs, reloads them step by step and prints what they say. Ends with 1 if
# one of them says something else than in the video. Linux x86-64 and macOS arm64.
set -eu
[ $# -gt 0 ] && [ -x "$1/nifexec" ] || { echo "usage: demo.sh <bin directory with nimony, nifasm and nifexec> [upgrade|learns|rollout]..."; exit 1; }
bin=$(cd "$1" && pwd); shift; cd "$(dirname "$0")"; here=$PWD; root=$(cd ../.. && pwd)
export PATH="$bin:$PATH"
w=$(mktemp -d); pids=
stop() { for p in $pids; do kill "$p" 2>/dev/null || true; wait "$p" 2>/dev/null || true; done; pids=; }
trap 'stop; rm -rf "$w"' EXIT
fail() { echo "FAILURE: $*"; tail -n 5 "$w"/*/*.txt; exit 1; }
quiet() { "$@" > log.txt 2>&1 || { cat log.txt; fail "$*"; }; }
build="nimony n --opt:none --noLinking --path:typedwire/src"
main() { for f in nimcache/n/*/*.asm.nif; do [ "$(basename "$f" .asm.nif)" = "$(basename "$(dirname "$f")")" ] && echo "$f"; done | head -n 1; }
new() { mkdir -p "$w/$1"; cd "$w/$1"; ln -s "$root" typedwire; echo; echo "== $1"; }
start() { # output file, program, its arguments: the program is one that can be reloaded
  local out=$1 prog=$2; shift 2
  quiet $build "$prog"; main > main; : > "$out"
  nifexec run --build:"$build $prog" "$(cat main)" -- "$@" > "$out" 2>&1 & pids="$pids $!"
}
expect() { # file, text: in a line that is written from now on
  local n line; n=$(wc -l < "$1")
  for _ in $(seq 200); do
    line=$(tail -n +$((n + 1)) "$1" | grep -F -- "$2" | head -n 1) && [ -n "$line" ] && { echo "> $line"; return; }
    sleep 0.05
  done
  fail "expected: $2"
}
ready() { for _ in $(seq 200); do grep -qF -- "$2" "$1" && return; sleep 0.05; done; fail "expected: $2"; }
answers() { # exit code, text of the answer, command
  local want=$1 text=$2 code=0; shift 2
  echo "$ $*"; "$@" > answer.txt 2>&1 || code=$?
  cat answer.txt
  [ $code = "$want" ] || fail "exit code $code instead of $want"
  grep -qF -- "$text" answer.txt || fail "expected in the answer: $text"
}

upgrade() {
  new upgrade; cp "$here/upgrade/step1.nim" bank.nim; start bank.txt bank.nim
  expect bank.txt "Ada 12 euros"
  echo "-- step2.nim: new types, no conversion"
  cp "$here/upgrade/step2.nim" bank.nim; answers 0 applied nifexec reload "$(cat main)"
  expect bank.txt "cannot read the state: accounts[].euros: the field is gone"
  echo "-- step3.nim: with the conversion"
  cp "$here/upgrade/step3.nim" bank.nim; answers 0 applied nifexec reload "$(cat main)"
  expect bank.txt "Ada 1200 cents"
  # the days go on where they stopped
  awk '/^day/ { if ($2 + 0 != last + 1) exit 1; last = $2 + 0 }' bank.txt || fail "a day is missing"
}

learns() {
  new learns; cp "$here/learns/step1.nim" server.nim; start server.txt server.nim
  ready server.txt listening
  quiet nimony n --nimcache:nc --path:typedwire/src -o:client "$here/learns/client.nim"
  ./client > client.txt 2>&1 & pids="$pids $!"
  expect client.txt 'nothing is called `square`'
  echo "-- step2.nim: the server gets square"
  cp "$here/learns/step2.nim" server.nim; answers 0 applied nifexec reload "$(cat main)"
  expect client.txt "square 12 is 144"
  ! grep -q "connection lost" server.txt || fail "the connection ended"
}

rollout() {
  new rollout; mkdir versions
  for v in 1 2 3; do cp "$here/rollout/step$v.nim" versions/$v.nim; done
  for i in 1 2 3; do
    mkdir w$i; cp versions/1.nim w$i/worker.nim; ln -s "$root" w$i/typedwire
    cd w$i; start worker.txt worker.nim 707$i; ready worker.txt "on port"; cd ..
  done
  quiet nimony c --nimcache:nc1 -o:roll "$root/examples/roll.nim"
  quiet nimony n --nimcache:nc2 --path:typedwire/src -o:client "$here/rollout/client.nim"
  ./client > client.txt 2>&1 & pids="$pids $!"
  expect client.txt "v1 1094   v1 1094   v1 1094"
  all="127.0.0.1:7071 127.0.0.1:7072 127.0.0.1:7073"
  echo "-- step2.nim is version 2: it rounds differently"
  answers 2 AllOld ./roll 1 2 "$here/rollout/change.sh" $all
  expect client.txt "v1 1094   v1 1094   v1 1094"
  echo "-- step3.nim is version 3: the same answers as version 1"
  answers 0 AllNew ./roll 1 3 "$here/rollout/change.sh" $all
  expect client.txt "v3 1094   v3 1094   v3 1094"
  ! grep -q FAILED client.txt || fail "the client"
}

[ $# -gt 0 ] || set -- upgrade learns rollout
for d in "$@"; do
  case $d in upgrade|learns|rollout) $d; stop;; *) echo "there is no $d"; exit 1;; esac
done
echo; echo "demo ok"
