# Stage a source library whose consumers choose the core at compile time.
include src/core/compact.mk
include tools/codegen/rules.mk
common := codec.c encoding.c io.c parser.c printable_vector.c utf8.c
compact := $(filter-out $(common),$(notdir $(COMPACT_CORE_SOURCES)))
vt := clock.c dcs.c disabled.c history.c input.c interpreter.c notification.c \
    regex.c screen.c terminal.c text.c unicode.c
core := $(addprefix src/core/,$(common) $(compact) $(vt))

.PHONY: arduino-library
arduino-library: $(CODEGEN_DIR)/generate-arduino-metadata.mjs
	test -n "$(ARDUINO_DIR)"
	mkdir -p "$(ARDUINO_DIR)/src/boxrig" "$(ARDUINO_DIR)/src/lovyangfx" \
		"$(ARDUINO_DIR)/extras/core" "$(ARDUINO_DIR)/extras/utf8proc"
	cp LICENSE "$(ARDUINO_DIR)/"
	cp docs/ja/platforms/lovyangfx.md "$(ARDUINO_DIR)/README_ja.md"
	cp docs/en/platforms/lovyangfx.md "$(ARDUINO_DIR)/README.md"
	cp packaging/arduino/boxrig.h packaging/arduino/utf8proc.h "$(ARDUINO_DIR)/src/"
	cp packaging/arduino/config.h include/boxrig/terminal.h include/boxrig/regex.h include/boxrig/status.h "$(ARDUINO_DIR)/src/boxrig/"
	cp include/boxrig/config.h "$(ARDUINO_DIR)/src/boxrig/features.h"
	cp src/lovyangfx/boxrig.h src/lovyangfx/boxrig.cpp src/lovyangfx/boxrig_options.h \
		src/lovyangfx/font4x8.h src/lovyangfx/font8x13.h "$(ARDUINO_DIR)/src/lovyangfx/"
	cp $(core) src/core/*.h "$(ARDUINO_DIR)/extras/core/"
	cp src/simd.h "$(ARDUINO_DIR)/extras/"
	cp deps/utf8proc/utf8proc.c deps/utf8proc/utf8proc.h deps/utf8proc/utf8proc_data.c deps/utf8proc/LICENSE.md "$(ARDUINO_DIR)/extras/utf8proc/"
	node $(CODEGEN_DIR)/generate-arduino-metadata.mjs "$(ARDUINO_DIR)" "$(BOXRIG_VERSION)" unified \
		"$(addprefix core/,$(common))" "$(addprefix core/,$(compact))" "$(addprefix core/,$(vt)) utf8proc/utf8proc.c"
