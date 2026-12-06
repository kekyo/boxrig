# GTK-only GLArea drivers share the borrowed-context adapter across GTK versions.
.PHONY: gtk3-gl-driver gtk4-gl-driver test-gtk-gl-driver
gtk3-gl-driver: $(BUILD_DIR)/tests/gtk3_gl_driver
gtk4-gl-driver: $(BUILD_DIR)/tests/gtk4_gl_driver

$(BUILD_DIR)/tests/gtk3_gl_driver: tests/gtk/test_gl_area.c src/gtk/gl_area.c \
		src/gtk/gl_area.h include/boxrig/gtk/rendering.h $(GTK3_LIBRARY) \
		$(OPENGL_RENDERER_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/gtk/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) -Iinclude -Isrc $(GTK3_CPPFLAGS) $$(pkg-config --cflags epoxy) \
		$(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< src/gtk/gl_area.c \
		$(GTK3_LIBRARY) $(OPENGL_RENDERER_LIBRARY) $(UI_LIBRARY) $(LIBRARY) \
		$(GTK3_LIBS) $$(pkg-config --libs epoxy) -Wl,--wrap=gtk_gl_area_new -lm -o $@

$(BUILD_DIR)/tests/gtk4_gl_driver: tests/gtk/test_gl_area.c src/gtk/gl_area.c \
		src/gtk/gl_area.h include/boxrig/gtk/rendering.h $(GTK4_LIBRARY) \
		$(OPENGL_RENDERER_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/gtk/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) -Iinclude -Isrc $(GTK4_CPPFLAGS) $$(pkg-config --cflags epoxy) \
		$(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) $< src/gtk/gl_area.c \
		$(GTK4_LIBRARY) $(OPENGL_RENDERER_LIBRARY) $(UI_LIBRARY) $(LIBRARY) \
		$(GTK4_LIBS) $$(pkg-config --libs epoxy) -Wl,--wrap=gtk_gl_area_new -lm -o $@

test-gtk-gl-driver: gtk3-gl-driver gtk4-gl-driver
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GSK_RENDERER=cairo NO_AT_BRIDGE=1 \
		ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 \
		bash tests/gtk/run_gl_driver.sh $(BUILD_DIR)
	bash tests/gtk/run_gl_wayland.sh bash tests/gtk/run_gl_driver.sh $(BUILD_DIR)

test: test-gtk-gl-driver

.PHONY: test-gtk-gl-surface
$(BUILD_DIR)/tests/gtk3_gl_surface: tests/gtk/test_gl_surface.c src/gtk/gl_surface.c \
		src/gtk/gl_surface.h src/gtk/gl_area.c src/gtk/gl_area.h include/boxrig/gtk/rendering.h \
		$(OPENGL_RENDERER_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/gtk/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) -Iinclude -Isrc $(GTK3_CPPFLAGS) $$(pkg-config --cflags epoxy) \
		$(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< src/gtk/gl_area.c src/gtk/gl_surface.c \
		$(OPENGL_RENDERER_LIBRARY) $(UI_LIBRARY) $(LIBRARY) \
		$(GTK3_LIBS) $$(pkg-config --libs epoxy) -lm \
		-Wl,--wrap=boxrig_renderer_lifecycle_commit_target -o $@

test-gtk-gl-surface: $(BUILD_DIR)/tests/gtk3_gl_surface
	$(XVFB_RUN) -a env GDK_BACKEND=x11 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 \
		UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/gtk3_gl_surface

test: test-gtk-gl-surface

$(MINGW_I686_BUILD_DIR)/tests/test_terminal_io_views.exe: tests/test_terminal_io_views.c $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(CORE_HEADERS) $(UI_HEADERS) tests/gtk/rendering.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_I686_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -lm -o $@

.PHONY: test-gtk3-rendering
$(BUILD_DIR)/tests/test_gtk3_rendering: tests/gtk3/test_gtk3_rendering.c $(GTK3_HEADERS) $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/gtk/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) -Iinclude $(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) $(SANITIZERS) $< \
		-Wl,--wrap=g_get_monotonic_time,--wrap=boxrig_pango_cairo_renderer_draw_view_composition \
		-Wl,--wrap=gtk_gl_area_new -Wl,--wrap=gdk_gl_context_set_use_es -Wl,--wrap=gdk_gl_context_realize \
		-Wl,--wrap=boxrig_gtk_gl_surface_create -Wl,--wrap=boxrig_gtk_gl_surface_draw \
		$(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) -o $@

test-gtk3-rendering: $(BUILD_DIR)/tests/test_gtk3_rendering
	$(XVFB_RUN) -a env GDK_BACKEND=x11 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 \
		UBSAN_OPTIONS=halt_on_error=1 bash -c 'for policy in cairo prefer require; do for fault in none context; do $(BUILD_DIR)/tests/test_gtk3_rendering $$policy $$fault || exit; done; done'
	$(XVFB_RUN) -a env BOXRIG_TEST_WESTON_BACKEND=x11 bash tests/gtk/run_gl_wayland.sh $(BUILD_DIR)/tests/test_gtk3_rendering cairo none
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_GL=gles LIBGL_ALWAYS_SOFTWARE=1 \
		ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 \
		$(BUILD_DIR)/tests/test_gtk3_rendering require toggle
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_GL=gles LIBGL_ALWAYS_SOFTWARE=1 \
		ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 \
		$(BUILD_DIR)/tests/test_gtk3_rendering prefer toggle

test: test-gtk3-rendering

.PHONY: test-gtk3-gles
test-gtk3-gles: $(BUILD_DIR)/tests/test_gtk3_rendering $(GTK3_WIDGET_TEST_BINARY) $(GTK3_EXAMPLE_BINARY) $(FRONTEND_SAMPLE_X11_TEST_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_GL=gles LIBGL_ALWAYS_SOFTWARE=1 BOXRIG_TEST_GL_API=gles ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk3_rendering require none
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_GL=gles LIBGL_ALWAYS_SOFTWARE=1 GDK_SCALE=2 BOXRIG_TEST_GL_API=gles ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk3_rendering require none
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_GL=gles LIBGL_ALWAYS_SOFTWARE=1 MESA_GLES_VERSION_OVERRIDE=3.0 MESA_EXTENSION_OVERRIDE=-GL_EXT_sRGB_write_control BOXRIG_TEST_GL_API=gles ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk3_rendering require none
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_GL= LIBGL_ALWAYS_SOFTWARE=1 BOXRIG_TEST_GL_API=gl ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk3_rendering require es-context
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_GL=gles LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk3_rendering prefer es-renderer
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_GL=gles LIBGL_ALWAYS_SOFTWARE=1 BOXRIG_TEST_RENDER_OPENGL=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(GTK3_WIDGET_TEST_BINARY) "$(TEST_FONT_FILE)"
	$(XVFB_RUN) -a env GDK_GL=gles LIBGL_ALWAYS_SOFTWARE=1 BOXRIG_TEST_GL_API=gles BOXRIG_TEST_WESTON_BACKEND=x11 bash tests/gtk/run_gl_wayland.sh $(BUILD_DIR)/tests/test_gtk3_rendering require none
	$(XVFB_RUN) -a env GDK_GL= LIBGL_ALWAYS_SOFTWARE=1 BOXRIG_TEST_GL_API=gl BOXRIG_TEST_WESTON_BACKEND=x11 bash tests/gtk/run_gl_wayland.sh $(BUILD_DIR)/tests/test_gtk3_rendering require es-context
	$(XVFB_RUN) -a env GDK_GL=gles LIBGL_ALWAYS_SOFTWARE=1 BOXRIG_TEST_WESTON_BACKEND=x11 bash tests/gtk/run_gl_wayland.sh $(BUILD_DIR)/tests/test_gtk3_rendering prefer es-renderer
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_GL=gles LIBGL_ALWAYS_SOFTWARE=1 BOXRIG_TEST_SAMPLE_RENDERER=--renderer=opengl BOXRIG_TEST_SAMPLE_GRAPHICS_API='OpenGL ES' ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) GTK3 $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) --color-demo

