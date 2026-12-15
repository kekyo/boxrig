.PHONY: test-default-goal

.PHONY: test-wayland-protocol-build
test: test-wayland-protocol-build
test-wayland-protocol-build:
	sh tests/wayland/test_protocol_build.sh "$(MAKE)" "$(CC)" Makefile \
		$(filter src/%.mk examples/%.mk tests/%.mk tools/%.mk packaging/%.mk,$(MAKEFILE_LIST))

.PHONY: test-build-rule-dependencies
test: test-build-rule-dependencies
test-build-rule-dependencies:
	sh tests/check_rule_dependencies.sh "$(MAKE)"

test-default-goal:
	@test "$(.DEFAULT_GOAL)" = all || { \
		printf 'default goal: expected all, got %s\n' "$(.DEFAULT_GOAL)" >&2; \
		exit 1; \
	}

.PHONY: test-opengl-build-dependencies
test-opengl-build-dependencies: $(BUILD_DIR)/tests/decoration_opengl.o
	@$(MAKE) --no-print-directory --question $<
	@for header in tests/opengl_host.h $(OPENGL_RENDERER_HEADERS); do \
		status=0; $(MAKE) --no-print-directory --question --assume-new=$$header $< || status=$$?; \
		if [ $$status -ne 1 ]; then echo "FAIL changed $$header must rebuild $<" >&2; exit 1; fi; \
	done

test: test-opengl-build-dependencies

.PHONY: test-codegen
test: test-codegen
test-codegen: codegen-tools
	npm --prefix tools/codegen test

.PHONY: test-png-build
test: test-png-build
test-png-build:
	sh tests/check_png_build.sh "$(MAKE)"

.PHONY: test-png-isolation
test-png-isolation: $(BUILD_DIR)/tests/test_png_isolation
	$<

test: test-png-isolation

$(BUILD_DIR)/tests/test_png_isolation: tests/gtk/test_png_isolation.c $(LIBRARY) tests/build.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(shell pkg-config --cflags gdk-pixbuf-2.0 gio-2.0) $(CFLAGS) $(PROJECT_CFLAGS) $< $(LIBRARY) $(shell pkg-config --libs gdk-pixbuf-2.0 gio-2.0) -o $@

.PHONY: test-simd-build
test-simd-build:
	+sh tests/check_simd_build.sh "$(MAKE)" "$(BUILD_DIR)/simd-build"
test: test-simd-build

.PHONY: test-core-features
test-core-features:
	+sh tests/check_core_features.sh "$(MAKE)" "$(BUILD_DIR)/core-features" KITTY_GRAPHICS TEXT_MONITOR TEXT_RECOGNIZER HISTORY_DEFLATE CHECKPOINT ALT_SCREEN
test: test-core-features

.PHONY: test-embedded-log
test-embedded-log: $(LIBRARY)
	+sh tests/check_embedded_log.sh "$(MAKE)" "$(BUILD_DIR)/embedded-log" "$(LIBRARY)"
test: test-embedded-log

.PHONY: test-wrover-lcd
test-wrover-lcd:
	+sh tests/check_wrover_lcd.sh "$(MAKE)" "$(BUILD_DIR)/wrover-lcd"

test: test-wrover-lcd

.PHONY: test-encoding-sdk
test-encoding-sdk: $(CODEGEN_DIR)/generate-config.mjs
	+sh tests/check_encoding_sdk.sh "$(MAKE)" "$(BUILD_DIR)/encoding-sdk" "$(abspath $(CODEGEN_DIR))"
test: test-encoding-sdk

.PHONY: test-lovyangfx
test: test-lovyangfx
test-lovyangfx:
	+$(MAKE) BUILD_DIR="$(BUILD_DIR)/lovyangfx" CPPFLAGS="-DBOXRIG_FEATURE_COMPACT_CELLS=1 -DBOXRIG_FEATURE_LOG_CURSOR=1 -DBOXRIG_FEATURE_ENCODING_HOOKS=0" core
	$(CXX) -std=c++20 -Wall -Wextra -Werror $(SANITIZERS) -DARDUINO -Iinclude -Itests/lovyangfx -Isrc/lovyangfx \
		-DBOXRIG_FEATURE_COMPACT_CELLS=1 -DBOXRIG_FEATURE_LOG_CURSOR=1 -DBOXRIG_FEATURE_ENCODING_HOOKS=0 \
		tests/lovyangfx/test_display.cpp src/lovyangfx/boxrig.cpp $(BUILD_DIR)/lovyangfx/libboxrig.a \
		-o $(BUILD_DIR)/lovyangfx/display
	$(BUILD_DIR)/lovyangfx/display

