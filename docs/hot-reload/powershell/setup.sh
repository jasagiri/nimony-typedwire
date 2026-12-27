#!/bin/bash
# PowerShell from the official release, below $PREFIX/powershell. The second run does nothing.
set -eu
V=7.7.1
HASH=a65a8c81e51dbc4d4f492c737b0a0c635444107748bfb470b04819932dde79eb
D=${PREFIX:?}/powershell/$V
[ -x "$D/pwsh" ] && exit 0
mkdir -p "$D.part"
curl -fsSL -o "$D.tar.gz" "https://github.com/PowerShell/PowerShell/releases/download/v$V/powershell-$V-linux-x64.tar.gz"
echo "$HASH  $D.tar.gz" | sha256sum -c -
tar xzf "$D.tar.gz" -C "$D.part"
chmod +x "$D.part/pwsh"
rm "$D.tar.gz"
mv "$D.part" "$D"
