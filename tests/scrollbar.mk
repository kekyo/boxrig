SCROLLBAR_TEST_BINARY := $(BUILD_DIR)/tests/test_scrollbar

$(SCROLLBAR_TEST_BINARY): tests/test_scrollbar.c $(UI_LIBRARY) $(LIBRARY) tests/scrollbar.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_scrollbar.c $(UI_LIBRARY) $(LIBRARY) $(SANITIZERS) -o $@

.PHONY: test-native-scrollbar
test: test-native-scrollbar
$(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY): examples/boxrig_term/common/scrollbar_demo.h
test-native-scrollbar: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' node tests/run_native_scrollbar.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) x11
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_scrollbar.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) opengl
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env GDK_BACKEND=x11 node tests/run_native_scrollbar.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GSK_RENDERER=cairo node tests/run_native_scrollbar.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_SCROLLBAR_WAYLAND=1 GDK_BACKEND=wayland node tests/run_native_scrollbar.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env $(GTK4_TEST_IM_ENV) BOXRIG_TEST_SCROLLBAR_WAYLAND=1 GDK_BACKEND=wayland GSK_RENDERER=cairo node tests/run_native_scrollbar.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_SCROLLBAR_WAYLAND=1 node tests/run_native_scrollbar.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) wayland
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_SCROLLBAR_WAYLAND=1 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_scrollbar.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) opengl
	$(XVFB_RUN) -a -s '-screen 0 2400x1800x24' env BOXRIG_TEST_SCROLLBAR_WAYLAND=1 BOXRIG_TEST_SCROLLBAR_SCALE=2 node tests/run_native_scrollbar.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) wayland
	$(XVFB_RUN) -a -s '-screen 0 2400x1800x24' env BOXRIG_TEST_SCROLLBAR_WAYLAND=1 BOXRIG_TEST_SCROLLBAR_SCALE=2 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_scrollbar.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) opengl

.PHONY: test-native-gtk4-zoom-video
test: test-native-gtk4-zoom-video
test-native-gtk4-zoom-video: $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GSK_RENDERER=cairo node tests/run_native_gtk4_zoom_video.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/plan13/gtk4-cairo cairo
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GDK_DEBUG=gl-prefer-gl GSK_RENDERER=gl LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_gtk4_zoom_video.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/plan13/gtk4-opengl opengl

.PHONY: test-scrollbar-demo
test: test-scrollbar-demo
test-scrollbar-demo: $(BUILD_DIR)/tests/test_scrollbar_demo
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_scrollbar_demo: tests/test_scrollbar_demo.c examples/boxrig_term/common/scrollbar_demo.c examples/boxrig_term/common/scrollbar_demo.h $(UI_LIBRARY) $(LIBRARY) tests/scrollbar.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< examples/boxrig_term/common/scrollbar_demo.c $(UI_LIBRARY) $(LIBRARY) -o $@

.PHONY: test-scrollbar-sdk
test-scrollbar-sdk:
	sh tests/check_scrollbar_sdk.sh "$(CC)" "$(MINGW_AMD64_CC)" "$(MINGW_I686_CC)"
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/scrollbar-sdk/win32-amd64/consumer.exe)
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/scrollbar-sdk/win32-i686/consumer.exe)
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/scrollbar-sdk/win32-amd64/selection_history.exe)
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/scrollbar-sdk/win32-amd64/selection_layout_provider.exe)
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/scrollbar-sdk/win32-i686/selection_history.exe)
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/scrollbar-sdk/win32-i686/selection_layout_provider.exe)

test: test-scrollbar-sdk

.PHONY: test-scrollbar-gtk-scale
test: test-scrollbar-gtk-scale
test-scrollbar-gtk-scale: $(GTK3_WIDGET_TEST_BINARY) $(GTK4_WIDGET_TEST_BINARY)
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_SCALE=2 NO_AT_BRIDGE=1 BOXRIG_TEST_SCROLLBAR_ONLY=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(GTK3_WIDGET_TEST_BINARY) "$(TEST_FONT_FILE)"
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GDK_SCALE=2 GSK_RENDERER=cairo NO_AT_BRIDGE=1 BOXRIG_TEST_SCROLLBAR_ONLY=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(GTK4_WIDGET_TEST_BINARY) "$(TEST_FONT_FILE)"
