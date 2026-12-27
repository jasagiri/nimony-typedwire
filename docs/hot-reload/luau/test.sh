#!/bin/bash
echo "luau: $(cat "${PREFIX:?}/luau/version")"
exec "$PREFIX/luau/bin/luau" main.luau
