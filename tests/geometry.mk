.PHONY: test-grid-resize test-grid-resize-win32

test: test-grid-resize test-grid-resize-win32
test-grid-resize: $(BUILD_DIR)/tests/test_grid_resize
	$(BUILD_DIR)/tests/test_grid_resize

$(BUILD_DIR)/tests/test_grid_resize: tests/test_grid_resize.c $(UI_LIBRARY) $(LIBRARY) tests/geometry.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(UI_LIBRARY) $(LIBRARY) -o $@

test-grid-resize-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_grid_resize.exe $(MINGW_I686_BUILD_DIR)/tests/test_grid_resize.exe
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_grid_resize.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_grid_resize.exe)

$(MINGW_AMD64_BUILD_DIR)/tests/test_grid_resize.exe: tests/test_grid_resize.c $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/geometry.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_grid_resize.exe: tests/test_grid_resize.c $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/geometry.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -o $@

.PHONY: test-sample-grid-alignment

$(BUILD_DIR)/tests/allocate_window: tests/x11/allocate_window.c tests/x11/fake_window_manager.h tests/geometry.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< -lX11 -o $@

.PHONY: test-gtk3-grid-resize-video test-gtk4-grid-resize-video
test: test-gtk3-grid-resize-video test-gtk4-grid-resize-video
test-gtk3-grid-resize-video: $(GTK3_EXAMPLE_BINARY) $(BUILD_DIR)/tests/allocate_window
	$(XVFB_RUN) -a node tests/gtk/run_grid_resize_video.mjs $< cairo $(BUILD_DIR)/grid-resize-video/gtk3 $(BUILD_DIR)/tests/allocate_window
	$(XVFB_RUN) -a node tests/gtk/run_grid_resize_video.mjs $< opengl $(BUILD_DIR)/grid-resize-video/gtk3 $(BUILD_DIR)/tests/allocate_window
test-gtk4-grid-resize-video: $(GTK4_EXAMPLE_BINARY) $(BUILD_DIR)/tests/allocate_window
	$(XVFB_RUN) -a node tests/gtk/run_grid_resize_video.mjs $< cairo $(BUILD_DIR)/grid-resize-video/gtk4 $(BUILD_DIR)/tests/allocate_window
	$(XVFB_RUN) -a node tests/gtk/run_grid_resize_video.mjs $< opengl $(BUILD_DIR)/grid-resize-video/gtk4 $(BUILD_DIR)/tests/allocate_window

.PHONY: test-gtk3-wayland-grid-drag test-gtk4-wayland-grid-drag test-wayland-grid-drag
test: test-gtk4-wayland-grid-drag test-wayland-grid-drag
# To include the GTK3 release check in the full suite, supply a sample
# launcher using GDK with the Wayland floating-window restore fix.
ifdef GTK3_WAYLAND_GRID_SAMPLE
test: test-gtk3-wayland-grid-drag
endif
GTK3_WAYLAND_GRID_SAMPLE ?= $(GTK3_EXAMPLE_BINARY)
test-gtk3-wayland-grid-drag: $(GTK3_EXAMPLE_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1440x960x24' node tests/run_wayland_grid_drag.mjs gtk3 $(GTK3_WAYLAND_GRID_SAMPLE) $(BUILD_DIR)/test-results/wayland-grid-drag
test-gtk4-wayland-grid-drag: $(GTK4_EXAMPLE_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1440x960x24' node tests/run_wayland_grid_drag.mjs gtk4 $< $(BUILD_DIR)/test-results/wayland-grid-drag
test-wayland-grid-drag: $(WAYLAND_EXAMPLE_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1440x960x24' node tests/run_wayland_grid_drag.mjs wayland $< $(BUILD_DIR)/test-results/wayland-grid-drag

test: test-sample-grid-alignment
test-sample-grid-alignment: $(BUILD_DIR)/tests/allocate_window $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY)
	$(XVFB_RUN) -a node tests/run_sample_grid_alignment.mjs x11 $(EXAMPLE_BINARY) x11 $(BUILD_DIR)/tests/allocate_window
	$(XVFB_RUN) -a node tests/run_sample_grid_alignment.mjs x11 $(EXAMPLE_BINARY) opengl $(BUILD_DIR)/tests/allocate_window
	$(XVFB_RUN) -a node tests/run_sample_grid_alignment.mjs gtk3 $(GTK3_EXAMPLE_BINARY) cairo
	$(XVFB_RUN) -a node tests/run_sample_grid_alignment.mjs gtk3 $(GTK3_EXAMPLE_BINARY) opengl
	$(XVFB_RUN) -a node tests/run_sample_grid_alignment.mjs gtk4 $(GTK4_EXAMPLE_BINARY) cairo
	$(XVFB_RUN) -a node tests/run_sample_grid_alignment.mjs gtk4 $(GTK4_EXAMPLE_BINARY) opengl
	$(XVFB_RUN) -a node tests/run_sample_grid_alignment.mjs wayland $(WAYLAND_EXAMPLE_BINARY) wayland
	$(XVFB_RUN) -a node tests/run_sample_grid_alignment.mjs wayland $(WAYLAND_EXAMPLE_BINARY) opengl

$(BUILD_DIR)/tests/gtk3_gl_surface $(PANGO_CAIRO_FIXTURE_TEST_BINARY): src/ui/grid_preview.h
