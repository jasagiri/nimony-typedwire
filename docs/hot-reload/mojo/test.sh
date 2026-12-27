#!/bin/bash
# Nothing is run for Mojo, see the reason on each line.
why="the Mojo 1.3.0 packages are under the MAX Platform Software License, whose terms have to be agreed to before use, and a build of the compiler from source was not attempted"
for key in keeps-state new-fields loop-moves-on refuses-misfit way-back; do
    printf '%s\tnot tested\t%s\n' "$key" "$why"
done
