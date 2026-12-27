#!/bin/sh
# change.sh HOST:PORT VERSION: over ssh this would bring the source to the machine.
# The pause is for the viewer.
sleep 1
cd "w$(($(echo "$1" | cut -d: -f2) - 7070))" && cp "../versions/$2.nim" worker.nim
exec nifexec reload "$(cat main)"
