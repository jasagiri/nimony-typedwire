#!/bin/bash
# Installs Julia 1.13.5 (official binary) and Revise 3.18.0 below $PREFIX/julia. No root; needs curl and a network.
set -eu
dir=${PREFIX:?}/julia
stamp=$dir/done-$(cksum < "$0" | cut -d' ' -f1)
[ -f "$stamp" ] && exit 0
rm -rf "$dir"; mkdir -p "$dir/project"
curl -fsSL -o "$dir/julia.tar.gz" https://julialang-s3.julialang.org/bin/linux/x64/1.13/julia-1.13.5-linux-x86_64.tar.gz
echo "3e43b510e4174d2cf711d181eeb6980f87116224eac9d8c9a0ec21d6ec8acad1  $dir/julia.tar.gz" | sha256sum -c -
tar -C "$dir" -xzf "$dir/julia.tar.gz"
rm "$dir/julia.tar.gz"
JULIA_DEPOT_PATH="$dir/depot:" "$dir/julia-1.13.5/bin/julia" --startup-file=no --project="$dir/project" \
  -e 'using Pkg; Pkg.add(PackageSpec(name = "Revise", version = "3.18.0")); Pkg.precompile(); using Revise'
touch "$stamp"
