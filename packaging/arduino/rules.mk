# Keep the compact configuration isolated from the desktop SDK's generated headers.
BUILD_DIR := build/arduino-sdk
CODEGEN_DIR := build/tools/codegen
CPPFLAGS := -DBOXRIG_FEATURE_COMPACT_CELLS=1 -DBOXRIG_FEATURE_LOG_CURSOR=1 -DBOXRIG_FEATURE_ENCODING_HOOKS=0
include tools/codegen/rules.mk
include src/core/compact.mk

.PHONY: arduino-library
arduino-library: $(SDK_CONFIG) $(CODEGEN_DIR)/generate-arduino-metadata.mjs
	test -n "$(ARDUINO_DIR)"
	mkdir -p "$(ARDUINO_DIR)/src/boxrig" "$(ARDUINO_DIR)/src/core" "$(ARDUINO_DIR)/examples"
	node $(CODEGEN_DIR)/generate-arduino-metadata.mjs "$(ARDUINO_DIR)" "$(BOXRIG_VERSION)"
	cp LICENSE "$(ARDUINO_DIR)/"
	cp docs/ja/platforms/lovyangfx.md "$(ARDUINO_DIR)/README_ja.md"
	cp docs/en/platforms/lovyangfx.md "$(ARDUINO_DIR)/README.md"
	cp $(SDK_CONFIG) include/boxrig/terminal.h include/boxrig/regex.h include/boxrig/status.h "$(ARDUINO_DIR)/src/boxrig/"
	cp $(COMPACT_CORE_SOURCES) src/core/codec.h src/core/compact_vector.h src/core/dcs.h src/core/graphics.h \
		src/core/log_controls.h src/core/parser.h src/core/terminal_internal.h src/core/unicode.h "$(ARDUINO_DIR)/src/core/"
	cp src/simd.h src/lovyangfx/boxrig.h src/lovyangfx/boxrig.cpp src/lovyangfx/font8x13.h "$(ARDUINO_DIR)/src/"
	cp -R examples/BoxrigWrover "$(ARDUINO_DIR)/examples/"
