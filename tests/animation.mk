.PHONY: test-blink
test-blink: $(BUILD_DIR)/tests/test_blink_phase $(BUILD_DIR)/tests/test_animation_clock \
        $(BUILD_DIR)/tests/test_animation_runtime $(BUILD_DIR)/tests/test_animation_poll \
        $(BUILD_DIR)/tests/test_x11_blink
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_blink_phase
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_animation_clock
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_animation_runtime
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_animation_poll
	$(XVFB_RUN) -a env BOXRIG_TEST_BLINK_VIDEO=$(abspath $(BUILD_DIR)/tests/x11-blink-fake.mkv) ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_x11_blink
	$(XVFB_RUN) -a env BOXRIG_TEST_BLINK_REAL_CLOCK=1 BOXRIG_TEST_BLINK_VIDEO=$(abspath $(BUILD_DIR)/tests/x11-blink-real.mkv) ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_x11_blink

$(BUILD_DIR)/tests/test_blink_phase: tests/test_blink_phase.c src/ui/blink_private.h $(UI_HEADERS) $(UI_LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc/ui $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) -o $@

$(BUILD_DIR)/tests/test_animation_clock: tests/test_animation_clock.c $(CORE_HEADERS) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) -Wl,--wrap=calloc -o $@

$(BUILD_DIR)/tests/test_animation_runtime: tests/test_animation_runtime.c $(UI_HEADERS) $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) -o $@

$(BUILD_DIR)/tests/test_animation_poll: tests/test_animation_poll.c $(UI_HEADERS) $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) -o $@

$(BUILD_DIR)/tests/test_x11_blink: tests/x11/test_x11_blink.c $(UI_HEADERS) $(X11_HEADERS) $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) $(DBUS_LIBS) -o $@

# Native cursor phase tests share the public view contract.
.PHONY: test-native-blink
test-blink: test-native-blink
test-native-blink: $(BUILD_DIR)/tests/test_gtk_animation \
	$(BUILD_DIR)/tests/test_gtk3_widget_animation $(BUILD_DIR)/tests/test_gtk4_widget_animation \
	$(BUILD_DIR)/tests/test_pangocairo_blink $(BUILD_DIR)/tests/test_opengl_blink \
	$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_blink.exe $(MINGW_I686_BUILD_DIR)/tests/test_win32_blink.exe \
	$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_animation.exe $(MINGW_I686_BUILD_DIR)/tests/test_win32_animation.exe
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk_animation
	$(XVFB_RUN) -a env GDK_BACKEND=x11 NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk3_widget_animation
	$(XVFB_RUN) -a env BOXRIG_TEST_GTK4_IM_MODULE=gtk-im-context-simple GTK_IM_MODULE=gtk-im-context-simple GDK_BACKEND=x11 GSK_RENDERER=cairo NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk4_widget_animation
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_pangocairo_blink
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_opengl_blink
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_blink.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_win32_blink.exe)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_animation.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_win32_animation.exe)

$(BUILD_DIR)/tests/test_gtk_animation: tests/gtk/test_animation.c src/gtk/animation.h $(UI_HEADERS) $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc/gtk $(GTK3_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) -Wl,--wrap=g_get_monotonic_time -o $@

$(BUILD_DIR)/tests/test_gtk3_widget_animation: tests/gtk/test_widget_animation.c $(GTK3_HEADERS) $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(GTK3_CPPFLAGS) -DBOXRIG_TEST_GTK3 $(CFLAGS) $(GTK3_PROJECT_CFLAGS) $(SANITIZERS) $< $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) -lm -Wl,--wrap=g_get_monotonic_time -o $@

$(BUILD_DIR)/tests/test_gtk4_widget_animation: tests/gtk/test_widget_animation.c $(GTK4_HEADERS) $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) $< $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) -lm -Wl,--wrap=g_get_monotonic_time -o $@

