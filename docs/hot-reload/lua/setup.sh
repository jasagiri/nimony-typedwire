#!/bin/bash
# Installs lua=5.4.8 (conda-forge) and what follows below $PREFIX/lua. No root; needs curl and a network.
set -eu
dir=${PREFIX:?}/lua
stamp=$dir/done-$(cksum < "$0" | cut -d' ' -f1)
[ -f "$stamp" ] && exit 0
rm -rf "$dir"; mkdir -p "$dir"
curl -fsSL -o "$dir/micromamba" https://github.com/mamba-org/micromamba-releases/releases/download/2.3.3-0/micromamba-linux-64
chmod +x "$dir/micromamba"
MAMBA_ROOT_PREFIX="$dir/root" "$dir/micromamba" create -q -y --no-rc -p "$dir/env" --override-channels -c conda-forge 'lua=5.4.8'
mkdir -p "$dir/lib"
curl -fsSL -o "$dir/lib/lume.lua" https://raw.githubusercontent.com/rxi/lume/v2.3.0/lume.lua
rm -rf "$dir/root" # the package and index caches
touch "$stamp"
