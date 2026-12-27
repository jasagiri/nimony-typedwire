#!/bin/bash
# Chez Scheme 10.4.1 and Idris 2 0.8.0, both built from their release sources below $PREFIX/idris. Takes
# some minutes; needs gcc, make, gmp, curses, uuid and a network. The second run does nothing.
set -eu
dir=${PREFIX:?}/idris
[ -f "$dir/done-0.8.0" ] && exit 0
mkdir -p "$dir/src"
cd "$dir/src"
curl -fsSL -o csv.tar.gz https://github.com/cisco/ChezScheme/releases/download/v10.4.1/csv10.4.1.tar.gz
echo "2e74952db7bc177f0c3602e2217a341ba677d733eec4cd7726418c3a4e1ef308  csv.tar.gz" | sha256sum -c -
curl -fsSL -o idris2.tar.gz https://github.com/idris-lang/Idris2/archive/refs/tags/v0.8.0.tar.gz
echo "7b85226098c5dee96a0a77c892932d2e9fab8e5a5c2d08a0525520e1f4405551  idris2.tar.gz" | sha256sum -c -
tar xzf csv.tar.gz
tar xzf idris2.tar.gz
(cd csv10.4.1 && ./configure --threads --disable-x11 --installprefix="$dir/chez" && make -j4 && make install)
PATH=$dir/chez/bin:$PATH
(cd Idris2-0.8.0 && make bootstrap SCHEME=scheme PREFIX="$dir/idris2" && make install PREFIX="$dir/idris2")
touch "$dir/done-0.8.0"