$(BUILD_DIR)/tests/test_pangocairo_blink: tests/pangocairo/test_pangocairo_blink.c tests/blink_renderer_fixture.c tests/selection_renderer_fixture.c tests/blink_renderer_fixture.h tests/selection_renderer_fixture.h tests/color_renderer_fixture.h src/pangocairo/renderer.c $(PANGO_CANDIDATE_OBJECT) src/pangocairo/renderer.h src/pangocairo/renderer_private.h src/pangocairo/glyph_fit.h src/ui/glyph_fit.h src/ui/view_private.h $(UI_HEADERS) $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc -Itests $(POSIX_CPPFLAGS) $(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< tests/blink_renderer_fixture.c tests/selection_renderer_fixture.c src/pangocairo/renderer.c $(PANGO_CANDIDATE_OBJECT) $(UI_LIBRARY) $(LIBRARY) $(PANGO_CAIRO_LIBS) -o $@

$(BUILD_DIR)/tests/test_opengl_blink: tests/test_opengl_blink.c tests/blink_renderer_fixture.c tests/selection_renderer_fixture.c tests/blink_renderer_fixture.h tests/selection_renderer_fixture.h tests/color_renderer_fixture.h tests/opengl_host.c tests/opengl_host.h $(OPENGL_RENDERER_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc -Itests $(POSIX_CPPFLAGS) $(OPENGL_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< tests/blink_renderer_fixture.c tests/selection_renderer_fixture.c tests/opengl_host.c $(OPENGL_RENDERER_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(OPENGL_RENDERER_LIBS) -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_blink.exe: tests/win32/test_win32_blink.c tests/blink_renderer_fixture.c tests/selection_renderer_fixture.c tests/decoration_integration_fixture.c tests/blink_renderer_fixture.h tests/selection_renderer_fixture.h tests/color_renderer_fixture.h $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< tests/blink_renderer_fixture.c tests/selection_renderer_fixture.c tests/decoration_integration_fixture.c $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_win32_blink.exe: tests/win32/test_win32_blink.c tests/blink_renderer_fixture.c tests/selection_renderer_fixture.c tests/decoration_integration_fixture.c tests/blink_renderer_fixture.h tests/selection_renderer_fixture.h tests/color_renderer_fixture.h $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< tests/blink_renderer_fixture.c tests/selection_renderer_fixture.c tests/decoration_integration_fixture.c $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_animation.exe: tests/win32/test_win32_animation.c src/win32/animation.c src/win32/animation.h $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -mnop-fun-dllimport $< src/win32/animation.c $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -Wl,--wrap=GetTickCount64 -Wl,--wrap=SetTimer -Wl,--wrap=KillTimer -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_win32_animation.exe: tests/win32/test_win32_animation.c src/win32/animation.c src/win32/animation.h $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -mnop-fun-dllimport $< src/win32/animation.c $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -Wl,--wrap=GetTickCount64@0 -Wl,--wrap=SetTimer@16 -Wl,--wrap=KillTimer@8 -o $@

test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_animation.exe $(MINGW_I686_BUILD_DIR)/tests/test_win32_animation.exe $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_blink.exe $(MINGW_I686_BUILD_DIR)/tests/test_win32_blink.exe

.PHONY: test-x11-scheduler-required
test-x11-scheduler-required: $(BUILD_DIR)/tests/test_x11_scheduler_required
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_x11_scheduler_required: tests/x11/test_x11_scheduler_required.c $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) $(DBUS_LIBS) -o $@

.PHONY: test-native-blink-videos
test-native-blink: test-native-blink-videos test-sync-recovery-videos
test-native-blink-videos: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' node tests/run_native_cursor_video.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-blink/x11-software x11
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_cursor_video.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-blink/x11-opengl opengl
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env GDK_BACKEND=x11 node tests/run_native_cursor_video.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-blink/gtk3-x11
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GSK_RENDERER=cairo node tests/run_native_cursor_video.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-blink/gtk4-x11
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_BLINK_WAYLAND=1 GDK_BACKEND=wayland node tests/run_native_cursor_video.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-blink/gtk3-wayland
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env $(GTK4_TEST_IM_ENV) BOXRIG_TEST_BLINK_WAYLAND=1 GDK_BACKEND=wayland GSK_RENDERER=cairo node tests/run_native_cursor_video.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-blink/gtk4-wayland
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_BLINK_WAYLAND=1 node tests/run_native_cursor_video.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-blink/native-wayland-software wayland
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_BLINK_WAYLAND=1 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_cursor_video.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-blink/native-wayland-opengl opengl

$(MINGW_AMD64_BUILD_DIR)/tests/blink_focus_peer.exe: tests/win32/blink_focus_peer.c tests/animation.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< -luser32 -o $@

$(MINGW_I686_BUILD_DIR)/tests/blink_focus_peer.exe: tests/win32/blink_focus_peer.c tests/animation.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< -luser32 -o $@

test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/blink_focus_peer.exe $(MINGW_I686_BUILD_DIR)/tests/blink_focus_peer.exe

.PHONY: test-text-blink-core
test-text-blink-core: $(BUILD_DIR)/tests/test_text_blink_core
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_text_blink_core: tests/test_text_blink_core.c $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) $(SANITIZERS) -o $@

.PHONY: test-text-blink
test-text-blink: test-text-blink-core $(BUILD_DIR)/tests/test_text_blink_runtime $(BUILD_DIR)/tests/test_x11_text_blink test-native-text-blink-videos
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_text_blink_runtime
	$(XVFB_RUN) -a $(BUILD_DIR)/tests/test_x11_text_blink

$(BUILD_DIR)/tests/test_text_blink_runtime: tests/test_text_blink_runtime.c $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) -Wl,--wrap=boxrig_terminal_get_cell $(SANITIZERS) -o $@

$(BUILD_DIR)/tests/test_x11_text_blink: tests/x11/test_x11_text_blink.c tests/blink_renderer_fixture.c tests/selection_renderer_fixture.c tests/blink_renderer_fixture.h tests/selection_renderer_fixture.h $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) -Itests $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/x11/test_x11_text_blink.c tests/blink_renderer_fixture.c tests/selection_renderer_fixture.c $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) $(DBUS_LIBS) $(SANITIZERS) -o $@

