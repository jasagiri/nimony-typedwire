#!/bin/bash
# The .NET SDK from the official distribution, below $PREFIX/visual-basic. The second run does nothing.
set -eu
V=11.0.101
HASH=295c0ef8402bc44557afca3ec502aae5cff0fd3b0311e3aa617b15b04d5346bec039012c109fc27f116ab4db2b96f3af0846d72b38dfc5fd7d1aa2c0fc2d6c06
D=${PREFIX:?}/visual-basic/dotnet-$V
[ -x "$D/dotnet" ] && exit 0
mkdir -p "$D.part"
curl -fsSL -o "$D.tar.gz" "https://builds.dotnet.microsoft.com/dotnet/Sdk/$V/dotnet-sdk-$V-linux-x64.tar.gz"
echo "$HASH  $D.tar.gz" | sha512sum -c -
tar xzf "$D.tar.gz" -C "$D.part"
rm "$D.tar.gz"
mv "$D.part" "$D"
