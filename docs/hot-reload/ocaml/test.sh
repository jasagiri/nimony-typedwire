#!/bin/bash
set -eu
libs="-I +unix -I +threads -I +dynlink"
mkdir -p build/host
cp host/*.ml build/host/
(cd build/host &&
  ocamlfind ocamlopt -package threads.posix,dynlink -linkpkg -linkall cart.ml api.ml host.ml -o ../run)
# A plugin is built against the interfaces of the host. fields/ and misfit/
# bring their own cart.ml, as a later version of the program would.
for v in v1 v2 fields misfit; do
  mkdir -p "build/$v"
  cp "$v"/*.ml "build/$v/"
  inc="-I ../host"
  if [ -f "build/$v/cart.ml" ]; then
    cp host/api.ml "build/$v/"
    (cd "build/$v" && ocamlfind ocamlopt -package threads.posix -c cart.ml api.ml)
    inc="-I ."
  fi
  (cd "build/$v" && ocamlfind ocamlopt -package threads.posix $inc -shared -o plugin.cmxs plugin.ml)
done
echo "ocaml: $(ocamlopt -version)"
exec build/run
