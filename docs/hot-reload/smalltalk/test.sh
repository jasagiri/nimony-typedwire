#!/bin/bash
# NO_SWAP=1 keeps the new source from being loaded: the test has to fail then.
# The image is copied, because Pharo writes its changes next to it.
mkdir -p /tmp/image && cp /opt/image/* /tmp/image/ && cp -R main.st v1 v2 misfit /tmp/image/
cd /tmp/image && exec /opt/pharo/pharo --headless Pharo.image st main.st --quit
