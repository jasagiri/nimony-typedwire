#!/bin/bash
# NO_SWAP=1 keeps the new source from being loaded: the test has to fail then.
exec java -cp "$(cat classpath)" clojure.main main.clj
