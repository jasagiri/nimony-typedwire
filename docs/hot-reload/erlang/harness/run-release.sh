#!/bin/bash
# Makes the releases from build/1..3 and runs drive.erl in a node with release 1.
#   run-release.sh COUNTER_MODULE LOOPS_MODULE [extra erl arguments]
set -eu
counter=$1 loops=$2
shift 2
erlc -o harness harness/*.erl
mkdir -p drive-ebin && mv harness/drive.beam drive-ebin/
escript harness/release.escript "$counter" "$loops"
for v in 2 3; do mv "releases/$v/relup" "releases/$v/relup.made"; done
LOOPS=$loops exec erl -noshell -boot start_sasl -pa lib/demo-1/ebin drive-ebin "$@" \
  -sasl releases_dir "\"$PWD/releases\"" sasl_error_logger false \
  -kernel logger_level emergency -s drive main