test: test-gtk3-gles

.PHONY: test-gtk3-opengl test-gtk3-opengl-videos

test-gtk3-opengl: $(GTK3_WIDGET_TEST_BINARY) $(BUILD_DIR)/tests/test_gtk3_rendering $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(FRONTEND_SAMPLE_X11_TEST_BINARY) $(WAYLAND_X11_PIXEL_PROBE_BINARY)
	$(XVFB_RUN) -a env GDK_BACKEND=x11 NO_AT_BRIDGE=1 BOXRIG_TEST_RENDER_OPENGL=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(GTK3_WIDGET_TEST_BINARY) "$(TEST_FONT_FILE)"
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_SCALE=2 NO_AT_BRIDGE=1 BOXRIG_TEST_RENDER_OPENGL=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(GTK3_WIDGET_TEST_BINARY) "$(TEST_FONT_FILE)"
	$(XVFB_RUN) -a env BOXRIG_TEST_WESTON_BACKEND=x11 bash tests/gtk/run_gl_wayland.sh env BOXRIG_TEST_RENDER_OPENGL=1 $(GTK3_WIDGET_TEST_BINARY) "$(TEST_FONT_FILE)"
	$(XVFB_RUN) -a env BOXRIG_TEST_WESTON_BACKEND=x11 bash tests/gtk/run_gl_wayland.sh $(BUILD_DIR)/tests/test_gtk3_rendering require none
	$(XVFB_RUN) -a env GDK_BACKEND=x11 BOXRIG_TEST_SAMPLE_RENDERER=--renderer=opengl ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) GTK3 $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a env BOXRIG_TEST_SAMPLE_RENDERER=opengl BOXRIG_TEST_WESTON_RENDERER=gl $(WAYLAND_FRONTEND_SAMPLE_TEST_RUNNER) GTK3 "$(WESTON)" "$(GTK3_EXAMPLE_BINARY)" "$(PTY_HELPER_BINARY)" "$(WAYLAND_X11_PIXEL_PROBE_BINARY)"
	BOXRIG_GTK_RENDERER=opengl $(MAKE) test-gtk3-gestament

