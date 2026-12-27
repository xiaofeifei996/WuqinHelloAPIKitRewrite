#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/hello-native.XXXXXX")
trap 'rm -f "$work/native"; rmdir "$work"' EXIT
# Like the .xm caller, exercise the C exports across the ObjC++ / ObjC boundary.
xcrun clang -fobjc-arc -fblocks -Wall -Wextra -IHeaders -ISources \
    Sources/WuqinHelloAPIKitRewriteNative.m Sources/WuqinHelloAPIKitRewriteRuntime.m \
    tests/WuqinHelloAPIKitRewriteNativeTests.mm -framework Foundation -lc++ -o "$work/native"

# Each process gets fresh runtime classes and registration state.
for scenario in reenter new-only fallback absent bad-abi bad-gate unknown-array dict gate mismatch host refused isolated isolated-refused; do
    "$work/native" "$scenario"
done
