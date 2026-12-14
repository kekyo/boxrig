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
"${CXX:-c++}" -std=c++20 -Wall -Wextra -Werror -O2 -Iinclude -I"$example" -DARDUINO \
    -Itests/lovyangfx -Isrc/lovyangfx $flags tests/lovyangfx/test_demo.cpp \
    src/lovyangfx/boxrig.cpp "$root/demo.o" "$root/libboxrig.a" -o "$root/arduino-ui"
"$root/arduino-ui" tests/lovyangfx/demo.rgb565 > "$root/arduino.rgb"
cmp "$root/boxrig.rgb" "$root/arduino.rgb"
echo "PASS synchronous and DMA transfers match all 54 reference screens"
