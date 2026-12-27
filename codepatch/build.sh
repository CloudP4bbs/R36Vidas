#!/bin/bash
# Builds codepatch with the .NET SDK (dotnet on PATH, or $DOTNET):
#   out/any/codepatch           for this machine (dotnet out/any/codepatch.dll ...)
#   out/linux-arm64/codepatch   self-contained single file for the aarch64 handheld (no .NET there)
# Packages come from NuGet (Mono.Cecil; for linux-arm64 the .NET runtime pack).
set -euo pipefail
cd "$(dirname "$0")"
DOTNET=${DOTNET:-$(command -v dotnet || echo "$HOME/.dotnet/dotnet")}
export DOTNET_ROOT=${DOTNET_ROOT:-$(dirname "$DOTNET")} DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
"$DOTNET" build codepatch.csproj -c Release -o out/any -v q -nologo | grep -E "error|warn" || true
[ -f out/any/codepatch.dll ] || { echo "codepatch: build failed"; exit 1; }
"$DOTNET" publish codepatch.csproj -c Release -r linux-arm64 --self-contained -p:PublishSingleFile=true \
  -p:PublishTrimmed=true -p:InvariantGlobalization=true -p:DebugType=none -p:TrimmerRemoveSymbols=true \
  -o out/linux-arm64 -v q -nologo | grep -E "error|warn" || true
[ -f out/linux-arm64/codepatch ] || { echo "codepatch: linux-arm64 publish failed"; exit 1; }
if LC_ALL=C grep -a -q -F "$PWD" out/linux-arm64/codepatch; then
  echo "codepatch: out/linux-arm64/codepatch names $PWD (delete obj/ and build again)"; exit 1
fi
echo "built out/any/codepatch.dll, out/linux-arm64/codepatch"
