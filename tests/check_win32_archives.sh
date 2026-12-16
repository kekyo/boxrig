#!/bin/bash
# Compile consumers against both Windows SDKs without rebuilding them.
set -euo pipefail
repository=$(pwd)
version=$1
amd64_compiler=$2
i686_compiler=$3
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
mkdir -p "$repository/build/tests/package-consumers"
unset PKG_CONFIG_PATH
for arch in amd64 i686; do
    sdk="$root/boxrig-$version-win32-$arch"
    unzip -q "artifacts/$(basename "$sdk").zip" -d "$root"
    bash tests/check_sdk_contents.sh "$sdk"
    compiler="$amd64_compiler"
    if [ "$arch" = i686 ]; then compiler="$i686_compiler"; fi
    export PKG_CONFIG_LIBDIR="$sdk/lib/pkgconfig"
    read -ra core_flags < <(pkg-config --cflags --libs boxrig)
    read -ra ui_flags < <(pkg-config --cflags --libs boxrig-win32)
    "$compiler" -std=c99 -Wall -Wextra -Wpedantic -Werror tests/win32/test_core_package.c \
        "${core_flags[@]}" \
        -o "$repository/build/tests/package-consumers/$arch.exe"
    for driver in selection_history selection_layout_provider; do
        "$compiler" -std=c99 -Wall -Wextra -Wpedantic -Werror \
            "$repository/tests/test_$driver.c" "${ui_flags[@]}" \
            -o "$repository/build/tests/package-consumers/$arch-$driver.exe"
    done
    pkg-config --exists boxrig-win32 boxrig-render-ogl boxrig-win32-ogl \
        boxrig-render-d3d11 boxrig-win32-d3d11
    test -s "$sdk/bin/boxrig_term.exe"
    test -s "$sdk/bin/boxrig_term_launcher.exe"
    test -s "$sdk/bin/boxrig_emitter.exe"
    test -s "$sdk/bin/boxrig-render-ogl.dll"
    test -s "$sdk/bin/boxrig-win32-ogl.dll"
    test -s "$sdk/share/licenses/boxrig/MinGW-w64-LICENSE.txt"
done
printf '%s\n' 'PASS packaged Windows SDKs (amd64/i686)'
