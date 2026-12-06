SELECTION_TEST_BINARY := $(BUILD_DIR)/tests/test_selection

$(SELECTION_TEST_BINARY): tests/test_selection.c src/ui/word_break.h \
		$(UI_LIBRARY) $(LIBRARY) tests/selection.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc/ui $(CFLAGS) \
		$(PROJECT_CFLAGS) $(SANITIZERS) tests/test_selection.c \
		$(UI_LIBRARY) $(LIBRARY) $(SANITIZERS) -o $@

.PHONY: test-selection-history test-rectangular-copy
test: test-selection-history test-selection-layout-provider test-rectangular-copy test-selection-mode
.PHONY: test-selection-mode
test-selection-mode: $(BUILD_DIR)/tests/test_selection_mode
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_selection_mode: tests/test_selection_mode.c \
		$(UI_LIBRARY) $(LIBRARY) tests/selection.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) $(SANITIZERS) \
		-Wl,--wrap=malloc -Wl,--wrap=realloc -o $@

test-rectangular-copy: $(BUILD_DIR)/tests/test_rectangular_copy
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_rectangular_copy: tests/test_rectangular_copy.c \
		$(UI_LIBRARY) $(LIBRARY) tests/selection.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) $(SANITIZERS) \
		-Wl,--wrap=malloc -Wl,--wrap=realloc -o $@

test-selection-history: $(BUILD_DIR)/tests/test_selection_history
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_selection_history: tests/test_selection_history.c \
		$(UI_LIBRARY) $(LIBRARY) tests/selection.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		-DBOXRIG_TEST_SELECTION_ALLOCATIONS $(SANITIZERS) $< $(UI_LIBRARY) \
		$(LIBRARY) $(SANITIZERS) -Wl,--wrap=malloc -Wl,--wrap=realloc -o $@

.PHONY: test-selection-layout-provider
test-selection-layout-provider: $(BUILD_DIR)/tests/test_selection_layout_provider
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_selection_layout_provider: tests/test_selection_layout_provider.c \
		$(UI_LIBRARY) $(LIBRARY) tests/selection.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) $(SANITIZERS) -o $@

.PHONY: test-selection-style
test-selection-style: $(BUILD_DIR)/tests/test_selection_style $(BUILD_DIR)/tests/test_selection_colors $(BUILD_DIR)/tests/test_decoration_demo
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_selection_style
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_selection_colors
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_decoration_demo

$(BUILD_DIR)/tests/test_selection_style: tests/test_selection_style.c $(UI_LIBRARY) $(LIBRARY) tests/selection.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) -lm -o $@

$(BUILD_DIR)/tests/test_selection_colors: tests/test_selection_colors.c src/ui/view_private.h src/ui/color_private.h $(UI_LIBRARY) $(LIBRARY) tests/selection.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) -Isrc/ui $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) -lm -o $@

.PHONY: test-native-selection-style-videos
test-native-selection-style-videos: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' node tests/run_native_selection_style_video.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-selection-style/x11-software x11
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_selection_style_video.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-selection-style/x11-opengl opengl
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env GDK_BACKEND=x11 node tests/run_native_selection_style_video.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-selection-style/gtk3-x11
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GSK_RENDERER=cairo node tests/run_native_selection_style_video.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-selection-style/gtk4-x11
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_BLINK_WAYLAND=1 GDK_BACKEND=wayland node tests/run_native_selection_style_video.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-selection-style/gtk3-wayland
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env $(GTK4_TEST_IM_ENV) BOXRIG_TEST_BLINK_WAYLAND=1 GDK_BACKEND=wayland GSK_RENDERER=cairo node tests/run_native_selection_style_video.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-selection-style/gtk4-wayland
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_BLINK_WAYLAND=1 node tests/run_native_selection_style_video.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-selection-style/native-wayland-software wayland
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_BLINK_WAYLAND=1 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_selection_style_video.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-selection-style/native-wayland-opengl opengl

test: test-native-selection-style-videos
