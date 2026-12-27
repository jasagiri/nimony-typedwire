#!/bin/bash
# Nothing is run for Beef, see the reason on each line.
why="Beef swaps code only for a program that runs under its IDE; the releases are Windows installers, and hot swapping on Linux needs the IDE built from source with an LLDB backend that is in no release"
for key in keeps-state new-fields loop-moves-on refuses-misfit way-back; do
    printf '%s\tnot tested\t%s\n' "$key" "$why"
done
