#!/bin/bash
# The Dart SDK from the official archive, below $PREFIX/dart. The second run does nothing.
set -eu
V=3.14.5
HASH=a3adc63537fd9b84a3cc53bd3efff002f9360afb73ca9da6c43e1295e1b1051c
D=${PREFIX:?}/dart/$V
[ -x "$D/dart-sdk/bin/dart" ] && exit 0
rm -rf "$D.part"
mkdir -p "$D.part"
curl -fsSL -o "$D.zip" "https://storage.googleapis.com/dart-archive/channels/stable/release/$V/sdk/dartsdk-linux-x64-release.zip"
echo "$HASH  $D.zip" | sha256sum -c -
bsdtar xf "$D.zip" -C "$D.part"
rm "$D.zip"
mv "$D.part" "$D"
