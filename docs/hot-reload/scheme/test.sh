#!/bin/bash
# NO_SWAP=1 keeps the new source from being loaded: the test has to fail then.
export XDG_CACHE_HOME=/tmp
CHEZ=$(scheme --script chez.ss) || exit 1
export CHEZ CHEZ_VERSION=$(scheme --version 2>&1)
exec guile main.scm
