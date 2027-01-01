#!/bin/bash
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -R "$1" "$tmp/Boxrig.xcframework"
cp tests/macos/sdk_client.m "$tmp/"
cd "$tmp"
sdk=Boxrig.xcframework/macos-arm64_x86_64
xcrun lipo "$sdk/libboxrig.a" -verify_arch arm64 x86_64
xcrun clang -Wall -Wextra -Werror -std=c99 -fobjc-arc -I"$sdk/Headers" sdk_client.m "$sdk/libboxrig.a" \
    -framework Foundation -framework AppKit -framework CoreFoundation -framework CoreGraphics \
    -framework CoreText -o sdk_client
./sdk_client
