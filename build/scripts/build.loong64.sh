#!/usr/bin/env bash

# Build a self-contained linux-loongarch64 (loong64) publication with the
# native .NET 10 SDK. NativeAOT/ILCompiler is not available for loongarch64,
# so DisableAOT=true is required to produce the apphost + runtime files that
# the deb packaging script expects.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

DOTNET_BIN="${DOTNET:-}"
if [[ -z "$DOTNET_BIN" ]]; then
    if command -v dotnet >/dev/null 2>&1 && [[ "$(dotnet --version 2>/dev/null)" == "10.0.100" ]]; then
        DOTNET_BIN=dotnet
    elif [[ -x /opt/dotnet/dotnet ]]; then
        DOTNET_BIN=/opt/dotnet/dotnet
    else
        echo "error: .NET SDK 10.0.100 (linux-loongarch64) not found; set DOTNET=/path/to/dotnet" >&2
        exit 1
    fi
fi

sdk_version="$("$DOTNET_BIN" --version)"
if [[ "$sdk_version" != "10.0.100" ]]; then
    echo "error: this port needs .NET SDK 10.0.100 (new-world loongarch64 ABI), found $sdk_version" >&2
    echo "hint: install the community build from loongson-community/dotnet-unofficial-build" >&2
    exit 1
fi

DEST="$ROOT/build/SourceGit"
rm -rf "$DEST"

"$DOTNET_BIN" publish \
    -c Release \
    -r linux-loongarch64 \
    --self-contained true \
    -p:DisableAOT=true \
    -o "$DEST" \
    src/SourceGit.csproj

find "$DEST" -maxdepth 1 -type f \( -name '*.pdb' -o -name '*.dbg' \) -delete
mv "$DEST/SourceGit" "$DEST/sourcegit"

echo "Published loong64 payload to $DEST"