test-gtk3-opengl-videos: $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env GDK_BACKEND=x11 node tests/run_native_cursor_video.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step24/gtk3-x11 opengl
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env GDK_BACKEND=wayland BOXRIG_TEST_BLINK_WAYLAND=1 BOXRIG_TEST_WESTON_RENDERER=gl node tests/run_native_cursor_video.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step24/gtk3-wayland opengl

test: test-gtk3-opengl test-gtk3-opengl-videos

.PHONY: test-gtk4-rendering
$(BUILD_DIR)/tests/test_gtk4_rendering: tests/gtk4/test_gtk4_rendering.c $(GTK4_HEADERS) $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/gtk/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) -Iinclude $(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) $< \
		-Wl,--wrap=gtk_gl_area_new -Wl,--wrap=boxrig_gtk_gl_surface_draw \
		$(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) -o $@

test-gtk4-rendering: $(BUILD_DIR)/tests/test_gtk4_rendering
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_DEBUG=gl-prefer-gl GSK_RENDERER=cairo $(GTK4_TEST_IM_ENV) ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 \
		UBSAN_OPTIONS=halt_on_error=1 bash -c 'for policy in cairo prefer require; do for fault in none context; do $(BUILD_DIR)/tests/test_gtk4_rendering $$policy $$fault || exit; done; done'

test: test-gtk4-rendering

.PHONY: test-gtk4-opengl test-gtk4-opengl-videos

