#!/bin/sh
# usage: tests/fuzz.sh <nimony> replay | <number of inputs> [target]
# Bytes that no program of ours would send. Needs Nim 2, clang and a checkout of
# nim-fuzz-inprocess next to this repository. macOS and Linux.
set -eu
nimony=$1; shift
cd "$(dirname "$0")/fuzz"
out=${FUZZ_OUT:-$(mktemp -d)}
# The library reports the edges it reaches to the program that loads it, and
# keeps its own NimMain.
case "$(uname)" in
  Darwin) lib=$out/libentry.dylib; libflags="-undefined dynamic_lookup -install_name $lib"; exeflags="";;
  *) lib=$out/libentry.so; libflags="-Wl,-Bsymbolic"; exeflags="-Wl,--export-dynamic";;
esac
"$nimony" c --app:lib --cc:clang --nimcache:"$out/nc" \
  --passC:"-fsanitize-coverage=trace-pc-guard" --passL:"$libflags" entry.nim > "$out/log" 2>&1 || { cat "$out/log"; exit 1; }
cp "$(find "$out/nc" -name "$(basename "$lib")" | head -n 1)" "$lib"   # --app:lib ignores -o
nim c --hints:off --cc:clang -d:release -d:fuzzCoverage --panics:off --mm:orc --path:../../../nim-fuzz-inprocess/src \
  --passL:"$lib $exeflags" --nimcache:"$out/nc2" -o:"$out/fuzz" fuzz.nim
"$out/fuzz" "$@"
