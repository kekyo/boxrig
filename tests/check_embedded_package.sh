#!/bin/bash
# Consume the same extracted source tree under the compiler settings of each sketch.
set -euo pipefail
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
unzip -q "$1" -d "$root"
cp tests/lovyangfx/{test_display.cpp,Arduino.h,LovyanGFX.hpp} "$root/"
cd "$root"
cat > vt.cpp <<'CPP'
#include <boxrig.h>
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
}
CPP
# Arduino compiles all translation units below src, including subdirectories.
mapfile -t sources < <(find boxrig/src -name '*.c')
mapfile -t renderers < <(find boxrig/src -name '*.cpp')
cxx=("${CXX:-c++}" -std=c++20 -Wall -Wextra -Werror -DARDUINO -I. -Iboxrig/src)
for variant in compact vt; do
    flags=()
    if [[ $variant != compact ]]; then flags+=(-DBOXRIG_VT=1); fi
    mkdir "$variant"
    for file in "${sources[@]}"; do
        "${CC:-cc}" -std=c99 -Wall -Wextra -Werror -Iboxrig/src "${flags[@]}" \
            -c "$file" -o "$variant/${file##*/}.o"
    done
    "${cxx[@]}" "${flags[@]}" -c "${renderers[0]}" -o "$variant/ui.o"
    nm --defined-only "$variant"/*.o > "$variant/symbols"
    if grep -Eq ' (png_read_info|inflate)$' "$variant/symbols"; then exit 1; fi
    if [[ $variant == compact ]]; then
        if grep -q ' utf8proc_encode_char$' "$variant/symbols"; then exit 1; fi
        "${cxx[@]}" test_display.cpp compact/*.o -o display
        ./display
    else
        "${cxx[@]}" "${flags[@]}" vt.cpp vt/*.o -o unicode
        ./unicode
        echo "PASS installed VT archive, UTF-8 width and geometry"
    fi
done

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
