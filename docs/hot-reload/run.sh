#!/bin/bash
# Runs the test of one or more languages and writes <language>/result.txt. See TESTS.md.
#   run.sh LANGUAGE...
# Exits with 1 if a test does not answer all questions.
set -u
[ $# -ge 1 ] || { sed -n '2,4p' "$0"; exit 2; }
HERE=$(cd "$(dirname "$0")" && pwd)
LIMIT=${LIMIT:-600}               # seconds for a test
BUILD_LIMIT=${BUILD_LIMIT:-3600}  # seconds for its image or its setup.sh
export PREFIX=${PREFIX:-$HOME/.cache/hot-reload}
ENGINE=$(command -v podman || command -v docker || true)
bad=0
for lang in "$@"; do
  dir="$HERE/$lang"; out="$dir/result.txt"; tmp=$(mktemp)
  if [ -f "$dir/Containerfile" ]; then
    [ -n "$ENGINE" ] || { echo "$lang: needs podman or docker"; bad=1; continue; }
    timeout "$BUILD_LIMIT" "$ENGINE" build -q -t "hot-reload-$lang" "$dir" > "$tmp.build" 2>&1 || { rc=$?; tail -20 "$tmp.build"; echo "$lang: the image does not build, exit code $rc (124: over $BUILD_LIMIT s)"; bad=1; continue; }
    timeout "$LIMIT" "$ENGINE" run --rm --init --network=none --cpus=2 --memory=4g "hot-reload-$lang" > "$tmp" 2> "$tmp.err"; rc=$?
  else
    [ ! -f "$dir/setup.sh" ] || timeout "$BUILD_LIMIT" bash "$dir/setup.sh" > "$tmp.build" 2>&1 || { rc=$?; tail -20 "$tmp.build"; echo "$lang: the setup fails, exit code $rc (124: over $BUILD_LIMIT s)"; bad=1; continue; }
    work=$(mktemp -d); cp -R "$dir/." "$work"
    (cd "$work" && timeout "$LIMIT" bash test.sh) > "$tmp" 2> "$tmp.err"; rc=$?
    rm -rf "$work"
  fi
  missing=
  for key in keeps-state new-fields loop-moves-on refuses-misfit way-back; do
    [ "$(grep -cP "^$key\t(yes|partly|no|not tested)\t.+" "$tmp")" = 1 ] || missing="$missing $key"
  done
  if [ $rc != 0 ] || [ -n "$missing" ]; then
    echo "$lang: exit code $rc, without an answer:${missing:- none}"; tail -n 20 "$tmp"; tail -n 20 "$tmp.err"; bad=1
  else
    { echo "date: $(date -u +%F)"; echo "system: $(uname -s) $(uname -r) $(uname -m)"; cat "$tmp"; } > "$out"
    echo "== $lang"; cat "$out"
  fi
  rm -f "$tmp" "$tmp.err" "$tmp.build"
done
exit $bad
