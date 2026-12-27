#!/bin/bash
# libshop.so is the program that runs; each other version is a live patch of it.
set -eu
FLAGS="-O2 -fPIC -fpatchable-function-entry=16,14 -Wall"
gcc $FLAGS -shared -Wl,--build-id v1/shop.c -o libshop.so
gcc -O2 -Wall main.c -o main -L. -lshop -Wl,-rpath,/t -pthread
for v in v2 misfit; do
  gcc $FLAGS -shared -Wl,--build-id $v/patch.c -o $v.so -L. -lshop
  printf '/t/%s.so\n@/t/libshop.so\nstep:step_%s\nshop_loop:shop_loop_%s\n' $v $v $v > $v.dsc
  ulp packer $v.dsc          # writes the metadata into $v.so
done
