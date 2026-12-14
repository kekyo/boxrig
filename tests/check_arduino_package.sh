#!/bin/bash
# Build and consume just the release archive, with no include paths into the checkout.
set -euo pipefail
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
version=$(npx --yes screw-up format -f -e '{version}')
./build_package.sh --target arduino
unzip -q "artifacts/boxrig-$version-arduino.zip" -d "$root"
cp tests/lovyangfx/{test_display.cpp,Arduino.h,LovyanGFX.hpp} "$root/"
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