.PHONY: test-lovyangfx-vt
test: test-lovyangfx-vt
test-lovyangfx-vt: wrover-reference $(UI_LIBRARY) $(LIBRARY) | $(BUILD_DIR)/tests
	$(CXX) -std=c++20 -Wall -Wextra -Werror $(SANITIZERS) -Iinclude -Itests/lovyangfx -Isrc/lovyangfx -Ideps/utf8proc \
		-DARDUINO -DESP32 tests/lovyangfx/test_vt.cpp src/lovyangfx/boxrig.cpp $(UI_LIBRARY) $(LIBRARY) -lm -o $(BUILD_DIR)/tests/lovyangfx-vt
	$(BUILD_DIR)/tests/lovyangfx-vt
	$(CXX) -std=c++20 -Wall -Wextra -Werror $(SANITIZERS) -Iinclude -Itests/lovyangfx -Isrc/lovyangfx -Ideps/utf8proc \
		tests/lovyangfx/test_link.cpp src/lovyangfx/boxrig.cpp $(UI_LIBRARY) $(LIBRARY) -lm -o $(BUILD_DIR)/tests/lovyangfx-link
	$(BUILD_DIR)/tests/lovyangfx-link
	$(CXX) -std=c++20 -Wall -Wextra -Werror $(SANITIZERS) -Iinclude -Itests/lovyangfx -Isrc/lovyangfx -Ideps/utf8proc \
		tests/lovyangfx/test_tcp.cpp src/lovyangfx/boxrig.cpp $(UI_LIBRARY) $(LIBRARY) -lm -o $(BUILD_DIR)/tests/lovyangfx-tcp
	$(BUILD_DIR)/tests/lovyangfx-tcp
	printf '\033c\033[7;14HABCDE\033[6n\033[16t\033[14t' > $(BUILD_DIR)/tests/wrover-input
	printf '\033[7;19R\033[6;8;4t\033[4;240;320t' > $(BUILD_DIR)/tests/wrover-replies
	$(BUILD_DIR)/tests/wrover-reference $(BUILD_DIR)/tests/wrover-input $(BUILD_DIR)/tests/wrover-replies
	printf '!' >> $(BUILD_DIR)/tests/wrover-replies
	! $(BUILD_DIR)/tests/wrover-reference $(BUILD_DIR)/tests/wrover-input $(BUILD_DIR)/tests/wrover-replies 2>/dev/null

.PHONY: test-lovyangfx-scrollback
test: test-lovyangfx-scrollback
test-lovyangfx-scrollback: $(LIBRARY) | $(BUILD_DIR)/tests
	$(CXX) -std=c++20 -Wall -Wextra -Werror $(SANITIZERS) -Iinclude -Itests/lovyangfx -Isrc/lovyangfx \
		-DARDUINO -DBOXRIG_LGFX_SCROLLBACK=1 tests/lovyangfx/test_scrollback.cpp src/lovyangfx/boxrig.cpp \
		$(LIBRARY) -lm -o $(BUILD_DIR)/tests/lovyangfx-scrollback
	$(BUILD_DIR)/tests/lovyangfx-scrollback

.PHONY: test-lovyangfx-selection
test: test-lovyangfx-selection
test-lovyangfx-selection: $(LIBRARY) | $(BUILD_DIR)/tests
	for history in 0 1; do \
		$(CXX) -std=c++20 -Wall -Wextra -Werror $(SANITIZERS) -Iinclude -Itests/lovyangfx -Isrc/lovyangfx \
			-DBOXRIG_LGFX_SCROLLBACK=$$history -DBOXRIG_LGFX_SELECTION=1 tests/lovyangfx/test_selection.cpp \
			src/lovyangfx/boxrig.cpp $(LIBRARY) -lm -o $(BUILD_DIR)/tests/lovyangfx-selection || exit $$?; \
		$(BUILD_DIR)/tests/lovyangfx-selection || exit $$?; \
	done

