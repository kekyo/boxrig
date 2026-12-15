#!/bin/sh
# Replay the public compact terminal on a deferred memory display.
set -eu
make_command=$1
root=$2
flags="-DBOXRIG_FEATURE_COMPACT_CELLS=1 -DBOXRIG_FEATURE_LOG_CURSOR=1 -DBOXRIG_FEATURE_ENCODING_HOOKS=0"
"$make_command" BUILD_DIR="$root" CPPFLAGS="$flags" core

example=examples/esp_wrover_kit
"${CC:-cc}" -std=c99 -Wall -Wextra -Werror -O2 tests/test_wrover_video.c -o "$root/video-check"

"${CC:-cc}" -std=c99 -Wall -Wextra -Werror -c "$example/demo.c" -o "$root/demo.o"
"${CXX:-c++}" -std=c++20 -Wall -Wextra -Werror -O2 -DESP_PLATFORM -Iinclude -I"$example" \
    -Itests/lovyangfx -Isrc/lovyangfx $flags tests/lovyangfx/test_demo.cpp \
    src/lovyangfx/boxrig.cpp "$root/demo.o" "$root/libboxrig.a" -o "$root/boxrig-ui"
"$root/boxrig-ui" tests/lovyangfx/demo.rgb565 > "$root/boxrig.rgb"
"$root/video-check" < "$root/boxrig.rgb"
# In the penultimate display state, repeat the first row in place of the
# second one. The final screen and the 24 bottom-row changes are still correct.
cp "$root/boxrig.rgb" "$root/repeated.rgb"
dd if="$root/boxrig.rgb" of="$root/repeated.rgb" bs=$((320 * 3)) count=13 \
    skip=$((52 * 240)) seek=$((52 * 240 + 13)) conv=notrunc 2>/dev/null
if "$root/video-check" < "$root/repeated.rgb" > "$root/repeated.log" 2>&1; then
    echo "FAIL a missing scroll state went undetected" >&2
    exit 1
fi
"${CXX:-c++}" -std=c++20 -Wall -Wextra -Werror -O2 -Iinclude -I"$example" -DARDUINO \
    -Itests/lovyangfx -Isrc/lovyangfx $flags tests/lovyangfx/test_demo.cpp \
    src/lovyangfx/boxrig.cpp "$root/demo.o" "$root/libboxrig.a" -o "$root/arduino-ui"
"$root/arduino-ui" tests/lovyangfx/demo.rgb565 > "$root/arduino.rgb"
cmp "$root/boxrig.rgb" "$root/arduino.rgb"
echo "PASS synchronous and DMA transfers match all 54 reference screens"
