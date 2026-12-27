#!/bin/bash
# NO_SWAP=1 keeps the new source from being loaded: the test has to fail then.
mkdir -p live && cp v1/shop.rkt live/shop.rkt
exec racket main.rkt