.PHONY: test-native-text-blink-videos
test-native-text-blink-videos: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' node tests/run_native_text_blink_video.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-text-blink/x11-software x11
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_text_blink_video.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-text-blink/x11-opengl opengl
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env GDK_BACKEND=x11 node tests/run_native_text_blink_video.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-text-blink/gtk3-x11
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GSK_RENDERER=cairo node tests/run_native_text_blink_video.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-text-blink/gtk4-x11
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_BLINK_WAYLAND=1 GDK_BACKEND=wayland node tests/run_native_text_blink_video.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-text-blink/gtk3-wayland
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env $(GTK4_TEST_IM_ENV) BOXRIG_TEST_BLINK_WAYLAND=1 GDK_BACKEND=wayland GSK_RENDERER=cairo node tests/run_native_text_blink_video.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-text-blink/gtk4-wayland
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_BLINK_WAYLAND=1 node tests/run_native_text_blink_video.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-text-blink/native-wayland-software wayland
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_BLINK_WAYLAND=1 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_text_blink_video.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-text-blink/native-wayland-opengl opengl

.PHONY: test-cursor-style
test-cursor-style: $(BUILD_DIR)/tests/test_cursor_style $(BUILD_DIR)/tests/test_decoration_demo
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_cursor_style
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_decoration_demo

$(BUILD_DIR)/tests/test_cursor_style: tests/test_cursor_style.c $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) -o $@

$(BUILD_DIR)/tests/test_decoration_demo: tests/test_decoration_demo.c examples/boxrig_term/common/decoration_demo.c examples/boxrig_term/common/color_demo.c $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_decoration_demo.c examples/boxrig_term/common/decoration_demo.c examples/boxrig_term/common/color_demo.c $(UI_LIBRARY) $(LIBRARY) -o $@

.PHONY: test-native-cursor-style-videos
test-native-cursor-style-videos: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' node tests/run_native_cursor_style_video.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-cursor-style/x11-software x11
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_cursor_style_video.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-cursor-style/x11-opengl opengl
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env GDK_BACKEND=x11 node tests/run_native_cursor_style_video.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-cursor-style/gtk3-x11
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GSK_RENDERER=cairo node tests/run_native_cursor_style_video.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-cursor-style/gtk4-x11
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_BLINK_WAYLAND=1 GDK_BACKEND=wayland node tests/run_native_cursor_style_video.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-cursor-style/gtk3-wayland
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env $(GTK4_TEST_IM_ENV) BOXRIG_TEST_BLINK_WAYLAND=1 GDK_BACKEND=wayland GSK_RENDERER=cairo node tests/run_native_cursor_style_video.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-cursor-style/gtk4-wayland
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_BLINK_WAYLAND=1 node tests/run_native_cursor_style_video.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-cursor-style/native-wayland-software wayland
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_BLINK_WAYLAND=1 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_cursor_style_video.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-cursor-style/native-wayland-opengl opengl

test: test-native-cursor-style-videos

.PHONY: test-native-cursor-box-videos
test-native-cursor-box-videos: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_CURSOR_BOX=1 node tests/run_native_cursor_style_video.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/cursor-box/x11 x11
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_CURSOR_BOX=1 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_cursor_style_video.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/cursor-box/opengl opengl
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_CURSOR_BOX=1 GDK_BACKEND=x11 node tests/run_native_cursor_style_video.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/cursor-box/gtk3
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_CURSOR_BOX=1 $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GSK_RENDERER=cairo node tests/run_native_cursor_style_video.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/cursor-box/gtk4

test: test-native-cursor-box-videos

.PHONY: test-native-wide-cursor-videos
test-native-wide-cursor-videos: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_WIDE_CURSOR=1 GDK_BACKEND=x11 node tests/run_native_cursor_style_video.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/plan10-wide-cursor/gtk3
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_WIDE_CURSOR=1 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_cursor_style_video.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/plan10-wide-cursor/opengl opengl

test: test-native-wide-cursor-videos

