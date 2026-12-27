#!/bin/bash
# Node.js from the official release and the packages of package-lock.json, below $PREFIX/webassembly.
# The second run does nothing.
set -eu
V=26.15.1
HASH=382e7f8a496c242fcfa2063d23d7904cb5b0629a6cb059e26548f047511e41ae
D=${PREFIX:?}/webassembly/node-$V
HERE=$(cd "$(dirname "$0")" && pwd)
if [ ! -x "$D/bin/node" ]; then
  mkdir -p "$D.part"
  curl -fsSL -o "$D.tar.xz" "https://nodejs.org/dist/v$V/node-v$V-linux-x64.tar.xz"
  echo "$HASH  $D.tar.xz" | sha256sum -c -
  tar xJf "$D.tar.xz" -C "$D.part" --strip-components=1
  rm "$D.tar.xz"
  mv "$D.part" "$D"
fi
M=$PREFIX/webassembly/modules
if ! cmp -s "$HERE/package-lock.json" "$M/package-lock.json"; then
  rm -rf "$M" && mkdir -p "$M"
  cp "$HERE/package.json" "$M/"
  cp "$HERE/package-lock.json" "$M/package-lock.json.new"
  cp "$M/package-lock.json.new" "$M/package-lock.json"
  (cd "$M" && PATH=$D/bin:$PATH npm ci --ignore-scripts --no-audit --no-fund)
  rm "$M/package-lock.json.new"
fi
