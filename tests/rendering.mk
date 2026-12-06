COMPOSITION_TEST_BINARY := $(BUILD_DIR)/tests/test_composition

IMAGE_COMPOSITOR_TEST_BINARY := $(BUILD_DIR)/tests/test_image_compositor
UI_LIFECYCLE_TEST_BINARY := $(BUILD_DIR)/tests/test_ui_lifecycle
RENDERER_LIFECYCLE_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_renderer_lifecycle
OPENGL_RUNTIME_TEST_BINARY := $(BUILD_DIR)/tests/test_opengl_runtime
OPENGL_RENDERER_FIXTURE_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_opengl_renderer_fixture
UI_TEST_BINARY := $(BUILD_DIR)/tests/test_ui

.PHONY: test-colors
test-colors: $(BUILD_DIR)/tests/test_color $(BUILD_DIR)/tests/color-filter-example $(BUILD_DIR)/tests/test_x11_colors \
	$(BUILD_DIR)/tests/test_pangocairo_colors $(BUILD_DIR)/tests/test_opengl_colors \
	$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_colors.exe $(MINGW_I686_BUILD_DIR)/tests/test_win32_colors.exe
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<
	$(BUILD_DIR)/tests/color-filter-example
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_x11_colors
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_pangocairo_colors
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_opengl_colors
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_colors.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_win32_colors.exe)

$(BUILD_DIR)/tests/test_color: tests/test_color.c $(UI_HEADERS) $(UI_LIBRARY) $(LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) -Wl,--wrap=calloc -o $@

$(BUILD_DIR)/tests/test_x11_colors: tests/x11/test_x11_colors.c \
		tests/color_renderer_fixture.c tests/color_renderer_fixture.h $(UI_HEADERS) $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(CORE_CPPFLAGS) $(X11_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< tests/color_renderer_fixture.c $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) -o $@

