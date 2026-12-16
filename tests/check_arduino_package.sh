#!/bin/bash
# Consume the same extracted source tree under the compiler settings of each sketch.
set -euo pipefail
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
version=$(npx --yes screw-up format -f -e '{version}')
if [[ $# == 0 ]]; then
    ./build_package.sh --target arduino
    set -- "artifacts/boxrig-$version-arduino.zip"
fi
unzip -q "$1" -d "$root"
cp tests/lovyangfx/{test_display.cpp,test_selection.cpp,test_scrollback.cpp,Arduino.h,LovyanGFX.hpp} "$root/"
cd "$root"
grep -Fxq "version=$version" boxrig/library.properties
grep -Fxq "version: \"$version\"" boxrig/idf_component.yml
node -e 'const p = require("./boxrig/library.json"); if (p.name !== "boxrig" || p.version !== process.argv[1]) process.exit(1)' "$version"
test -s boxrig/examples/BoxrigWrover/BoxrigWrover.ino
test -s boxrig/LICENSE
# Only the extracted package is visible while building this consumer.
cat > vt.cpp <<'CPP'
#include <boxrig.h>
#include "boxrig/examples/BoxrigVT/SampleGlyphs.h"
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
    assert(!boxrig_terminal_output_consume(terminal.terminal(), sizeof(expected) - 1));
    terminal.print("\033_Ga=q,i=1,f=24,s=1,v=1;AAAA\033\\");
    assert(!boxrig_terminal_output_peek(terminal.terminal(), &bytes));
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
# Check PNG and zlib independently on the first pixel of a blank display.
cat > graphics.cpp <<'CPP'
#include <boxrig.h>
#include <cassert>
int main()
{
    const char *commands[] = {
        "\033_Ga=T,i=1,f=100,C=1;"
        "iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAYAAABytg0kAAAAF0lEQVR4nGP4z8Dw"
        "n+E/QwMDmP7/vx4AP1cH+TNnSIYAAAAASUVORK5CYII=\033\\",
        "\033_Ga=T,i=1,C=1,f=24,s=2,v=2,o=z;eJz7z8DA8B+E////DwAd7gX7\033\\",
    };
    for (auto command : commands) {
        lgfx::LGFXBase lcd(8, 8);
        Boxrig vt;
        BoxrigConfig c;
        c.limits.graphicsStorageBytes = 4096;
        c.limits.graphicsDecodeBytes = 131072;
        c.limits.graphicsImages = c.limits.graphicsPlacements = 2;
        assert(!vt.begin(lcd, c));
        vt.print("\033[?25l");
        vt.print(command);
        assert(!vt.draw() && lcd.pixels[0] == 0xf800);
    }
}
CPP
# Arduino compiles all translation units below src, including subdirectories.
mapfile -t sources < <(find boxrig/src -name '*.c')
renderer=boxrig/src/lovyangfx/boxrig.cpp
cxx=("${CXX:-c++}" -std=c++20 -Wall -Wextra -Werror -DARDUINO -I. -Iboxrig/src)
for variant in compact vt graphics; do
    flags=()
    if [[ $variant != compact ]]; then flags+=(-DBOXRIG_VT=1); fi
    if [[ $variant == graphics ]]; then flags+=(-DBOXRIG_KITTY_GRAPHICS=1); fi
    mkdir "$variant"
    for file in "${sources[@]}"; do
        "${CC:-cc}" -std=c99 -Wall -Wextra -Werror -Iboxrig/src "${flags[@]}" \
            -c "$file" -o "$variant/${file##*/}.o"
    done
    "${cxx[@]}" "${flags[@]}" -c "$renderer" -o "$variant/ui.o"
    nm --defined-only "$variant"/*.o > "$variant/symbols"
    if [[ $variant != graphics ]] && grep -Eq ' (png_read_info|inflate)$' "$variant/symbols"; then exit 1; fi
    if [[ $variant == compact ]]; then
        if grep -q ' utf8proc_encode_char$' "$variant/symbols"; then exit 1; fi
        "${cxx[@]}" test_display.cpp compact/*.o -o display
        ./display
    elif [[ $variant == vt ]]; then
        "${cxx[@]}" "${flags[@]}" vt.cpp vt/*.o -o unicode
        ./unicode
        echo "PASS installed VT archive, UTF-8 width and geometry"
    else
        "${cxx[@]}" "${flags[@]}" graphics.cpp graphics/*.o -o images
        ./images
        echo "PASS installed graphics archive, PNG and zlib decoded and composited"
    fi
    # The optional controls only affect the C++ renderer.
    if [[ $variant == compact ]]; then continue; fi
    for scroll in 0 1; do
        for select in 0 1; do
            controls=()
            if ((scroll)); then controls+=(scrollback); fi
            if ((select)); then controls+=(selection); fi
            for feature in "${controls[@]}"; do
                "${cxx[@]}" "${flags[@]}" -DBOXRIG_LGFX_SCROLLBACK=$scroll -DBOXRIG_LGFX_SELECTION=$select \
                    "test_$feature.cpp" "$renderer" "$variant"/*.c.o -o "$feature"
                "./$feature"
            done
        done
    done
done

if "${cxx[@]}" -DBOXRIG_KITTY_GRAPHICS=1 -fsyntax-only graphics.cpp 2>invalid.log; then
    echo "FAIL graphics without VT" >&2
    exit 1
fi
grep -q 'BOXRIG_KITTY_GRAPHICS requires BOXRIG_VT' invalid.log

# Reject a sketch compiled with a different Boxrig layout from its library.
for flags in '-DBOXRIG_VT=1' '-DBOXRIG_VT=1 -DBOXRIG_LGFX_SELECTION=1'; do
    read -ra options <<< "$flags"
    "${cxx[@]}" "${options[@]}" -c vt.cpp -o mismatched.o
    variant=compact
    if [[ $flags == *SELECTION* ]]; then variant=vt; fi
    if "${cxx[@]}" mismatched.o "$variant"/*.o -o unsafe 2>mismatch.log; then
        echo "FAIL incompatible sketch linked against $variant" >&2
        exit 1
    fi
    grep -q 'Boxrig' mismatch.log
done
if "${cxx[@]}" -DBOXRIG_VT=1 vt.cpp vt/ui.o compact/*.c.o -o mixed 2>mixed.log; then
    echo "FAIL compact C core linked against a VT renderer" >&2
    exit 1
fi
grep -q boxrig_terminal_create mixed.log
