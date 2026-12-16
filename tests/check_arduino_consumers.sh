#!/bin/bash
# Compile sketches from an installed archive. No board or upload is required.
set -euo pipefail
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
archive=$(realpath "$1")
unzip -q "$archive" -d "$root"
library="$root/boxrig"
pio pkg pack -o "$root" "$archive"
tarballs=("$root"/*.tar.gz)
test "${#tarballs[@]}" -eq 1
packed=${tarballs[0]}
# PlatformIO's default library filters exclude extras. Test the registry tarball too.
tar -tzf "$packed" > "$root/files"
for license in LICENSE extras/utf8proc/LICENSE.md extras/libpng/LICENSE extras/zlib/LICENSE; do
    grep -Fx "$license" "$root/files"
done

for sketch in BoxrigWrover BoxrigVT BoxrigGraphics BoxrigScroll Sprite; do
    flags=()
    source="$archive"
    platform=espressif32
    board=esp-wrover-kit
    fqbn=esp32:esp32:esp32wroverkit
    example="$library/examples/$sketch"
    if [[ $sketch == Sprite ]]; then
        example=tests/lovyangfx/Sprite
        platform=espressif8266
        board=nodemcuv2
        fqbn=esp32:esp32:esp32s3
    elif [[ $sketch != BoxrigWrover ]]; then
        mapfile -t flags < "$example/build_opt.h"
        if [[ $sketch == BoxrigGraphics ]]; then source=$packed; fi
    fi
    arduino-cli compile --fqbn "$fqbn" --library "$library" "$example"
    mkdir -p "$root/$sketch/src"
    cp "$example"/* "$root/$sketch/src/"
    cat >"$root/$sketch/platformio.ini" <<EOF_CONFIG
[env:display]
platform = $platform
board = $board
framework = arduino
lib_deps = file://$source
build_flags = ${flags[*]}
EOF_CONFIG
    pio run -d "$root/$sketch"
done
