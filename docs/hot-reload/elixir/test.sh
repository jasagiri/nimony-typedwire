#!/bin/bash
set -eu
i=0
for v in v1 v2 misfit; do
  i=$((i + 1))
  mkdir -p "build/$i"
  elixirc -o "build/$i" "$v"/*.ex >&2
done
echo "elixir: $(elixir -e 'IO.puts(System.version())')"
lib=$(elixir -e 'IO.puts(:code.lib_dir(:elixir))')
exec bash harness/run-release.sh Elixir.Counter Elixir.Loops -pa "$lib/ebin"
