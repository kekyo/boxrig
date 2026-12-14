#!/bin/sh
# Build the same compact core and Ucglib font used by the ESP-WROVER-KIT.
set -eu
make_command=$1
root=$2
flags="-DBOXRIG_FEATURE_COMPACT_CELLS=1 -DBOXRIG_FEATURE_LOG_CURSOR=1 -DBOXRIG_FEATURE_ENCODING_HOOKS=0"
"$make_command" BUILD_DIR="$root" CPPFLAGS="$flags" core

mkdir -p "$root/lib"
ucg="$root/lib/Ucglib/src"
if [ ! -f "$ucg/clib/ucg.h" ]; then
    pio pkg install --library 'olikraus/Ucglib@^1.5.2' --storage-dir "$root/lib" --no-save
fi
for file in init dev_msg_api dev_default_cb clip ccs pixel line font pixel_font_data rotate; do
    "${CC:-cc}" -std=c99 -O2 -c "$ucg/clib/ucg_$file.c" -o "$root/ucg_$file.o"
done
example=examples/esp_wrover_kit
"${CC:-cc}" -std=c99 -Wall -Wextra -Werror -O2 -Iinclude -I"$ucg" -I"$example" $flags \
    tests/test_wrover_lcd.c "$example/lcd.c" "$example/demo.c" \
    "$root/libboxrig.a" "$root"/ucg_*.o -o "$root/driver"
"$root/driver" "$root/screen.ppm" > "$root/demo.rgb"
"${CC:-cc}" -std=c99 -Wall -Wextra -Werror -O2 -Iinclude -I"$ucg" -I"$example" $flags \
    tests/test_wrover_rows.c "$example/lcd.c" "$example/demo.c" \
    "$root/libboxrig.a" "$root"/ucg_*.o -o "$root/rows"
"$root/rows" < "$root/demo.rgb" > "$root/readback.log"
"$root/rows" diff < "$root/demo.rgb" > "$root/readback-diff.log"
cmp "$root/readback.log" "$root/readback-diff.log"
echo "PASS RGB565 rectangles match all Ucglib frames"
"${CC:-cc}" -std=c99 -Wall -Wextra -Werror -O2 tests/test_wrover_video.c -o "$root/video-check"
"$root/video-check" < "$root/demo.rgb"
echo "PASS ESP-WROVER-KIT colors, ASCII fallback, damage, block cursor, erase, wrap and scroll"

"${CC:-cc}" -std=c99 -Wall -Wextra -Werror -c "$example/demo.c" -o "$root/demo.o"
"${CXX:-c++}" -std=c++20 -Wall -Wextra -Werror -O2 -Iinclude -I"$example" \
    -Itests/lovyangfx -Isrc/lovyangfx $flags tests/lovyangfx/test_demo.cpp \
    src/lovyangfx/boxrig.cpp "$root/demo.o" "$root/libboxrig.a" -o "$root/boxrig-ui"
"$root/boxrig-ui" tests/lovyangfx/demo.rgb565 > "$root/boxrig.rgb"
"$root/video-check" < "$root/boxrig.rgb"
cmp tests/lovyangfx/demo.rgb565 "$root/readback.log"
echo "PASS synchronous and DMA transfers match all 54 reference screens"
