$(BUILD_DIR)/tests/graphics_child: tests/graphics_child.c tests/graphics.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< -o $@

$(BUILD_DIR)/tests/test_posix_graphics_transport: tests/test_posix_graphics_transport.c $(POSIX_LIBRARY) tests/graphics.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(POSIX_LIBRARY) -o $@

.PHONY: test-graphics-transport test-native-graphics-transport test-native-frame-deletion
test: test-graphics-transport test-native-graphics-transport test-native-frame-deletion
test-native-frame-deletion:
	BOXRIG_TEST_FRAME_DELETE=1 $(MAKE) test-native-graphics-transport

test-graphics-transport: $(BUILD_DIR)/tests/test_posix_graphics_transport $(X11_HOST_TEST_BINARY) $(GRAPHICS_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_posix_graphics_transport
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_HOST_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(GRAPHICS_TEST_BINARY)

test-native-graphics-transport: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(BUILD_DIR)/tests/graphics_child
	$(XVFB_RUN) -a node tests/run_native_graphics.mjs $(EXAMPLE_BINARY) $(BUILD_DIR)/tests/graphics_child $(BUILD_DIR)/test-results/step26-graphics/x11 x11 x11
	$(XVFB_RUN) -a node tests/run_native_graphics.mjs $(EXAMPLE_BINARY) $(BUILD_DIR)/tests/graphics_child $(BUILD_DIR)/test-results/step26-graphics/x11-opengl opengl x11
	$(XVFB_RUN) -a node tests/run_native_graphics.mjs $(WAYLAND_EXAMPLE_BINARY) $(BUILD_DIR)/tests/graphics_child $(BUILD_DIR)/test-results/step26-graphics/wayland wayland wayland
	$(XVFB_RUN) -a node tests/run_native_graphics.mjs $(WAYLAND_EXAMPLE_BINARY) $(BUILD_DIR)/tests/graphics_child $(BUILD_DIR)/test-results/step26-graphics/wayland-opengl opengl wayland
	$(XVFB_RUN) -a node tests/run_native_graphics.mjs $(GTK3_EXAMPLE_BINARY) $(BUILD_DIR)/tests/graphics_child $(BUILD_DIR)/test-results/step26-graphics/gtk3-x11 cairo x11
	$(XVFB_RUN) -a node tests/run_native_graphics.mjs $(GTK3_EXAMPLE_BINARY) $(BUILD_DIR)/tests/graphics_child $(BUILD_DIR)/test-results/step26-graphics/gtk3-x11-opengl opengl x11
	$(XVFB_RUN) -a node tests/run_native_graphics.mjs $(GTK3_EXAMPLE_BINARY) $(BUILD_DIR)/tests/graphics_child $(BUILD_DIR)/test-results/step26-graphics/gtk3-wayland cairo wayland
	$(XVFB_RUN) -a node tests/run_native_graphics.mjs $(GTK3_EXAMPLE_BINARY) $(BUILD_DIR)/tests/graphics_child $(BUILD_DIR)/test-results/step26-graphics/gtk3-wayland-opengl opengl wayland
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) GSK_RENDERER=cairo node tests/run_native_graphics.mjs $(GTK4_EXAMPLE_BINARY) $(BUILD_DIR)/tests/graphics_child $(BUILD_DIR)/test-results/step26-graphics/gtk4-x11 cairo x11
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) GSK_RENDERER=cairo node tests/run_native_graphics.mjs $(GTK4_EXAMPLE_BINARY) $(BUILD_DIR)/tests/graphics_child $(BUILD_DIR)/test-results/step26-graphics/gtk4-x11-opengl opengl x11
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) GSK_RENDERER=cairo node tests/run_native_graphics.mjs $(GTK4_EXAMPLE_BINARY) $(BUILD_DIR)/tests/graphics_child $(BUILD_DIR)/test-results/step26-graphics/gtk4-wayland cairo wayland
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) GSK_RENDERER=cairo node tests/run_native_graphics.mjs $(GTK4_EXAMPLE_BINARY) $(BUILD_DIR)/tests/graphics_child $(BUILD_DIR)/test-results/step26-graphics/gtk4-wayland-opengl opengl wayland
ifneq ($(BOXRIG_TEST_FRAME_DELETE),1)
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) GSK_RENDERER=cairo node tests/run_native_graphics.mjs $(GTK4_EXAMPLE_BINARY) $(BUILD_DIR)/tests/graphics_child $(BUILD_DIR)/test-results/step26-graphics/gtk4-denied cairo wayland deny
endif

.PHONY: test-graphics-work
test: test-graphics-work
test-graphics-work: $(BUILD_DIR)/tests/test_graphics_work
	$(BUILD_DIR)/tests/test_graphics_work

$(BUILD_DIR)/tests/test_graphics_work: tests/test_graphics_work.c $(LIBRARY) tests/graphics.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(LIBRARY) -Wl,--wrap=boxrig_kitty_graphics_put -o $@
