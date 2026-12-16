#!/bin/bash
# Build archives through the public entry point and consume the extracted SDKs.
set -euo pipefail
repository=$(pwd)
compiler=$1
amd64_compiler=$2
i686_compiler=$3
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
packages="$repository/artifacts"
version=$(npx --yes screw-up format -f -e '{version}')
linux_name="boxrig-$version-linux-$(uname -m)"
amd64_name="boxrig-$version-win32-amd64"

# Existing ZIP entries must not survive a new package build.
mkdir -p "$packages" "$root/$amd64_name"
printf 'obsolete documentation\n' > "$root/$amd64_name/README_ja.md"
cd "$root"
zip -q "$packages/$amd64_name.zip" "$amd64_name/README_ja.md"
"$repository/build_package.sh" --target native > "$root/build.log" 2>&1 || {
    cat "$root/build.log"
    exit 1
}
"$repository/build_package.sh" --target win32 >> "$root/build.log" 2>&1 || {
    cat "$root/build.log"
    exit 1
}
cd "$repository"
bash tests/check_win32_archives.sh "$version" "$amd64_compiler" "$i686_compiler"
sdk="$root/$linux_name"
tar -xzf "$packages/$linux_name.tar.gz" -C "$root"
bash tests/check_sdk_contents.sh "$sdk"
cd "$root"
for frontend in x11 gtk3 gtk4 wayland; do
    test -x "$sdk/bin/boxrig_term_$frontend"
done
test -x "$sdk/bin/boxrig_emitter"
test -s "$sdk/share/licenses/boxrig/Wayland-protocols-NOTICES.md"
cp "$repository/tests/win32/test_core_package.c" consumer.c
"$compiler" -std=c99 -Wall -Wextra -Wpedantic -Werror consumer.c \
    -I"$sdk/include" -L"$sdk/lib" -lboxrig -lm -o "$sdk/bin/consumer" \
    '-Wl,-rpath,$ORIGIN/../lib'
env -u LD_LIBRARY_PATH LD_BIND_NOW=1 "$sdk/bin/consumer"
export PKG_CONFIG_PATH="$sdk/lib/pkgconfig"
test "$(pkg-config --modversion boxrig)" = "$version"
"$compiler" -std=c99 -Wall -Wextra -Wpedantic -Werror \
    "$repository/tests/shared/consumer.c" \
    $(pkg-config --cflags --libs boxrig-ui boxrig-posix) -ldl \
    '-Wl,-rpath,$ORIGIN/../lib' -o "$sdk/bin/shared-consumer"
env -u LD_LIBRARY_PATH LD_BIND_NOW=1 "$sdk/bin/shared-consumer"
for driver in selection_history selection_layout_provider; do
    "$compiler" -std=c99 -Wall -Wextra -Wpedantic -Werror \
        "$repository/tests/test_$driver.c" $(pkg-config --cflags --libs boxrig-ui) \
        '-Wl,-rpath,$ORIGIN/../lib' -o "$sdk/bin/$driver"
    env -u LD_LIBRARY_PATH LD_BIND_NOW=1 "$sdk/bin/$driver"
done
for specification in \
    'boxrig-gtk3:gtk3/test_gtk3_package.c' \
    'boxrig-gtk4:gtk4/test_gtk4_package.c' \
    'boxrig-wayland:wayland/test_wayland_package.c' \
    'boxrig-x11-ogl:x11/test_x11_opengl_package.c' \
    'boxrig-wayland-ogl:wayland/test_wayland_opengl_package.c'; do
    package=${specification%%:*}
    source=${specification#*:}
    # Consume each Linux frontend through its shared-library metadata.
    "$compiler" -std=c99 -Wall -Wextra -Werror "$repository/tests/$source" \
        $(pkg-config --cflags --libs "$package") \
        '-Wl,-rpath,$ORIGIN/../lib' -o "$sdk/bin/$package-consumer"
    readelf -d "$sdk/bin/$package-consumer" > "$root/$package.dynamic"
    grep -Fq "[lib$package.so.0]" "$root/$package.dynamic"
    env -u LD_LIBRARY_PATH LD_BIND_NOW=1 "$sdk/bin/$package-consumer"
done
PKG_CONFIG_PATH="$sdk/lib/pkgconfig" pkg-config --exists \
    boxrig-gtk3 boxrig-gtk4 boxrig-wayland boxrig-render-ogl \
    boxrig-x11-ogl boxrig-wayland-ogl boxrig-notification \
    boxrig-background-gtk3 boxrig-background-gtk4 boxrig-background-wayland

printf '%s\n' 'PASS packaged Linux SDK'
