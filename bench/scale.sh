#!/bin/bash
# usage: scale.sh <directory with worker and load> [milliseconds per point]
# Calls per second and their latency for more and more processes. Every load
# process has one connection; they are spread over the worker processes.
set -eu
bin=$1; ms=${2:-3000}; tmp=$(mktemp -d); pids=""
trap 'kill $pids 2>/dev/null || true; rm -rf $tmp' EXIT
start() { # number of workers
  ports=""; pids=""
  for i in $(seq $1); do "$bin/worker" 0 > $tmp/w$i & pids="$pids $!"; done
  for i in $(seq $1); do
    for _ in $(seq 100); do grep -q port $tmp/w$i && break; sleep 0.02; done
    ports="$ports $(sed -n 's/.*port //p' $tmp/w$i)"
  done
}
stop() { kill $pids; wait $pids 2>/dev/null || true; pids=""; }
point() { # workers, loads, what, size
  start $1; set -- $1 $2 $3 $4 $ports; w=$1; l=$2; what=$3; size=$4; shift 4; all=("$@"); jobs=""
  for i in $(seq $l); do "$bin/load" 127.0.0.1:${all[$(( (i-1) % w ))]} $what $size $ms > $tmp/l$i & jobs="$jobs $!"; done
  for j in $jobs; do wait $j || { echo "FAILURE: a load process"; exit 1; }; done
  cat $(seq -f "$tmp/l%g" $l) | awk -v w=$w -v l=$l -v what=$what -v size=$size -v ms=$ms '
    { n += $1; if ($2 > p50) p50 = $2; if ($3 > p99) p99 = $3; if ($4 > max) max = $4 }
    END { printf "%-5s %9d %3d %3d %10.0f %8d %8d %8d\n", what, size, w, l, n * 1000 / ms, p50, p99, max }'
  stop
}
echo "what       size  workers loads calls/s   p50 us   p99 us   max us   (percentiles: the worst load process)"
for n in 1 2 4 8 16 32; do point 1 $n echo 16; done
for n in 2 4 8; do point $n $n echo 16; done
for n in 1 2 4 8; do point $n $n spin 3000000; done
for n in 1 2 4 8; do point 1 $n spin 3000000; done
for n in 1 8; do point 1 $n local 3000000; done
for s in 1024 65536 1048576 16777216; do point 1 1 echo $s; done
point 1 1 grown 16
