#!/bin/bash
# Build and consume just the release archive, with no include paths into the checkout.
set -euo pipefail
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
version=$(npx --yes screw-up format -f -e '{version}')
./build_package.sh --target arduino
unzip -q "artifacts/boxrig-$version-arduino.zip" -d "$root"
unzip -q "artifacts/boxrig-$version-arduino-vt.zip" -d "$root"
unzip -q "artifacts/boxrig-$version-arduino-graphics.zip" -d "$root"
cp tests/lovyangfx/{test_display.cpp,test_selection.cpp,test_scrollback.cpp,Arduino.h,LovyanGFX.hpp} "$root/"
cd "$root"
grep -Fxq "version=$version" boxrig/library.properties
test -s boxrig/examples/BoxrigWrover/BoxrigWrover.ino
test -s boxrig/LICENSE
# Arduino compiles all translation units below src, including subdirectories.
while read -r file; do
    "${CC:-cc}" -std=c99 -Wall -Wextra -Werror -Iboxrig/src -c "$file" -o "$(basename "$file").o"
done < <(find boxrig/src -name '*.c')
mapfile -t sources < <(find boxrig/src -name '*.cpp')
"${CXX:-c++}" -std=c++20 -Wall -Wextra -Werror -DARDUINO -I. -Iboxrig/src test_display.cpp \
    "${sources[@]}" ./*.o -o display
./display

# Only the extracted VT package is visible while building this consumer.
cat > vt.cpp <<'CPP'
#include <boxrig_vt.h>
#include "boxrig-vt/examples/BoxrigVT/SampleGlyphs.h"
#include <cassert>
#include <cstring>

int main()
{
    lgfx::LGFXBase lcd(320, 240);
    Boxrig terminal;
    assert(terminal.begin(lcd) == BOXRIG_STATUS_OK);
    assert(terminal.columns() == 80 && terminal.rows() == 30);
    terminal.print("\033[?1049hA字\033[6n\033[16t");
    assert(terminal.draw() == BOXRIG_STATUS_OK);
    const uint8_t *bytes;
    const char expected[] = "\033[1;4R\033[6;8;4t";
    assert(boxrig_terminal_output_peek(terminal.terminal(), &bytes) == sizeof(expected) - 1);
    assert(!memcmp(bytes, expected, sizeof(expected) - 1));
    terminal.end();
    BoxrigConfig config;
    config.glyph = sample_glyph;
    assert(terminal.begin(lcd, config) == BOXRIG_STATUS_OK);
    terminal.print("\033[?25l\033[38;2;255;255;255;48;2;0;0;0me\xcc\x81字");
    assert(terminal.draw() == BOXRIG_STATUS_OK);
    assert(lcd.pixels[2] == 0xffff && lcd.pixels[1] == 0);
    for (int x = 4; x < 12; ++x) assert(lcd.pixels[320 + x] == 0xffff);
}
CPP
mkdir objects
while read -r file; do
    "${CC:-cc}" -std=c99 -Wall -Wextra -Werror -Iboxrig-vt/src -c "$file" -o "objects/$(basename "$file").o"
done < <(find boxrig-vt/src -name '*.c')
mapfile -t sources < <(find boxrig-vt/src -name '*.cpp')
"${CXX:-c++}" -std=c++20 -Wall -Wextra -Werror -DARDUINO -I. -Iboxrig-vt/src vt.cpp \
    "${sources[@]}" objects/*.o -o vt
./vt
echo "PASS installed VT archive, UTF-8 width and geometry"

# Reject a sketch compiled with a different Boxrig layout from its library.
"${CXX:-c++}" -std=c++20 -Wall -Wextra -Werror -DARDUINO -I. -Iboxrig-vt/src \
    -DBOXRIG_LGFX_SELECTION=1 -c vt.cpp -o mismatched.o
if "${CXX:-c++}" -std=c++20 -DARDUINO -I. -Iboxrig-vt/src mismatched.o \
    "${sources[@]}" objects/*.o -o unsafe 2>mismatch.log; then
    echo "FAIL a selection-enabled sketch linked against a disabled VT library" >&2
    exit 1
fi
grep -q 'Boxrig' mismatch.log

# The optional controls must work from the installed VT package alone.
for feature in scrollback selection; do
    "${CXX:-c++}" -std=c++20 -Wall -Wextra -Werror -DARDUINO -I. -Iboxrig-vt/src -Iboxrig-vt/src/lovyangfx \
        -DBOXRIG_LGFX_SCROLLBACK=1 -DBOXRIG_LGFX_SELECTION=1 "test_$feature.cpp" \
        "${sources[@]}" objects/*.o -o "$feature"
    "./$feature"
done

# The graphics archive enables both core and compositor without sketch flags.
cat > graphics.cpp <<'CPP'
#include <boxrig_graphics.h>
#include <cassert>
int main()
{
    lgfx::LGFXBase lcd(8, 8);
    Boxrig vt;
    BoxrigConfig c;
    c.limits.graphicsStorageBytes = 4096;
    c.limits.graphicsDecodeBytes = 131072;
    c.limits.graphicsImages = c.limits.graphicsPlacements = 2;
    assert(!vt.begin(lcd, c));
    vt.print("\033[?25l\033_Ga=T,i=1,f=100,C=1;"
             "iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAYAAABytg0kAAAAF0lEQVR4nGP4z8Dw"
             "n+E/QwMDmP7/vx4AP1cH+TNnSIYAAAAASUVORK5CYII=\033\\");
    assert(!vt.draw() && lcd.pixels[0] == 0xf800);
}
CPP
mkdir graphic-objects
while read -r file; do
    "${CC:-cc}" -std=c99 -Wall -Wextra -Werror -Iboxrig-graphics/src -c "$file" -o "graphic-objects/$(basename "$file").o"
done < <(find boxrig-graphics/src -name '*.c')
mapfile -t sources < <(find boxrig-graphics/src -name '*.cpp')
"${CXX:-c++}" -std=c++20 -Wall -Wextra -Werror -DARDUINO -I. -Iboxrig-graphics/src graphics.cpp \
    "${sources[@]}" graphic-objects/*.o -lm -o graphics
./graphics
echo "PASS installed graphics archive, PNG decoded and composited"
