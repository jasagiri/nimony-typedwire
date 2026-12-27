#!/bin/bash
# purs 0.15.17 from its release, Node.js from the official release and Vite of package-lock.json, below
# $PREFIX/purescript. The second run does nothing.
set -eu
D=${PREFIX:?}/purescript/node-26.15.1
HERE=$(cd "$(dirname "$0")" && pwd)
if [ ! -x "$D/bin/node" ]; then
  mkdir -p "$D.part"
  curl -fsSL -o "$D.tar.xz" https://nodejs.org/dist/v26.15.1/node-v26.15.1-linux-x64.tar.xz
  echo "382e7f8a496c242fcfa2063d23d7904cb5b0629a6cb059e26548f047511e41ae  $D.tar.xz" | sha256sum -c -
  tar xJf "$D.tar.xz" -C "$D.part" --strip-components=1
  rm "$D.tar.xz"
  mv "$D.part" "$D"
fi
M=$PREFIX/purescript/modules
if ! cmp -s "$HERE/package-lock.json" "$M/package-lock.json"; then
  rm -rf "$M" && mkdir -p "$M"
  cp "$HERE/package.json" "$HERE/package-lock.json" "$M/"
  (cd "$M" && PATH=$D/bin:$PATH npm ci --ignore-scripts --no-audit --no-fund) || { rm -rf "$M"; exit 1; }
fi
B=$PREFIX/purescript/purs
if [ ! -x "$B/purs" ]; then
  mkdir -p "$B.part"
  curl -fsSL -o "$B.part/purs.tar.gz" https://github.com/purescript/purescript/releases/download/v0.15.17/linux64.tar.gz
  echo "f4e59f915efeeaa1eceda6c746472f6c790c164dbe0ea54a98b08da330f5cde2  $B.part/purs.tar.gz" | sha256sum -c -
  tar xzf "$B.part/purs.tar.gz" -C "$B.part" --strip-components=1
  rm "$B.part/purs.tar.gz"
  mv "$B.part" "$B"
fi
