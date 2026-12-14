#!/bin/bash
# Compile from the archive alone. Leave the user's sketchbook and board untouched.
set -euo pipefail
archive=$(realpath "$1")
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
unzip -q "$archive" -d "$root"
example="$root/boxrig/examples/BoxrigWrover"
arduino-cli compile --fqbn esp32:esp32:esp32wroverkit --library "$root/boxrig" "$example"
arduino-cli compile --fqbn esp32:esp32:esp32s3 --library "$root/boxrig" tests/lovyangfx/Sprite
pio pkg pack -o "$root" "$archive"
mkdir -p "$root/consumer/src"
cp "$example"/* "$root/consumer/src/"
cat >"$root/consumer/platformio.ini" <<EOF_CONFIG
[env:display]
platform = espressif32
board = esp-wrover-kit
framework = arduino
lib_deps = file://$archive
EOF_CONFIG
pio run -d "$root/consumer"
