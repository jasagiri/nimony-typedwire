#!/bin/bash
# SuperCollider, JACK and what they need, from the packages of the Arch Linux Archive named in
# packages.lock, unpacked below $PREFIX/supercollider without root. The packages fit an Arch Linux
# x86-64 of the same time: the libraries of the base system are taken from the host.
# The second run does nothing.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
D=${PREFIX:?}/supercollider
cmp -s "$HERE/packages.lock" "$D/installed.lock" && exit 0
rm -rf "$D/root" "$D/installed.lock"
mkdir -p "$D/pkgs" "$D/root"
while read -r hash url; do
  file=${url##*/}
  file=$D/pkgs/${file//%3A/:}
  [ -s "$file" ] || { curl -fsSL --retry 3 -o "$file.part" "$url" && mv "$file.part" "$file"; }
  echo "$hash  $file" | sha256sum -c --quiet -
  bsdtar xf "$file" -C "$D/root" --exclude '.*'
done < "$HERE/packages.lock"
cp "$HERE/packages.lock" "$D/installed.lock"
