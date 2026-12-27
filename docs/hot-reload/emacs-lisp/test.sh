#!/bin/bash
# NO_SWAP=1 keeps the new source from being loaded: the test has to fail then.
exec emacs -Q --batch -l main.el
