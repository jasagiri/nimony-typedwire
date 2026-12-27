#!/bin/bash
# One pwsh process runs main.ps1. The test puts other versions of shop.ps1 in place and reads what the
# program prints. The variable NO_REPLACE=1 leaves the file alone, to see that the test then fails.
set -u
export PREFIX=${PREFIX:-$HOME/.cache/hot-reload}
PWSH=$PREFIX/powershell/7.7.1/pwsh
export HOME=$PWD/home POWERSHELL_TELEMETRY_OPTOUT=1 POWERSHELL_UPDATECHECK=Off NO_COLOR=1
mkdir -p home && cp v1/shop.ps1 . && : > loads

say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
fail() { echo "$1" >&2; tail -n 5 out >&2; cat loads >&2; exit 1; }
of() { echo "$2" | tr ' ' '\n' | sed -n "s/^$1=//p"; }
last() { grep -a '^T ' out | tail -n 1; }
wait_for() {
  local i
  for i in $(seq 300); do
    last | grep -q "$1" && return 0
    sleep 0.1
  done
  fail "did not happen: $2"
}
save() {
  [ -n "${NO_REPLACE:-}" ] && return 0
  cp "$1/shop.ps1" next && mv next shop.ps1
}

echo "pwsh: $($PWSH -NoProfile -c '$PSVersionTable.PSVersion.ToString()')"
$PWSH -NoProfile -NonInteractive -File main.ps1 > out 2>&1 &
PWSH_PID=$!
trap 'kill $PWSH_PID 2>/dev/null' EXIT
wait_for 'word=old' "the program starts"
sleep 2
a=$(last); pid=$(of pid "$a")

save v2
wait_for 'word=new' "the new code arrives"
sleep 3
b=$(last)
if [ "$(of pid "$b")" = "$pid" ] && [ "$(of count "$b")" -gt "$(of count "$a")" ] && [ "$(of price "$b")" = 5 ]; then
  # A counter raised as often as the one elsewhere was kept only if it is level with it: one that started
  # again stays behind, however long the test waits.
  if [ "$(of kept "$b")" -ge "$(of count "$b")" ]; then k=yes; else k=partly; fi
else k=no; fi
say keeps-state $k "with \$global:kept ??= 0 in the replaced file: that counter went on from $(of kept "$a") to $(of kept "$b") and the one outside from $(of count "$a") to $(of count "$b") in the same session, price $(of price "$b"); a plain \$global:plain = 0 starts again ($(of own "$a") to $(of own "$b"))"
case ",$(of fresh "$b")," in *,Discount,*) ;; *) fail "a new object has no new field" ;; esac
case ",$(of old "$b")," in
  *,Discount,*) say new-fields yes "the object made before has the field" ;;
  *) say new-fields no "a new object has the field Discount, the object made before has only $(of old "$b")" ;;
esac
if [ "$(of body "$b")" = new ]; then say loop-moves-on yes "the running loop runs the new body"
else say loop-moves-on no "the running loop goes on with the old body; a function it calls by name is the new one"; fi

save misfit
wait_for 'word=misfit' "the changed class is evaluated"
sleep 1
m=$(last)
if grep -q refused loads; then
  say refuses-misfit yes "refused: $(grep refused loads | tail -n 1)"
else
  say refuses-misfit no "accepted without a message: Price is $(of type "$m") in the object made before and $(of freshtype "$m") in a new one"
fi

before=$(of count "$(last)")
save v1
wait_for 'word=old' "the version before arrives"
sleep 1
c=$(last)
[ "$(of pid "$c")" = "$pid" ] && [ "$(of count "$c")" -gt "$before" ] || fail "the counter started again"
say way-back partly "no command: evaluating the old file again defines the old functions, the counter at $(of count "$c")"

echo "Import-Module -Force: $($PWSH -NoProfile -NonInteractive -File module.ps1) (two calls before the reload)"
