#!/bin/bash
# One process. The test saves another shop.dart and asks the VM service for reloadSources, the call that
# hot reload is made of. The variable NO_REPLACE=1 leaves the file alone, to see that the test then fails.
set -u
export PREFIX=${PREFIX:-$HOME/.cache/hot-reload}
export PATH=$PREFIX/dart/3.14.5/dart-sdk/bin:$PATH HOME=$PWD/home
mkdir -p home && cp v1/shop.dart .
dart --disable-analytics > /dev/null 2>&1

say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
fail() { echo "$1" >&2; tail -n 20 out >&2; exit 1; }
of() { echo "$2" | tr ' ' '\n' | sed -n "s/^$1=//p"; }
last() { grep -a '^[TE] ' out | tail -n 1; }
wait_for() {
  local i
  for i in $(seq 300); do
    last | grep -q "$1" && return 0
    sleep 0.1
  done
  fail "did not happen: $2"
}

dart --enable-vm-service=0 --disable-service-auth-codes main.dart > out 2>&1 &
VM=$!
trap 'kill $VM 2>/dev/null' EXIT
wait_for 'word=old .*loop=old' "the program starts"
url=
for i in $(seq 200); do
  url=$(grep -ao 'http://127.0.0.1:[0-9]*/' out | head -n 1)
  [ -n "$url" ] && break
  sleep 0.1
done
[ -n "$url" ] || fail "no VM service"
isolate=$(curl -fsS --noproxy '*' "${url}getVM" | grep -o 'isolates/[0-9]*' | head -n 1)
# save VERSION: the reply of the VM is in $REPLY_TEXT.
save() {
  REPLY_TEXT=
  [ -n "${NO_REPLACE:-}" ] && return 0
  cp "$1/shop.dart" shop.dart
  # The VM compares modification times in whole seconds.
  sleep 1; touch shop.dart
  REPLY_TEXT=$(curl -fsS --noproxy '*' "${url}reloadSources?isolateId=$isolate") || fail "no reply to reloadSources"
}
echo "dart: $(dart --version | sed 's/.*version: \([^ ]*\).*/\1/')"
sleep 2
a=$(last)

save v2
wait_for 'word=new' "the new code arrives"
sleep 2
b=$(last)
kill -0 $VM || fail "the process ended"
# A counter raised as often as the one elsewhere was kept only if it is level with it: one that started
# again stays behind, however long the test waits.
if [ "$(of count "$b")" -ge "$(of outside "$b")" ] && [ "$(of outside "$b")" -gt "$(of outside "$a")" ] && [ "$(of price "$b")" = 5 ]; then k=yes; else k=no; fi
say keeps-state $k "in the same process the counter that shop.dart starts at 0 went on from $(of count "$a") to $(of count "$b") and the one of main.dart from $(of outside "$a") to $(of outside "$b"), price $(of price "$b")"
if [ "$(of discount "$b")" = 7 ]; then
  say new-fields yes "the object made before has the field, with the value of its initializer (7)"
else
  say new-fields no "the old object shows: $b"
fi
if [ "$(of loop "$b")" = new ]; then say loop-moves-on yes "the running loop runs the new body"
elif [ "$(of again "$b")" = new ]; then say loop-moves-on no "a running while loop goes on with the old body; a loop that calls itself by name again after an await (again()) does get the new one, but the event loop starts that round, so it does not count"
else say loop-moves-on no "the running async loop goes on with the old body"; fi

save misfit
sleep 3
m=$(last)
if echo "$REPLY_TEXT" | grep -q '"success":true'; then
  case $m in
    E\ *) say refuses-misfit no "the reload is accepted, and then every call that reads the field throws: ${m#E }" ;;
    *word=misfit*) say refuses-misfit no "accepted: the old object shows price $(of price "$m")" ;;
    *) fail "unexpected: $m" ;;
  esac
else
  wait_for 'word=new' "the program goes on after the refusal"
  say refuses-misfit yes "reloadSources reports no success and the program goes on"
fi

before=$(grep -a '^T ' out | tail -n 1); before=$(of count "$before")
save v1
wait_for 'word=old' "the version before arrives"
c=$(last)
[ "$(of count "$c")" -gt "$before" ] && [ "$(of count "$c")" -ge "$(of outside "$c")" ] || fail "the counter started again"
say way-back partly "no command: reloading the source of the version before runs the old code, the counter at $(of count "$c")"