.PHONY: test-wrover-relay
test: test-wrover-relay
test-wrover-relay: example-wrover-relay | $(BUILD_DIR)/tests
	$(CC) -std=c99 -Wall -Wextra -Werror $(SANITIZERS) tests/lovyangfx/test_relay.c -lutil -o $(BUILD_DIR)/tests/wrover-relay
	$(BUILD_DIR)/tests/wrover-relay $(BUILD_DIR)/examples/wrover-relay

.PHONY: wrover-reference wrover-graphics-reference
wrover-graphics-reference: WROVER_REFERENCE_FLAGS = -DBOXRIG_LGFX_KITTY_GRAPHICS=1
wrover-reference wrover-graphics-reference: $(UI_LIBRARY) $(LIBRARY) | $(BUILD_DIR)/tests
	$(CXX) -std=c++20 -O2 -Wall -Wextra -Werror -Iinclude -Itests/lovyangfx -Isrc/lovyangfx -Ideps/utf8proc \
		$(WROVER_REFERENCE_FLAGS) tests/lovyangfx/compare_vt.cpp src/lovyangfx/boxrig.cpp $(UI_LIBRARY) $(LIBRARY) -lm -o $(BUILD_DIR)/tests/$@

# Optional board check. Pass PORT=/dev/ttyUSB1 for the board's UART.
.PHONY: check-wrover-uart check-wrover-uart-rtscts
check-wrover-uart: example-wrover-relay
	sh tests/lovyangfx/check_uart.sh $(BUILD_DIR)/examples/wrover-relay "$(PORT)"
check-wrover-uart-rtscts: example-wrover-relay
	sh tests/lovyangfx/check_uart.sh $(BUILD_DIR)/examples/wrover-relay "$(PORT)" --rtscts
.PHONY: check-wrover-tcp
check-wrover-tcp: example-wrover-relay
	bash tests/lovyangfx/check_uart.sh $(BUILD_DIR)/examples/wrover-relay --tcp "$(HOST)" 8023

.PHONY: test-wrover-sd wrover-sd-sample
test: test-wrover-sd
test-wrover-sd: | $(BUILD_DIR)/tests
	$(CXX) -std=c++20 -O2 -Wall -Wextra -Werror $(SANITIZERS) tests/lovyangfx/test_sd.cpp -o $(BUILD_DIR)/tests/wrover-sd
	$(BUILD_DIR)/tests/wrover-sd
wrover-sd-sample: test-wrover-sd
	$(BUILD_DIR)/tests/wrover-sd --sample > $(BUILD_DIR)/tests/BOXRIG.BIN

# Optional camera check. Supply 320x240 RGB24 frames cropped to the LCD.
.PHONY: check-wrover-dragon-video
check-wrover-dragon-video: | $(BUILD_DIR)/tests
	$(CC) -std=c99 -Wall -Wextra -Werror -O2 tests/lovyangfx/test_dragon_video.c -o $(BUILD_DIR)/tests/wrover-dragon-video
	$(BUILD_DIR)/tests/wrover-dragon-video

.PHONY: check-wrover-motion-video
check-wrover-motion-video: | $(BUILD_DIR)/tests
	$(CC) -std=c99 -Wall -Wextra -Werror -O2 tests/lovyangfx/test_motion_video.c -o $(BUILD_DIR)/tests/wrover-motion-video
	$(BUILD_DIR)/tests/wrover-motion-video

.PHONY: test-wrover-replay
test: test-wrover-replay
test-wrover-replay: $(UI_LIBRARY) $(LIBRARY) | $(BUILD_DIR)/tests
	$(CXX) -std=c++20 -O2 -Wall -Wextra -Werror -Iinclude -Itests/lovyangfx -Isrc/lovyangfx -Ideps/utf8proc \
		-DBOXRIG_WROVER_PROFILE -Itests/performance/wrover tests/performance/wrover/replay.cpp \
		src/lovyangfx/boxrig.cpp $(UI_LIBRARY) $(LIBRARY) -lm -o $(BUILD_DIR)/tests/wrover-replay
	sh tests/performance/wrover/test.sh $(BUILD_DIR)/tests/wrover-replay

