#!/bin/bash
set -eu
i=0
for v in v1 v2 misfit; do
  i=$((i + 1))
  mkdir -p "build/$i"
  erlc -o "build/$i" "$v"/*.erl
done
exec bash harness/run-release.sh counter loops
