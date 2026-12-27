#!/bin/bash
# Installs perl=5.44.0 (conda-forge) and what follows below $PREFIX/perl. No root; needs curl and a network.
set -eu
dir=${PREFIX:?}/perl
stamp=$dir/done-$(cksum < "$0" | cut -d' ' -f1)
[ -f "$stamp" ] && exit 0
rm -rf "$dir"; mkdir -p "$dir"
curl -fsSL -o "$dir/micromamba" https://github.com/mamba-org/micromamba-releases/releases/download/2.3.3-0/micromamba-linux-64
chmod +x "$dir/micromamba"
MAMBA_ROOT_PREFIX="$dir/root" "$dir/micromamba" create -q -y --no-rc -p "$dir/env" --override-channels -c conda-forge 'perl=5.44.0'
mkdir -p "$dir/lib/Module"
curl -fsSL -o "$dir/lib/Module/Refresh.pm" https://raw.githubusercontent.com/bestpractical/module-refresh/0.18/lib/Module/Refresh.pm
rm -rf "$dir/root" # the package and index caches
touch "$stamp"
