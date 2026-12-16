#!/bin/bash
# Resolve the packaged component and all transitive dependencies outside the checkout.
set -euo pipefail
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
# Concurrent IDF and PlatformIO builds must not write the same bare Git index.
export IDF_COMPONENT_CACHE_PATH="$root/cache"
# The ESP-IDF container has no Node.js. CI supplies the already verified tag.
version=${3:-$(npx --yes screw-up format -f -e '{version}')}
repository=$(pwd)
unzip -q "$1" -d "$root"
git init -q -b main "$root/boxrig"
git -C "$root/boxrig" add .
git -C "$root/boxrig" -c user.name=Test -c user.email=test@example.org commit -qm "Test $version"
git -C "$root/boxrig" tag "$version"
revision=$(git -C "$root/boxrig" rev-parse HEAD)
cd "$root"
mkdir -p project/main
echo "$version" > project/version.txt
cat > project/CMakeLists.txt <<'CMAKE'
cmake_minimum_required(VERSION 3.16)
include($ENV{IDF_PATH}/tools/cmake/project.cmake)
project(display)
CMAKE
cat > project/main/CMakeLists.txt <<'CMAKE'
idf_component_register(SRCS "main.cpp")
CMAKE
cat > project/main/idf_component.yml <<EOF
dependencies:
  boxrig:
    git: "file://$root/boxrig"
    version: "$version"
EOF
if [[ $2 == examples ]]; then
    # Use the repository's demos but resolve the exact archive being tested.
    cp -R "$repository/examples" .
    cd examples/esp_wrover_idf
    rm -rf .pio managed_components dependencies.lock
    cp "$root/project/main/idf_component.yml" main/
    pio run -e lcd -e uart -e wifi -e graphics-wifi
    grep -F "$revision" dependencies.lock
    grep -F 'https://github.com/lovyan03/LovyanGFX.git' dependencies.lock
    grep -F 'version: 1.3.1' dependencies.lock
    exit 0
fi
cat > project/platformio.ini <<'INI'
[platformio]
src_dir = main
[env:display]
platform = espressif32
board = esp-wrover-kit
framework = espidf
board_build.partitions = partitions_singleapp_large.csv
INI
cat > project/main/main.cpp <<'CPP'
#include <boxrig.h>
#ifdef ARDUINO
#error "Native ESP-IDF must not require Arduino"
#endif
static lgfx::LGFX_Sprite lcd;
static Boxrig terminal;
extern "C" void app_main()
{
    lcd.createSprite(32, 32);
    BoxrigConfig config;
#if BOXRIG_KITTY_GRAPHICS
    config.limits.graphicsStorageBytes = 4096;
    config.limits.graphicsDecodeBytes = 131072;
    config.limits.graphicsImages = config.limits.graphicsPlacements = 2;
#endif
    if (terminal.begin(lcd, config) == BOXRIG_STATUS_OK) terminal.draw();
}
CPP
for mode in compact vt graphics; do
    echo "Building $mode with $2"
    cp -R project "$mode"
    cd "$mode"
    echo CONFIG_PARTITION_TABLE_SINGLE_APP_LARGE=y > sdkconfig.defaults
    echo CONFIG_ESPTOOLPY_FLASHSIZE_4MB=y >> sdkconfig.defaults
    if [[ $mode != compact ]]; then echo CONFIG_BOXRIG_VT=y >> sdkconfig.defaults; fi
    if [[ $mode == graphics ]]; then echo CONFIG_BOXRIG_KITTY_GRAPHICS=y >> sdkconfig.defaults; fi
    case $mode in
        compact) echo 'static_assert(Boxrig::cellWidth == 8);' ;;
        vt) echo 'static_assert(Boxrig::cellWidth == 4 && !BOXRIG_KITTY_GRAPHICS);' ;;
        graphics) echo 'static_assert(Boxrig::cellWidth == 4 && BOXRIG_KITTY_GRAPHICS);' ;;
    esac >> main/main.cpp
    case "$2" in
        idf) idf.py build ;;
        pio) pio run ;;
        *) exit 2 ;;
    esac
    grep -F "$revision" dependencies.lock
    grep -F 'https://github.com/lovyan03/LovyanGFX.git' dependencies.lock
    grep -F 'version: 1.3.1' dependencies.lock
    cp dependencies.lock original.lock
    if [[ $2 == idf ]]; then idf.py build; else pio run; fi
    cmp original.lock dependencies.lock
    cd ..
done