test-gtk4-opengl: $(GTK4_WIDGET_TEST_BINARY) $(BUILD_DIR)/tests/test_gtk4_rendering $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(FRONTEND_SAMPLE_X11_TEST_BINARY) $(WAYLAND_X11_PIXEL_PROBE_BINARY)
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_DEBUG=gl-prefer-gl GSK_RENDERER=gl $(GTK4_TEST_IM_ENV) BOXRIG_TEST_RENDER_OPENGL=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(GTK4_WIDGET_TEST_BINARY) "$(TEST_FONT_FILE)"
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_DEBUG=gl-prefer-gl GSK_RENDERER=gl GDK_SCALE=2 $(GTK4_TEST_IM_ENV) BOXRIG_TEST_RENDER_OPENGL=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(GTK4_WIDGET_TEST_BINARY) "$(TEST_FONT_FILE)"
	$(XVFB_RUN) -a env GDK_DEBUG=gl-prefer-gl BOXRIG_TEST_WESTON_BACKEND=x11 bash tests/gtk/run_gl_wayland.sh env GSK_RENDERER=gl $(GTK4_TEST_IM_ENV) BOXRIG_TEST_RENDER_OPENGL=1 $(GTK4_WIDGET_TEST_BINARY) "$(TEST_FONT_FILE)"
	$(XVFB_RUN) -a env GDK_DEBUG=gl-prefer-gl BOXRIG_TEST_WESTON_BACKEND=x11 bash tests/gtk/run_gl_wayland.sh env GSK_RENDERER=gl $(GTK4_TEST_IM_ENV) $(BUILD_DIR)/tests/test_gtk4_rendering require none
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_DEBUG=gl-prefer-gl GSK_RENDERER=ngl GDK_SCALE=2 $(GTK4_TEST_IM_ENV) ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk4_rendering require none
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_DEBUG=gl-prefer-gl GSK_RENDERER=gl $(GTK4_TEST_IM_ENV) BOXRIG_TEST_SAMPLE_RENDERER=--renderer=opengl ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) GTK4 $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a env GDK_DEBUG=gl-prefer-gl $(GTK4_TEST_IM_ENV) BOXRIG_TEST_SAMPLE_RENDERER=opengl BOXRIG_TEST_WESTON_RENDERER=gl $(WAYLAND_FRONTEND_SAMPLE_TEST_RUNNER) GTK4 "$(WESTON)" "$(GTK4_EXAMPLE_BINARY)" "$(PTY_HELPER_BINARY)" "$(WAYLAND_X11_PIXEL_PROBE_BINARY)"

test-gtk4-opengl-videos: $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env GDK_BACKEND=x11 GDK_DEBUG=gl-prefer-gl GSK_RENDERER=gl $(GTK4_TEST_IM_ENV) node tests/run_native_cursor_video.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step24/gtk4-x11 opengl
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env GDK_BACKEND=wayland GDK_DEBUG=gl-prefer-gl GSK_RENDERER=gl $(GTK4_TEST_IM_ENV) BOXRIG_TEST_BLINK_WAYLAND=1 BOXRIG_TEST_WESTON_RENDERER=gl node tests/run_native_cursor_video.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step24/gtk4-wayland opengl

test: test-gtk4-opengl test-gtk4-opengl-videos

.PHONY: test-gtk4-gles
test-gtk4-gles: $(GTK4_WIDGET_TEST_BINARY) $(BUILD_DIR)/tests/test_gtk4_rendering
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_DEBUG=gl-disable-gl GSK_RENDERER=gl $(GTK4_TEST_IM_ENV) BOXRIG_TEST_RENDER_OPENGL=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(GTK4_WIDGET_TEST_BINARY) "$(TEST_FONT_FILE)"
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_DEBUG=gl-disable-gl GSK_RENDERER=ngl GDK_SCALE=2 $(GTK4_TEST_IM_ENV) ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk4_rendering require none
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_DEBUG=gl-disable-gl GSK_RENDERER=cairo LIBGL_ALWAYS_SOFTWARE=1 MESA_GLES_VERSION_OVERRIDE=3.0 MESA_EXTENSION_OVERRIDE=-GL_EXT_sRGB_write_control $(GTK4_TEST_IM_ENV) ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk4_rendering require none
	$(XVFB_RUN) -a env GDK_DEBUG=gl-disable-gl BOXRIG_TEST_WESTON_BACKEND=x11 bash tests/gtk/run_gl_wayland.sh env GSK_RENDERER=gl $(GTK4_TEST_IM_ENV) $(BUILD_DIR)/tests/test_gtk4_rendering require none

test: test-gtk4-gles

.PHONY: test-gtk-render-switch
GTK_SWITCH_WRAPPERS := -Wl,--wrap=gtk_gl_area_new -Wl,--wrap=boxrig_gtk_gl_surface_create -Wl,--wrap=boxrig_gtk_gl_surface_destroy \
	-Wl,--wrap=boxrig_gtk_gl_surface_draw -Wl,--wrap=boxrig_gtk_gl_surface_present -Wl,--wrap=boxrig_pango_cairo_renderer_draw_view_composition

$(BUILD_DIR)/tests/test_gtk3_render_switch: tests/gtk/test_render_switch.c $(GTK3_HEADERS) $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/gtk/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) -Iinclude -Isrc $(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) $(SANITIZERS) $< \
		$(GTK_SWITCH_WRAPPERS) $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) -o $@

