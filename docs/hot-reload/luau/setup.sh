#!/bin/bash
# Installs the standalone Luau 0.751 of the official release below $PREFIX/luau. No root; needs curl, python3 and a network.
set -eu
dir=${PREFIX:?}/luau
stamp=$dir/done-$(cksum < "$0" | cut -d' ' -f1)
[ -f "$stamp" ] && exit 0
rm -rf "$dir"; mkdir -p "$dir/bin"
curl -fsSL -o "$dir/luau.zip" https://github.com/luau-lang/luau/releases/download/0.751/luau-ubuntu.zip
echo "5078ded062b0fbc9a9250974b4bcaa6cd10886c24ca4cefa75ef6ab6bd4af1e9  $dir/luau.zip" | sha256sum -c -
python3 -I -m zipfile -e "$dir/luau.zip" "$dir/bin"
chmod +x "$dir/bin/luau"
echo 0.751 > "$dir/version"
touch "$stamp"