.PHONY: check-wrover-scroll-video
check-wrover-scroll-video: | $(BUILD_DIR)/tests
	$(CXX) -std=c++20 -Wall -Wextra -Werror -O2 -Iinclude -Isrc/lovyangfx tests/lovyangfx/test_scroll_video.cpp -o $(BUILD_DIR)/tests/wrover-scroll-video
	$(BUILD_DIR)/tests/wrover-scroll-video

.PHONY: check-wrover-blink-video
check-wrover-blink-video: | $(BUILD_DIR)/tests
	$(CC) -std=c99 -Wall -Wextra -Werror -O2 tests/lovyangfx/test_blink_video.c -o $(BUILD_DIR)/tests/wrover-blink-video
	$(BUILD_DIR)/tests/wrover-blink-video

.PHONY: check-wrover-sync-video
check-wrover-sync-video: | $(BUILD_DIR)/tests
	$(CC) -std=c99 -Wall -Wextra -Werror -O2 tests/lovyangfx/test_sync_video.c -o $(BUILD_DIR)/tests/wrover-sync-video
	$(BUILD_DIR)/tests/wrover-sync-video

.PHONY: test-lovyangfx-graphics
test: test-lovyangfx-graphics
test-lovyangfx-graphics: wrover-graphics-reference $(LIBRARY) $(UI_LIBRARY) | $(BUILD_DIR)/tests
	printf '\033_Ga=q,i=1,f=24,s=1,v=1;AAAA\033\\\033[6n' > $(BUILD_DIR)/tests/wrover-graphics-input
	printf '\033_Gi=1;OK\033\\\033[1;1R' > $(BUILD_DIR)/tests/wrover-graphics-replies
	$(BUILD_DIR)/tests/wrover-graphics-reference $(BUILD_DIR)/tests/wrover-graphics-input $(BUILD_DIR)/tests/wrover-graphics-replies
	# A single decoder frame must leave room for the application and parser.
	$(CC) $(PROJECT_CPPFLAGS) -DBOXRIG_FEATURE_CHECKPOINT=0 -Os -std=c99 -Werror -Wframe-larger-than=2048 \
		-c src/core/graphics_protocol.c -o $(BUILD_DIR)/tests/lovyangfx-decoder.o
	@set -e; for history in 0 1; do for selection in 0 1; do \
		echo "Kitty graphics with scrollback=$$history selection=$$selection"; \
		$(CXX) -std=c++20 -Wall -Wextra -Werror $(SANITIZERS) -Iinclude -Itests/lovyangfx -Isrc/lovyangfx \
			-DARDUINO -DESP32 -DBOXRIG_LGFX_KITTY_GRAPHICS=1 -DBOXRIG_LGFX_SCROLLBACK=$$history \
			-DBOXRIG_LGFX_SELECTION=$$selection tests/lovyangfx/test_graphics.cpp \
			src/lovyangfx/boxrig.cpp $(UI_LIBRARY) $(LIBRARY) -lm -o $(BUILD_DIR)/tests/lovyangfx-graphics; \
		$(BUILD_DIR)/tests/lovyangfx-graphics; \
	done; done
	$(CXX) -std=c++20 -Wall -Wextra -Werror $(SANITIZERS) -Iinclude -Itests/lovyangfx -Isrc/lovyangfx \
		-DBOXRIG_LGFX_KITTY_GRAPHICS=1 tests/lovyangfx/test_tcp.cpp src/lovyangfx/boxrig.cpp \
		$(LIBRARY) -lm -o $(BUILD_DIR)/tests/lovyangfx-graphics-tcp
	$(BUILD_DIR)/tests/lovyangfx-graphics-tcp

# Feed at least four seconds of the aligned BoxrigGraphics LCD, RGB24 at 30 fps.
.PHONY: check-wrover-kitty-video
check-wrover-kitty-video: | $(BUILD_DIR)/tests
	$(CC) -std=c99 -O2 -Wall -Wextra -Werror tests/lovyangfx/test_kitty_video.c -o $(BUILD_DIR)/tests/wrover-kitty-video
	$(BUILD_DIR)/tests/wrover-kitty-video