$(BUILD_DIR)/tests/test_pangocairo_colors: tests/pangocairo/test_pangocairo_colors.c \
		tests/color_renderer_fixture.c tests/color_renderer_fixture.h \
		src/pangocairo/renderer.c $(PANGO_CANDIDATE_OBJECT) src/pangocairo/renderer.h \
		src/pangocairo/renderer_private.h src/pangocairo/glyph_fit.h src/ui/glyph_fit.h src/ui/view_private.h src/ui/color_private.h \
		$(UI_HEADERS) $(UI_LIBRARY) $(LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc $(POSIX_CPPFLAGS) \
		$(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) \
		tests/pangocairo/test_pangocairo_colors.c tests/color_renderer_fixture.c \
		src/pangocairo/renderer.c $(PANGO_CANDIDATE_OBJECT) $(UI_LIBRARY) $(LIBRARY) \
		$(PANGO_CAIRO_LIBS) $(SANITIZERS) -o $@

$(BUILD_DIR)/tests/test_opengl_colors: tests/test_opengl_colors.c \
		tests/color_renderer_fixture.c tests/color_renderer_fixture.h \
		tests/opengl_host.c tests/opengl_host.h src/opengl/renderer.h \
		$(OPENGL_RENDERER_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc -Itests $(POSIX_CPPFLAGS) \
		$(OPENGL_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) \
		tests/test_opengl_colors.c tests/color_renderer_fixture.c tests/opengl_host.c \
		$(OPENGL_RENDERER_LIBRARY) $(UI_LIBRARY) $(LIBRARY) \
		$(OPENGL_RENDERER_LIBS) $(SANITIZERS) -o $@

$(COMPOSITION_TEST_BINARY): tests/test_composition.c $(UI_LIBRARY) $(LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/test_composition.c $(UI_LIBRARY) $(LIBRARY) \
		-Wl,--wrap=malloc -Wl,--wrap=calloc $(SANITIZERS) -o $@

$(IMAGE_COMPOSITOR_TEST_BINARY): tests/test_image_compositor.c $(UI_LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_image_compositor.c $(UI_LIBRARY) -Wl,--wrap=boxrig_ui_argb32_source_over,--wrap=malloc $(SANITIZERS) -o $@

.PHONY: measure-image-rows
measure-image-rows: $(BUILD_DIR)/tests/performance/image_rows
	$<

$(BUILD_DIR)/tests/performance/image_rows: tests/performance/image_rows.c $(UI_LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(UI_LIBRARY) -o $@

$(UI_LIFECYCLE_TEST_BINARY): tests/test_ui_lifecycle.c $(UI_LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_ui_lifecycle.c $(UI_LIBRARY) $(SANITIZERS) -o $@

$(RENDERER_LIFECYCLE_TEST_BINARY): tests/test_renderer_lifecycle.c \
		$(UI_LIBRARY) $(LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc $(CFLAGS) \
		$(PROJECT_CFLAGS) $(SANITIZERS) tests/test_renderer_lifecycle.c \
		$(UI_LIBRARY) $(LIBRARY) $(SANITIZERS) -o $@

$(OPENGL_RUNTIME_TEST_BINARY): tests/test_opengl_runtime.c \
		tests/opengl_host.c tests/opengl_host.h src/opengl/runtime.c \
		src/opengl/runtime.h tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) -Isrc -Itests $(POSIX_CPPFLAGS) $(OPENGL_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_opengl_runtime.c \
		tests/opengl_host.c src/opengl/runtime.c $(OPENGL_LIBS) \
		$(SANITIZERS) -o $@

$(OPENGL_RENDERER_FIXTURE_TEST_BINARY): tests/test_ui_platform_fixture.c \
		tests/opengl_host.c tests/opengl_host.h src/opengl/renderer.h \
		$(OPENGL_RENDERER_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) -DBOXRIG_TEST_FRONTEND_OPENGL=1 -DBOXRIG_TEST_ROW_READS -Isrc -Itests \
		$(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(OPENGL_RENDERER_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) \
		tests/test_ui_platform_fixture.c tests/opengl_host.c \
		$(OPENGL_RENDERER_LIBRARY) $(UI_LIBRARY) $(LIBRARY) \
		-Wl,--wrap=pango_shape_item -Wl,--wrap=boxrig_terminal_get_cell \
		-Wl,--wrap=boxrig_ui_color_resolve_cell $(OPENGL_RENDERER_LIBS) $(SANITIZERS) -o $@

$(UI_TEST_BINARY): tests/test_ui.c $(UI_LIBRARY) $(LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_ui.c $(UI_LIBRARY) $(LIBRARY) -Wl,--wrap=malloc $(SANITIZERS) -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_colors.exe: tests/win32/test_win32_colors.c \
		tests/color_renderer_fixture.c tests/color_renderer_fixture.h \
		$(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) \
		$(MINGW_AMD64_LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_win32_colors.c \
		tests/color_renderer_fixture.c $(MINGW_AMD64_WIN32_LIBRARY) \
		$(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_win32_colors.exe: tests/win32/test_win32_colors.c \
		tests/color_renderer_fixture.c tests/color_renderer_fixture.h \
		$(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) \
		$(MINGW_I686_LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_win32_colors.c \
		tests/color_renderer_fixture.c $(MINGW_I686_WIN32_LIBRARY) \
		$(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -o $@

$(BUILD_DIR)/tests/color-filter-example: examples/ui/color_filter.c $(UI_HEADERS) $(UI_LIBRARY) $(LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(UI_LIBRARY) $(LIBRARY) -o $@

.PHONY: test-gtk-initial-font
test: test-gtk-initial-font
test-gtk-initial-font: $(BUILD_DIR)/tests/test_gtk3_initial_font $(BUILD_DIR)/tests/test_gtk4_initial_font
	@set -e; for version in 3 4; do for scale in 1 2; do \
		$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_SCALE=$$scale NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk$${version}_initial_font; \
	done; done

$(BUILD_DIR)/tests/test_gtk3_initial_font: tests/gtk/test_widget_initial_font.c $(GTK3_HEADERS) $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(GTK3_CPPFLAGS) -DBOXRIG_TEST_GTK3 $(CFLAGS) $(GTK3_PROJECT_CFLAGS) $(SANITIZERS) $< $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) -lm -o $@

$(BUILD_DIR)/tests/test_gtk4_initial_font: tests/gtk/test_widget_initial_font.c $(GTK4_HEADERS) $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) $< $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) -lm -o $@

.PHONY: test-decoration-backends
test-decoration-backends: $(BUILD_DIR)/tests/test_decoration_backends
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/decoration_pango.o: tests/pangocairo/test_pangocairo_blink.c tests/selection_renderer_fixture.h tests/blink_renderer_fixture.h tests/color_renderer_fixture.h src/pangocairo/renderer.h $(UI_HEADERS) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc -Itests $(POSIX_CPPFLAGS) $(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) -Dmain=boxrig_test_pango_standalone -c $< -o $@

$(BUILD_DIR)/tests/decoration_opengl.o: tests/test_opengl_blink.c tests/opengl_host.h tests/selection_renderer_fixture.h tests/blink_renderer_fixture.h tests/color_renderer_fixture.h src/opengl/renderer.h src/opengl/runtime.h $(OPENGL_RENDERER_HEADERS) $(UI_HEADERS) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc -Itests $(POSIX_CPPFLAGS) $(OPENGL_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) -Dmain=boxrig_test_opengl_standalone -c $< -o $@

$(BUILD_DIR)/tests/decoration_x11.o: tests/x11/test_x11_text_blink.c tests/selection_renderer_fixture.h tests/blink_renderer_fixture.h tests/color_renderer_fixture.h $(UI_HEADERS) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc -Itests $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) -Dmain=boxrig_test_x11_standalone -c $< -o $@

$(BUILD_DIR)/tests/test_decoration_backends: tests/test_decoration_backends.c tests/decoration_integration_fixture.c tests/selection_renderer_fixture.c tests/blink_renderer_fixture.c tests/selection_renderer_fixture.h tests/opengl_host.c $(BUILD_DIR)/tests/decoration_pango.o $(BUILD_DIR)/tests/decoration_opengl.o $(BUILD_DIR)/tests/decoration_x11.o src/pangocairo/renderer.c $(PANGO_CANDIDATE_OBJECT) $(OPENGL_RENDERER_LIBRARY) $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc -Itests $(POSIX_CPPFLAGS) $(PANGO_CAIRO_CPPFLAGS) $(OPENGL_RENDERER_CPPFLAGS) $(X11_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_decoration_backends.c tests/decoration_integration_fixture.c tests/selection_renderer_fixture.c tests/blink_renderer_fixture.c tests/opengl_host.c src/pangocairo/renderer.c $(PANGO_CANDIDATE_OBJECT) $(BUILD_DIR)/tests/decoration_pango.o $(BUILD_DIR)/tests/decoration_opengl.o $(BUILD_DIR)/tests/decoration_x11.o $(OPENGL_RENDERER_LIBRARY) $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(OPENGL_RENDERER_LIBS) $(X11_LIBS) $(DBUS_LIBS) $(PANGO_CAIRO_LIBS) -lm -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/decoration_gdi.o: tests/win32/test_win32_blink.c tests/selection_renderer_fixture.h tests/blink_renderer_fixture.h tests/color_renderer_fixture.h $(UI_HEADERS) tests/rendering.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -Dmain=boxrig_test_win32_standalone -c $< -o $@

$(MINGW_I686_BUILD_DIR)/tests/decoration_gdi.o: tests/win32/test_win32_blink.c tests/selection_renderer_fixture.h tests/blink_renderer_fixture.h tests/color_renderer_fixture.h $(UI_HEADERS) tests/rendering.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -Dmain=boxrig_test_win32_standalone -c $< -o $@

.PHONY: test-color-glyphs test-color-glyph-videos
.PHONY: test-sample-font-options
test: test-sample-font-options
test-sample-font-options: $(BUILD_DIR)/tests/test_sample_font_options
	$<

$(BUILD_DIR)/tests/test_sample_font_options: tests/test_sample_font_options.c examples/boxrig_term/common/font_demo.c examples/boxrig_term/common/font_demo.h $(UI_LIBRARY) $(LIBRARY) tests/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< examples/boxrig_term/common/font_demo.c $(UI_LIBRARY) $(LIBRARY) -lm -o $@

test-color-glyphs: $(PANGO_CAIRO_FIXTURE_TEST_BINARY) $(UI_PLATFORM_FIXTURE_TEST_BINARY) $(OPENGL_RENDERER_FIXTURE_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 $(PANGO_CAIRO_FIXTURE_TEST_BINARY)
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 $(UI_PLATFORM_FIXTURE_TEST_BINARY)
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 $(OPENGL_RENDERER_FIXTURE_TEST_BINARY)

test-color-glyph-videos: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY)
	@set -e; for frontend in gtk3 gtk4; do \
		for backend in x11 wayland; do \
			for renderer in cairo opengl; do \
				$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 node tests/run_color_glyph_video.mjs \
					$(BUILD_DIR)/boxrig_term/$$frontend/boxrig_term \
					$(BUILD_DIR)/tests/color-glyphs/$$frontend-$$backend-$$renderer $$renderer $$backend; \
			done; \
		done; \
	done
	@set -e; for frontend in x11 wayland; do \
		for renderer in $$frontend opengl; do \
			$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 node tests/run_color_glyph_video.mjs \
				$(BUILD_DIR)/boxrig_term/$$frontend/boxrig_term \
				$(BUILD_DIR)/tests/color-glyphs/$$frontend-$$renderer $$renderer $$frontend; \
		done; \
	done

test: test-color-glyph-videos
