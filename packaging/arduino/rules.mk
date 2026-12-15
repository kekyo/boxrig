# Generate a self-contained feature configuration for each Arduino archive.
PROFILE ?= compact
BUILD_DIR := build/arduino-$(PROFILE)-sdk
include src/core/compact.mk
CPPFLAGS := -DBOXRIG_FEATURE_ENCODING_HOOKS=0
ifneq ($(filter vt graphics,$(PROFILE)),)
CPPFLAGS += -DBOXRIG_FEATURE_TEXT_MONITOR=0 -DBOXRIG_FEATURE_TEXT_RECOGNIZER=0 \
    -DBOXRIG_FEATURE_HISTORY_DEFLATE=0 -DBOXRIG_FEATURE_CHECKPOINT=0 \
    -DBOXRIG_FEATURE_KITTY_GRAPHICS=$(if $(filter graphics,$(PROFILE)),1,0)
sources := $(addprefix src/core/,clock.c codec.c dcs.c disabled.c encoding.c history.c input.c interpreter.c \
    io.c notification.c parser.c printable_vector.c regex.c screen.c terminal.c text.c unicode.c utf8.c)
else
CPPFLAGS += -DBOXRIG_FEATURE_COMPACT_CELLS=1 -DBOXRIG_FEATURE_LOG_CURSOR=1
sources := $(COMPACT_CORE_SOURCES)
endif
include tools/codegen/rules.mk

.PHONY: arduino-library
arduino-library: $(SDK_CONFIG) $(CODEGEN_DIR)/generate-arduino-metadata.mjs
	test -n "$(ARDUINO_DIR)"
	mkdir -p "$(ARDUINO_DIR)/src/boxrig" "$(ARDUINO_DIR)/src/core" "$(ARDUINO_DIR)/examples"
	node $(CODEGEN_DIR)/generate-arduino-metadata.mjs "$(ARDUINO_DIR)" "$(BOXRIG_VERSION)" "$(PROFILE)"
	cp LICENSE "$(ARDUINO_DIR)/"
	cp docs/ja/platforms/lovyangfx.md "$(ARDUINO_DIR)/README_ja.md"
	cp docs/en/platforms/lovyangfx.md "$(ARDUINO_DIR)/README.md"
	cp $(SDK_CONFIG) include/boxrig/terminal.h include/boxrig/regex.h include/boxrig/status.h "$(ARDUINO_DIR)/src/boxrig/"
	cp $(sources) src/core/codec.h src/core/dcs.h src/core/graphics.h src/core/log_controls.h \
		src/core/parser.h src/core/terminal_internal.h src/core/unicode.h "$(ARDUINO_DIR)/src/core/"
	cp src/simd.h "$(ARDUINO_DIR)/src/"
ifneq ($(filter vt graphics,$(PROFILE)),)
	mkdir -p "$(ARDUINO_DIR)/src/lovyangfx" "$(ARDUINO_DIR)/extras/utf8proc"
	cp src/core/regex.h "$(ARDUINO_DIR)/src/core/"
	cp src/lovyangfx/boxrig.h src/lovyangfx/boxrig.cpp src/lovyangfx/font4x8.h "$(ARDUINO_DIR)/src/lovyangfx/"
	cp packaging/arduino/boxrig_$(PROFILE).h packaging/arduino/utf8proc.c packaging/arduino/utf8proc.h "$(ARDUINO_DIR)/src/"
	cp deps/utf8proc/utf8proc.c deps/utf8proc/utf8proc.h deps/utf8proc/utf8proc_data.c deps/utf8proc/LICENSE.md "$(ARDUINO_DIR)/extras/utf8proc/"
ifeq ($(PROFILE),graphics)
	mkdir -p "$(ARDUINO_DIR)/src/ui" "$(ARDUINO_DIR)/src/libpng" "$(ARDUINO_DIR)/src/zlib" "$(ARDUINO_DIR)/src/scripts"
	cp src/core/graphics*.c src/core/graphics_diacritics.inc src/core/checkpoint_internal.h "$(ARDUINO_DIR)/src/core/"
	cp src/ui/pixel_rows.h "$(ARDUINO_DIR)/src/ui/"
	cp src/lovyangfx/images.h "$(ARDUINO_DIR)/src/lovyangfx/"
	cp src/lovyangfx/boxrig_options.h "$(ARDUINO_DIR)/src/lovyangfx/vt_options.h"
	cp packaging/arduino/graphics_options.h "$(ARDUINO_DIR)/src/lovyangfx/boxrig_options.h"
	cp $(filter-out deps/libpng/pngtest.c,$(wildcard deps/libpng/png*.c)) "$(ARDUINO_DIR)/src/libpng/"
	cp $(filter-out deps/zlib/gz%.c,$(wildcard deps/zlib/*.c)) "$(ARDUINO_DIR)/src/zlib/"
	cp deps/libpng/png*.h deps/zlib/*.h packaging/embedded/pnglibconf.h "$(ARDUINO_DIR)/src/"
	cp deps/libpng/scripts/pnglibconf.h.prebuilt "$(ARDUINO_DIR)/src/scripts/"
	cp deps/libpng/LICENSE "$(ARDUINO_DIR)/src/libpng/"
	cp deps/zlib/LICENSE "$(ARDUINO_DIR)/src/zlib/"
	cp -R examples/BoxrigGraphics "$(ARDUINO_DIR)/examples/"
	cp examples/BoxrigWrover/WroverKit.h "$(ARDUINO_DIR)/examples/BoxrigGraphics/"
else
	cp src/lovyangfx/boxrig_options.h "$(ARDUINO_DIR)/src/lovyangfx/"
	cp -R examples/BoxrigVT examples/BoxrigScroll "$(ARDUINO_DIR)/examples/"
	cp examples/BoxrigWrover/WroverKit.h "$(ARDUINO_DIR)/examples/BoxrigScroll/"
	cp examples/BoxrigWrover/WroverKit.h "$(ARDUINO_DIR)/examples/BoxrigVT/"
endif
else
	cp src/core/compact_vector.h "$(ARDUINO_DIR)/src/core/"
	cp src/lovyangfx/boxrig.h src/lovyangfx/boxrig.cpp src/lovyangfx/font8x13.h "$(ARDUINO_DIR)/src/"
	cp -R examples/BoxrigWrover "$(ARDUINO_DIR)/examples/"
endif
