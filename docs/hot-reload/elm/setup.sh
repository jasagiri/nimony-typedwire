#!/bin/bash
# Elm 0.19.1 from its release, Node.js from the official release, elm-watch of package-lock.json and the
# Elm packages of elm.json, below $PREFIX/elm. The second run does nothing.
set -eu
D=${PREFIX:?}/elm/node-26.15.1
HERE=$(cd "$(dirname "$0")" && pwd)
if [ ! -x "$D/bin/node" ]; then
  mkdir -p "$D.part"
  curl -fsSL -o "$D.tar.xz" https://nodejs.org/dist/v26.15.1/node-v26.15.1-linux-x64.tar.xz
  echo "382e7f8a496c242fcfa2063d23d7904cb5b0629a6cb059e26548f047511e41ae  $D.tar.xz" | sha256sum -c -
  tar xJf "$D.tar.xz" -C "$D.part" --strip-components=1
  rm "$D.tar.xz"
  mv "$D.part" "$D"
fi
M=$PREFIX/elm/modules
if ! cmp -s "$HERE/package-lock.json" "$M/package-lock.json"; then
  rm -rf "$M" && mkdir -p "$M"
  cp "$HERE/package.json" "$HERE/package-lock.json" "$M/"
  (cd "$M" && PATH=$D/bin:$PATH npm ci --ignore-scripts --no-audit --no-fund) || { rm -rf "$M"; exit 1; }
fi
B=$PREFIX/elm/bin
if [ ! -x "$B/elm" ]; then
  mkdir -p "$B"
  curl -fsSL -o "$B/elm.gz" https://github.com/elm/compiler/releases/download/0.19.1/binary-for-linux-64-bit.gz
  echo "e44af52bb27f725a973478e589d990a6428e115fe1bb14f03833134d6c0f155c  $B/elm.gz" | sha256sum -c -
  gunzip -f "$B/elm.gz"
  chmod +x "$B/elm"
fi
# One compilation fetches the packages into ELM_HOME.
W=$PREFIX/elm/warmup
if [ ! -f "$W/done" ]; then
  mkdir -p "$W/src"
  cp "$HERE/elm.json" "$W/"
  cp "$HERE/v1/Main.elm" "$W/src/"
  (cd "$W" && ELM_HOME="$PREFIX/elm/home" "$B/elm" make src/Main.elm --output=/dev/null)
  touch "$W/done"
fi
