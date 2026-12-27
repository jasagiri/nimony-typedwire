#!/bin/bash
# The plug-in pattern of the AdaCore Gem: a host that unloads a stand-alone library and loads it again.
echo "ada: $(gnatmake --version | head -n 1), gprbuild $(dpkg-query -W gprbuild | cut -f2)"
./host || exit 1
./host loop-unload
echo "unload: the second process ended with exit code $?"
