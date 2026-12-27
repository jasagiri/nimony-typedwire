#!/bin/bash
# Installs php=8.5.14 (conda-forge) below $PREFIX/php. No root; needs curl and a network.
set -eu
dir=${PREFIX:?}/php
stamp=$dir/done-$(cksum < "$0" | cut -d' ' -f1)
[ -f "$stamp" ] && exit 0
rm -rf "$dir"; mkdir -p "$dir"
curl -fsSL -o "$dir/micromamba" https://github.com/mamba-org/micromamba-releases/releases/download/2.3.3-0/micromamba-linux-64
chmod +x "$dir/micromamba"
MAMBA_ROOT_PREFIX="$dir/root" "$dir/micromamba" create -q -y --no-rc -p "$dir/env" --override-channels -c conda-forge 'php=8.5.14'
rm -rf "$dir/root" # the package and index caches
touch "$stamp"
