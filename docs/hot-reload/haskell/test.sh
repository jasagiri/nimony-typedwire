#!/bin/bash
set -eu
ghc -v0 -outputdir build/types -c Types.hs >&2
for v in v1 v2 fields misfit nosymbol; do
  ghc -v0 -outputdir "build/$v" -ibuild/types -c "$v/Plugin.hs" >&2
done
mkdir -p build/v1-again && cp build/v1/Plugin.o build/v1-again/
ghc -v0 -threaded -rdynamic -fwhole-archive-hs-libs -package ghci -outputdir build/host -o build/run Host.hs >&2
echo "ghc: $(ghc --numeric-version)"
echo "ghc-hotswap: $(ghc-pkg field ghc-hotswap version --simple-output)"
exec build/run
