#!/bin/bash
# The .NET SDK from the official distribution and FsiX.Daemon from NuGet, below $PREFIX/f-sharp.
# The second run does nothing.
set -eu
V=10.0.405
HASH=04194d97c08e371b9a91fa0617ad23dc6b228d3f7c776201c01af1433d569f95f3f30c88c6617c3bbc70f54eb8b4c4333a8b02bdb3ec80fb684dce54e2a37da5
D=${PREFIX:?}/f-sharp/dotnet-$V
FSIX=$PREFIX/f-sharp/fsix-daemon-0.1.4
if [ ! -x "$D/dotnet" ]; then
mkdir -p "$D.part"
curl -fsSL -o "$D.tar.gz" "https://builds.dotnet.microsoft.com/dotnet/Sdk/$V/dotnet-sdk-$V-linux-x64.tar.gz"
echo "$HASH  $D.tar.gz" | sha512sum -c -
tar xzf "$D.tar.gz" -C "$D.part"
rm "$D.tar.gz"
mv "$D.part" "$D"
fi
# Away from the nuget.config of the test, which has no source.
cd "$PREFIX/f-sharp"
export DOTNET_ROOT=$D DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
export NUGET_PACKAGES=$PREFIX/f-sharp/packages
[ -x "$FSIX/fsix-daemon" ] || "$D/dotnet" tool install FsiX.Daemon --version 0.1.4 --tool-path "$FSIX"
