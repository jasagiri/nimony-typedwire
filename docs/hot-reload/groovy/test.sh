#!/bin/bash
# The classes are compiled once; Main loads the other versions at run time.
set -e
mkdir -p out
groovyc -d out v1/Shop.groovy
exec groovy -cp out Main.groovy
