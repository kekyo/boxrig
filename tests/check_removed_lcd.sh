#!/bin/sh
set -eu
test ! -e examples/esp_wrover_kit/lcd.c
test ! -e examples/esp_wrover_kit/lcd.h
if grep -Ei 'ucglib|WROVER_LCD_(DMA|DIFF)|esp-wrover-kit-lgfx|^\[env:esp-wrover-kit\]' platformio.ini examples/esp_wrover_kit/* tests/check_wrover_lcd.sh; then exit 1; fi