.PHONY: test-native-font-cursor-videos
test-native-font-cursor-videos: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_FONT_CURSOR=1 GDK_BACKEND=x11 node tests/run_native_cursor_style_video.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/plan10-font-cursor/gtk3
	$(XVFB_RUN) -a -s '-screen 0 1280x1024x24' env BOXRIG_TEST_FONT_CURSOR=1 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_cursor_style_video.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/plan10-font-cursor/opengl opengl

test: test-native-font-cursor-videos

.PHONY: test-animation-integration
test-animation-integration: $(BUILD_DIR)/tests/test_cursor_animation_dirty $(BUILD_DIR)/tests/test_animation_integration $(BUILD_DIR)/tests/animation-scheduler-example $(BUILD_DIR)/tests/animation-manual-example
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_cursor_animation_dirty
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_animation_integration
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/animation-scheduler-example
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/animation-manual-example

$(BUILD_DIR)/tests/test_cursor_animation_dirty: tests/test_cursor_animation_dirty.c $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) -lm -o $@

$(BUILD_DIR)/tests/test_animation_integration: tests/test_animation_integration.c $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) -lm -Wl,--wrap=boxrig_animation_clock_update_monotonic_time -o $@

$(BUILD_DIR)/tests/animation-scheduler-example: examples/ui/animation_scheduler.c $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) -lm -o $@

$(BUILD_DIR)/tests/animation-manual-example: examples/ui/animation_manual.c $(UI_LIBRARY) $(LIBRARY) tests/animation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) -lm -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/animation_modules.dll: tests/win32/test_animation_modules.c src/win32/animation.c src/win32/animation.h $(MINGW_AMD64_BUILD_DIR)/libboxrig-ui.a $(MINGW_AMD64_BUILD_DIR)/libboxrig.a tests/animation.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -shared -static-libgcc -DBOXRIG_TEST_ANIMATION_DLL tests/win32/test_animation_modules.c src/win32/animation.c $(MINGW_AMD64_BUILD_DIR)/libboxrig-ui.a $(MINGW_AMD64_BUILD_DIR)/libboxrig.a -luser32 -Wl,--out-implib,$(MINGW_AMD64_BUILD_DIR)/tests/animation_modules.dll.a -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_animation_modules.exe: tests/win32/test_animation_modules.c src/win32/animation.c src/win32/animation.h $(MINGW_AMD64_BUILD_DIR)/libboxrig-ui.a $(MINGW_AMD64_BUILD_DIR)/libboxrig.a $(MINGW_AMD64_BUILD_DIR)/tests/animation_modules.dll tests/animation.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_animation_modules.c src/win32/animation.c $(MINGW_AMD64_BUILD_DIR)/tests/animation_modules.dll.a $(MINGW_AMD64_BUILD_DIR)/libboxrig-ui.a $(MINGW_AMD64_BUILD_DIR)/libboxrig.a -luser32 -o $@

$(MINGW_I686_BUILD_DIR)/tests/animation_modules.dll: tests/win32/test_animation_modules.c src/win32/animation.c src/win32/animation.h $(MINGW_I686_BUILD_DIR)/libboxrig-ui.a $(MINGW_I686_BUILD_DIR)/libboxrig.a tests/animation.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -shared -static-libgcc -DBOXRIG_TEST_ANIMATION_DLL tests/win32/test_animation_modules.c src/win32/animation.c $(MINGW_I686_BUILD_DIR)/libboxrig-ui.a $(MINGW_I686_BUILD_DIR)/libboxrig.a -luser32 -Wl,--out-implib,$(MINGW_I686_BUILD_DIR)/tests/animation_modules.dll.a -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_animation_modules.exe: tests/win32/test_animation_modules.c src/win32/animation.c src/win32/animation.h $(MINGW_I686_BUILD_DIR)/libboxrig-ui.a $(MINGW_I686_BUILD_DIR)/libboxrig.a $(MINGW_I686_BUILD_DIR)/tests/animation_modules.dll tests/animation.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_animation_modules.c src/win32/animation.c $(MINGW_I686_BUILD_DIR)/tests/animation_modules.dll.a $(MINGW_I686_BUILD_DIR)/libboxrig-ui.a $(MINGW_I686_BUILD_DIR)/libboxrig.a -luser32 -o $@

.PHONY: test-win32-animation-modules
test-native-blink: test-win32-animation-modules
test-win32-animation-modules: $(MINGW_AMD64_BUILD_DIR)/tests/test_animation_modules.exe $(MINGW_I686_BUILD_DIR)/tests/test_animation_modules.exe
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_animation_modules.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_animation_modules.exe)

test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_animation_modules.exe $(MINGW_I686_BUILD_DIR)/tests/test_animation_modules.exe
