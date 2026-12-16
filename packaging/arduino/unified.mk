# Stage a source library whose consumers choose the core at compile time.
include src/core/compact.mk
include tools/codegen/rules.mk
common := codec.c encoding.c io.c parser.c printable_vector.c utf8.c
compact := $(filter-out $(common),$(notdir $(COMPACT_CORE_SOURCES)))
vt := clock.c dcs.c disabled.c history.c input.c interpreter.c notification.c \
    regex.c screen.c terminal.c text.c unicode.c
graphics := $(notdir $(wildcard src/core/graphics*.c))
core := $(addprefix src/core/,$(common) $(compact) $(vt) $(graphics))
png := $(filter-out deps/libpng/pngtest.c,$(wildcard deps/libpng/png*.c))
zlib := $(filter-out deps/zlib/gz%.c,$(wildcard deps/zlib/*.c))

.PHONY: arduino-library
arduino-library: $(CODEGEN_DIR)/generate-arduino-metadata.mjs
	test -n "$(ARDUINO_DIR)"
	mkdir -p "$(ARDUINO_DIR)/src/boxrig" "$(ARDUINO_DIR)/src/lovyangfx" \
		"$(ARDUINO_DIR)/extras/core" "$(ARDUINO_DIR)/extras/utf8proc"
	cp LICENSE "$(ARDUINO_DIR)/"
	cp packaging/espidf/Kconfig "$(ARDUINO_DIR)/"
	cp docs/ja/platforms/lovyangfx.md "$(ARDUINO_DIR)/README_ja.md"
	cp docs/en/platforms/lovyangfx.md "$(ARDUINO_DIR)/README.md"
	cp packaging/arduino/boxrig.h packaging/arduino/utf8proc.h "$(ARDUINO_DIR)/src/"
	cp packaging/arduino/config.h include/boxrig/terminal.h include/boxrig/regex.h include/boxrig/status.h "$(ARDUINO_DIR)/src/boxrig/"
	cp include/boxrig/config.h "$(ARDUINO_DIR)/src/boxrig/features.h"
	cp src/lovyangfx/boxrig.h src/lovyangfx/boxrig.cpp src/lovyangfx/boxrig_options.h \
		src/lovyangfx/font4x8.h src/lovyangfx/font8x13.h "$(ARDUINO_DIR)/src/lovyangfx/"
	cp $(core) src/core/*.h src/core/graphics_diacritics.inc "$(ARDUINO_DIR)/extras/core/"
	cp src/simd.h "$(ARDUINO_DIR)/extras/"
	cp deps/utf8proc/utf8proc.c deps/utf8proc/utf8proc.h deps/utf8proc/utf8proc_data.c deps/utf8proc/LICENSE.md "$(ARDUINO_DIR)/extras/utf8proc/"
	mkdir -p "$(ARDUINO_DIR)/src/ui" "$(ARDUINO_DIR)/extras/libpng/scripts" "$(ARDUINO_DIR)/extras/zlib"
	cp src/ui/pixel_rows.h "$(ARDUINO_DIR)/src/ui/"
	cp src/lovyangfx/images.h "$(ARDUINO_DIR)/src/lovyangfx/"
	cp $(png) deps/libpng/png*.h packaging/embedded/pnglibconf.h deps/libpng/LICENSE "$(ARDUINO_DIR)/extras/libpng/"
	cp deps/libpng/scripts/pnglibconf.h.prebuilt "$(ARDUINO_DIR)/extras/libpng/scripts/"
	cp $(zlib) deps/zlib/*.h deps/zlib/LICENSE "$(ARDUINO_DIR)/extras/zlib/"
	cp packaging/arduino/png.h packaging/arduino/zlib.h "$(ARDUINO_DIR)/src/"
	mkdir -p "$(ARDUINO_DIR)/examples"
	cp -R examples/BoxrigWrover examples/BoxrigVT examples/BoxrigScroll examples/BoxrigGraphics "$(ARDUINO_DIR)/examples/"
	for example in BoxrigVT BoxrigScroll BoxrigGraphics; do \
		cp examples/BoxrigWrover/WroverKit.h "$(ARDUINO_DIR)/examples/$$example/" || exit 1; \
	done
	node $(CODEGEN_DIR)/generate-arduino-metadata.mjs "$(ARDUINO_DIR)" "$(BOXRIG_VERSION)" unified \
		"$(addprefix core/,$(common))" "$(addprefix core/,$(compact))" "$(addprefix core/,$(vt)) utf8proc/utf8proc.c" \
		"$(addprefix core/,$(graphics)) $(patsubst deps/%,%,$(png) $(zlib))"