$(BUILD_DIR)/tests/test_gtk4_render_switch: tests/gtk/test_render_switch.c $(GTK4_HEADERS) $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/gtk/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) -Iinclude -Isrc $(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) $< \
		$(GTK_SWITCH_WRAPPERS) $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) -o $@

test-gtk-render-switch: $(BUILD_DIR)/tests/test_gtk3_render_switch $(BUILD_DIR)/tests/test_gtk4_render_switch
	$(XVFB_RUN) -a env GDK_BACKEND=x11 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk3_render_switch
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_DEBUG=gl-prefer-gl GSK_RENDERER=gl $(GTK4_TEST_IM_ENV) ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk4_render_switch
	$(XVFB_RUN) -a env BOXRIG_TEST_WESTON_BACKEND=x11 bash tests/gtk/run_gl_wayland.sh $(BUILD_DIR)/tests/test_gtk3_render_switch
	$(XVFB_RUN) -a env GDK_DEBUG=gl-prefer-gl BOXRIG_TEST_WESTON_BACKEND=x11 bash tests/gtk/run_gl_wayland.sh env GSK_RENDERER=gl $(GTK4_TEST_IM_ENV) $(BUILD_DIR)/tests/test_gtk4_render_switch

test: test-gtk-render-switch

.PHONY: test-gtk-render-switch-videos
test-gtk-render-switch-videos: $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env GDK_BACKEND=x11 BOXRIG_TEST_RENDER_SWITCH_VIDEO=1 node tests/run_native_cursor_video.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step24/switch-gtk3-x11 cairo
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env GDK_BACKEND=wayland BOXRIG_TEST_BLINK_WAYLAND=1 BOXRIG_TEST_WESTON_RENDERER=gl BOXRIG_TEST_RENDER_SWITCH_VIDEO=1 node tests/run_native_cursor_video.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step24/switch-gtk3-wayland cairo
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env GDK_BACKEND=x11 GDK_DEBUG=gl-prefer-gl GSK_RENDERER=gl $(GTK4_TEST_IM_ENV) BOXRIG_TEST_RENDER_SWITCH_VIDEO=1 node tests/run_native_cursor_video.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step24/switch-gtk4-x11 cairo
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env GDK_BACKEND=wayland GDK_DEBUG=gl-prefer-gl GSK_RENDERER=gl $(GTK4_TEST_IM_ENV) BOXRIG_TEST_BLINK_WAYLAND=1 BOXRIG_TEST_WESTON_RENDERER=gl BOXRIG_TEST_RENDER_SWITCH_VIDEO=1 node tests/run_native_cursor_video.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step24/switch-gtk4-wayland cairo

test: test-gtk-render-switch-videos

.PHONY: test-gtk-build-variants
test-gtk-build-variants:
	$(MAKE) BUILD_DIR=$(BUILD_DIR)/gtk-build-variants GTK_OPENGL=1 test-gtk3-package test-gtk4-package
	$(MAKE) BUILD_DIR=$(BUILD_DIR)/gtk-build-variants GTK_OPENGL=0 test-gtk3-package test-gtk4-package
	$(MAKE) BUILD_DIR=$(BUILD_DIR)/gtk-build-variants GTK_OPENGL=1 test-gtk3-package test-gtk4-package

test: test-gtk-build-variants

.PHONY: test-gtk-opengl-continuous-output-videos
test-gtk-opengl-continuous-output-videos: $(FRONTEND_SAMPLE_X11_TEST_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a env GDK_BACKEND=x11 BOXRIG_TEST_SAMPLE_RENDERER=--renderer=opengl node tests/run_continuous_output_video.mjs $(FRONTEND_SAMPLE_X11_TEST_BINARY) GTK3 $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step24/continuous-gtk3
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_DEBUG=gl-prefer-gl GSK_RENDERER=gl $(GTK4_TEST_IM_ENV) BOXRIG_TEST_SAMPLE_RENDERER=--renderer=opengl node tests/run_continuous_output_video.mjs $(FRONTEND_SAMPLE_X11_TEST_BINARY) GTK4 $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step24/continuous-gtk4

test: test-gtk-opengl-continuous-output-videos
