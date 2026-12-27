#!/bin/bash
set -eu
i=0
for v in v1 v2 misfit; do
  i=$((i + 1))
  mkdir -p "build/$i" "project/$v/src"
  cp gleam.toml "project/$v/"
  cp "$v"/*.gleam "project/$v/src/"
  (cd "project/$v" && gleam build --no-print-progress >&2)
  cp "project/$v"/build/dev/erlang/demo_gleam/ebin/{counter,loops}.beam "build/$i/"
done
echo "gleam: $(gleam --version | cut -d' ' -f2)"
exec bash harness/run-release.sh counter loops
