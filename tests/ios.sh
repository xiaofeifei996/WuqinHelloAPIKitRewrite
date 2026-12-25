#!/bin/sh
# Non-Theos diagnostics: no Logos syntax is used by the current .xm files.
set -eu
cd "$(dirname "$0")/.."
arch=${1:?Specify arm64e or arm64}
case "$arch" in arm64|arm64e) ;; *) exit 2;; esac
out=${2:?Specify a new directory outside this source tree}
: "${IOS_CC:?Clang wrapper with the selected SDK}"
: "${IOS_LD:?Darwin linker wrapper with -dylib, platform and SDK flags}"
: "${SUBSTRATE_INCLUDE:?Set to the directory containing substrate.h}"
: "${SUBSTRATE_LIB:?Set to the directory containing libsubstrate.tbd or libsubstrate.dylib}"
mkdir "$out"
for f in Sources/*.m Hooks/*.xm; do
    case "$f" in *.xm) language=objective-c++;; *) language=objective-c;; esac
    echo "CC $arch $f"
    "$IOS_CC" -target "$arch-apple-ios16.0" -fobjc-arc -fblocks -IHeaders -ISources -I"$SUBSTRATE_INCLUDE" \
        -Wall -Werror -Oz -x "$language" -c "$f" -o "$out/${f##*/}.o"
done
python3 tests/check_macho.py "$arch" object "$out"/*.o
name=WuqinHelloAPIKitRewrite.dylib
echo "LINK requested=$arch"
"$IOS_LD" -arch "$arch" -install_name "@rpath/$name" -dead_strip -x \
    -framework Foundation -framework UIKit -L"$SUBSTRATE_LIB" -lsubstrate \
    -lobjc -lSystem -lc++ "$out"/*.o -o "$out/$name"
python3 tests/check_macho.py "$arch" dylib "$out/$name"
