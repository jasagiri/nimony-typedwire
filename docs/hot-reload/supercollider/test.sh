#!/bin/bash
# One interpreter and one audio server (JACK with its dummy driver, no sound device). The test types
# code into sclang, as an editor does. The variable NO_REPLACE=1 types no new definitions, to see that
# the test then fails.
set -u
export PREFIX=${PREFIX:-$HOME/.cache/hot-reload}
R=$PREFIX/supercollider/root
W=$PWD
export HOME=$W/home XDG_RUNTIME_DIR=$W
export LD_LIBRARY_PATH=$R/usr/lib:$R/usr/lib/libproxy:$R/usr/lib/pulseaudio
export QT_QPA_PLATFORM=offscreen QT_PLUGIN_PATH=$R/usr/lib/qt6/plugins QTWEBENGINE_DISABLE_SANDBOX=1
export JACK_DRIVER_DIR=$R/usr/lib/jack JACK_DEFAULT_SERVER=hotreload$$
mkdir -p home
sed -i "s|SCSYNTH|$R/usr/bin/scsynth|; s|PLUGINS|$R/usr/lib/SuperCollider/plugins|" main.scd
printf 'includePaths:\n    - %s\n    - %s\nexcludeDefaultPaths: true\n' $R/usr/share/SuperCollider/SCClassLibrary $W/ext > conf.yaml

say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
fail() { echo "$1" >&2; tail -n 30 out >&2; exit 1; }
of() { echo "$2" | tr ' ' '\n' | sed -n "s/^$1=//p"; }
last() { grep -a '^T word=' out | tail -n 1; }
wait_for() {
  local i
  for i in $(seq 600); do
    grep -a "$1" out > /dev/null && return 0
    sleep 0.1
  done
  fail "did not happen: $2"
}
wait_last() {
  local i
  for i in $(seq 600); do
    last | grep -q "$1" && return 0
    sleep 0.1
  done
  fail "did not happen: $2"
}
ev() { printf '%s\n' "$1" >&7; }
# change CODE: types code that brings other definitions.
change() {
  [ -n "${NO_REPLACE:-}" ] || ev "$1"
}

setsid $R/usr/bin/jackd -n $JACK_DEFAULT_SERVER --no-realtime -d dummy > jack.log 2>&1 &
JACK=$!
mkfifo keys
exec 7<>keys
setsid $R/usr/bin/sclang -l conf.yaml <&7 > out 2>&1 &
LANG_PID=$!
trap 'kill -TERM -- -$LANG_PID -$JACK 2>/dev/null; sleep 1; kill -KILL -- -$LANG_PID -$JACK 2>/dev/null' EXIT

wait_for 'Welcome to SuperCollider' "the interpreter starts"
echo "SuperCollider: $(grep -ao 'Welcome to SuperCollider [0-9]*[.][0-9]*[.][0-9]*' out | head -n 1 | sed 's/.* //')"
ev '"main.scd".load;'
wait_last 'word=old .*tdef=old .*plain=old' "the program starts"
sleep 3
a=$(last)

change '"v2/change.scd".load;'
wait_last 'word=new .*tdef=new' "the new code arrives"
sleep 0.5
b=$(last)
sleep 2
if [ "$(of count "$b")" -gt "$(of count "$a")" ] && [ "$(of price "$b")" = 5 ] && [ "$(of bus "$b")" = "$(of bus "$a")" ]; then
  # A counter raised as often as the one elsewhere was kept only if it is level with it: one that started
  # again stays behind, however long the test waits.
  if [ "$(of kept "$b")" -ge "$(of count "$b")" ]; then k=yes; else k=partly; fi
else k=no; fi
say keeps-state $k "with ~keptCount = ~keptCount ? 0 in the replaced file: that counter went on from $(of kept "$a") to $(of kept "$b") and the one outside from $(of count "$a") to $(of count "$b") in the same interpreter, the object and the bus of the sound stay (bus $(of bus "$b")); a plain ~plainCount = 0 starts again ($(of own "$a") to $(of own "$b"))"
b2=$(last)
[ "$(of turns "$b")" -lt "$(of turns "$a")" ] || fail "the Tdef loop did not start from the top"
[ "$(of plain "$b2")" = old ] && plain="a loop of a plain Routine goes on with the old body" || plain="a plain Routine runs the new body too"

# The sound of the object is made at audio rate. Another rate, other channels and a thing that is no
# source are given to it.
change 'Ndef(\tone, { LFNoise0.kr(1) });'
change '("R" ++ " rate " ++ Ndef(\tone).rate).postln;'
change 'Ndef(\tone, { [SinOsc.ar(1), SinOsc.ar(2)] });'
change '("R" ++ " channels " ++ Ndef(\tone).numChannels).postln;'
change 'Ndef(\tone, "nonsense");'
wait_for '^R channels' "the other sources are answered"
wait_for '^\^\^ The preceding error dump' "the string is answered"
sleep 1
rate=$(sed -n 's/^R rate //p' out | tail -n 1)
channels=$(sed -n 's/^R channels //p' out | tail -n 1)
grep -a 'adopted proxy output signal to audio rate' out > /dev/null || fail "no message about the rate"
grep -a 'wrapped channels from 2 to 1' out > /dev/null || fail "no message about the channels"
grep -a "ERROR: 'prepareForProxySynthDef'" out > /dev/null || fail "no error for the string"
before=$(of count "$(last)")
sleep 1
[ "$(of count "$(last)")" -gt "$before" ] || fail "the program stopped"

change '"v1/again.scd".load;'
wait_last 'word=old .*tdef=old' "the version before arrives"
c=$(last)
[ "$(of count "$c")" -gt "$before" ] || fail "the counter started again"

if [ "$(of plain "$b2")" = old ]; then
  say loop-moves-on partly "only a loop started as a Tdef runs the new body, from its top (its local count of turns went from $(of turns "$a") to $(of turns "$b")); $plain"
else
  say loop-moves-on yes "$plain"
fi

# A field more in a class, and another type of price: a changed class takes effect by compiling the class library again.
cp v2-class/Cart.sc ext/Cart.sc
change 'thisProcess.recompile;'
for i in $(seq 600); do
  [ "$(grep -ac 'Welcome to SuperCollider' out)" -ge 2 ] && break
  sleep 0.1
done
[ "$(grep -ac 'Welcome to SuperCollider' out)" -ge 2 ] || fail "the class library is not compiled again"
ev '("R" ++ " cart " ++ ~cart ++ " discount " ++ Cart.new.discount).postln;'
wait_for '^R cart' "the object is asked for"
reply=$(grep -a '^R cart' out | tail -n 1)
case $reply in
  "R cart nil discount 7")
    say new-fields no "the class gets the field only by compiling the library again, which drops the interpreter's objects: ~cart is nil afterwards"
    say refuses-misfit yes "a changed class is compiled only with the objects dropped, so no new code meets the old object; a source of another rate or channel count given to a playing proxy is converted with a message" ;;
  *) fail "unexpected reply: $reply" ;;
esac
say way-back partly "no command: evaluating the old definitions again brings the old code back, the counter at $(of count "$c")"
