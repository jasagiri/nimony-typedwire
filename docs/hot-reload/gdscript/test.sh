#!/bin/bash
# Script.reload(keep_state) in a headless Godot.
rm -rf work && mkdir work && cp -r main.gd v1 v2 misfit work/ && cp v1/shop.gd work/shop.gd
printf '[application]\nconfig/name="shop"\n' > work/project.godot
timeout 60 godot --headless --path work --script main.gd || exit 1
# the same reload while the loop runs in a thread
cp v1/shop.gd work/shop.gd
THREAD=1 timeout 60 godot --headless --path work --script main.gd > thread.log 2>&1
rc=$?
grep -E "^thread:|handle_crash" thread.log
echo "thread: the process ended with exit code $rc"
