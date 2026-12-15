#!/bin/bash
# Compile from the archives alone. Leave the user's sketchbook and board untouched.
set -euo pipefail
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
for variant in compact vt graphics; do
    if [[ $variant == compact ]]; then
        archive=$(realpath "$1")
        library=boxrig
        sketch=BoxrigWrover
    elif [[ $variant == vt ]]; then
        archive=$(realpath "${1%-arduino.zip}-arduino-vt.zip")
        library=boxrig-vt
        sketch=BoxrigVT
    else
        archive=$(realpath "${1%-arduino.zip}-arduino-graphics.zip")
        library=boxrig-graphics
        sketch=BoxrigGraphics
    fi
    unzip -q "$archive" -d "$root"
    example="$root/$library/examples/$sketch"
    arduino-cli compile --fqbn esp32:esp32:esp32wroverkit --library "$root/$library" "$example"
    pio pkg pack -o "$root" "$archive"
    mkdir -p "$root/$variant/src"
    cp "$example"/* "$root/$variant/src/"
    cat >"$root/$variant/platformio.ini" <<EOF_CONFIG
[env:display]
platform = espressif32
board = esp-wrover-kit
framework = arduino
lib_deps = file://$archive
EOF_CONFIG
    pio run -d "$root/$variant"
done
# Set the same C++ macros for the user sketch and all sources in the library.
flags="-DBOXRIG_LGFX_SCROLLBACK=1 -DBOXRIG_LGFX_SELECTION=1"
example="$root/boxrig-vt/examples/BoxrigScroll"
arduino-cli compile --fqbn esp32:esp32:esp32wroverkit --library "$root/boxrig-vt" \
    --build-property "compiler.cpp.extra_flags=$flags" "$example"
mkdir -p "$root/scroll/src"
cp "$example"/* "$root/scroll/src/"
cp "$root/vt/platformio.ini" "$root/scroll/"
echo "build_flags = $flags" >> "$root/scroll/platformio.ini"
pio run -d "$root/scroll"
arduino-cli compile --fqbn esp32:esp32:esp32s3 --library "$root/boxrig" tests/lovyangfx/Sprite
