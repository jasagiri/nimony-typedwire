#!/bin/bash
set -u
php=${PREFIX:?}/php/env/bin/php
cp v1/shop.php shop.php
port=$((20000 + RANDOM % 20000))
"$php" -d opcache.enable=1 -d opcache.validate_timestamps=1 -d opcache.revalidate_freq=0 \
  -d opcache.file_update_protection=0 -S 127.0.0.1:$port router.php > server.log 2>&1 &
server=$!
trap 'kill $server 2>/dev/null' EXIT
"$php" main.php $port || { cat server.log >&2; exit 1; }
"$php" cli.php || exit 1
data=$("$php" session.php write) || exit 1
"$php" session.php added "$data" && "$php" session.php type "$data"
