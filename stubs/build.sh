#!/bin/sh
# Builds the two ARM64 stubs (XInputInterface, DS4InputBridge) that the PC build P/Invokes but
# never ships for ARM. Needs clang + lld with an aarch64 target (no libc/sysroot needed: -nostdlib).
set -e
cd "$(dirname "$0")"
CC=${CC:-clang}
T="--target=aarch64-linux-gnu -fPIC -shared -fuse-ld=lld -nostdlib"
$CC $T -Wl,-soname,libXInputInterface.so -o libXInputInterface.so xinput.c
$CC $T -Wl,-soname,libDS4InputBridge.so  -o libDS4InputBridge.so  ds4.c
file libXInputInterface.so libDS4InputBridge.so
