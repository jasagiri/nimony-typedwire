#!/bin/bash
dir=${PREFIX:?}/julia
export JULIA_DEPOT_PATH="$dir/depot:" JULIA_PKG_OFFLINE=true
exec "$dir/julia-1.13.5/bin/julia" --startup-file=no --project="$dir/project" main.jl
