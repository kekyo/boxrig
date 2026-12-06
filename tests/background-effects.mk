.PHONY: test-background-layers
test: test-background-layers
test-background-layers: $(BUILD_DIR)/tests/test_background_layers $(MINGW_AMD64_RENDERER_TEST) $(MINGW_I686_RENDERER_TEST)
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<
	$(WINE_RUN) $(abspath $(MINGW_AMD64_RENDERER_TEST)) --background
	$(WINE_RUN) $(abspath $(MINGW_I686_RENDERER_TEST)) --background

$(BUILD_DIR)/tests/test_background_layers: tests/test_background_layers.c tests/opengl_host.c src/pangocairo/renderer.c $(PANGO_CANDIDATE_OBJECT) $(OPENGL_RENDERER_LIBRARY) $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/background-effects.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) -Isrc -Itests $(POSIX_CPPFLAGS) $(PANGO_CAIRO_CPPFLAGS) $(OPENGL_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $(filter-out %.mk,$^) $(OPENGL_RENDERER_LIBS) $(X11_LIBS) $(PANGO_CAIRO_LIBS) -lm -o $@

$(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(MINGW_AMD64_EXAMPLE) $(MINGW_I686_EXAMPLE): examples/boxrig_term/common/background_demo.h

.PHONY: test-win32-background-effect
test: test-win32-background-effect
test-win32-background-effect: $(MINGW_AMD64_BUILD_DIR)/tests/test_background_effect.exe $(MINGW_I686_BUILD_DIR)/tests/test_background_effect.exe
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_background_effect.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_background_effect.exe)
test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_background_effect.exe $(MINGW_I686_BUILD_DIR)/tests/test_background_effect.exe

$(MINGW_AMD64_BUILD_DIR)/tests/background_effect_scene.exe: tests/win32/background_effect_scene.c tests/background-effects.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CFLAGS) $(PROJECT_CFLAGS) $< -lgdi32 -luser32 -o $@
$(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_background_probe.exe: tests/win32/background_effect_probe.c examples/boxrig_term/win32/application_internal.h $(UI_HEADERS) $(WIN32_HEADERS) $(WIN32_EXAMPLE_SOURCES) $(WIN32_TERM_AMD64_RENDERER_LIBRARIES) $(MINGW_AMD64_EXAMPLE_RESOURCE) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(CONPTY_HEADER) tests/background-effects.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/boxrig_term/win32/amd64
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(WIN32_TERM_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) $< $(MINGW_AMD64_EXAMPLE_RESOURCE) $(WIN32_TERM_AMD64_RENDERER_LIBRARIES) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) $(WIN32_TERM_RENDERER_LIBS) -ladvapi32 -lcomctl32 -Wl,--wrap=boxrig_win32_terminal_component_set_key_router -o $@
test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/background_effect_scene.exe $(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_background_probe.exe

$(MINGW_AMD64_BUILD_DIR)/tests/test_background_effect.exe: tests/win32/test_background_effect.c $(MINGW_AMD64_WIN32_LIBRARY) tests/background-effects.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) -Isrc/win32 $(WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_WIN32_LIBRARY) -luser32 -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_background_effect.exe: tests/win32/test_background_effect.c $(MINGW_I686_WIN32_LIBRARY) tests/background-effects.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) -Isrc/win32 $(WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_WIN32_LIBRARY) -luser32 -o $@

.PHONY: test-x11-background-effect
test: test-x11-background-effect
test-x11-background-effect: $(BUILD_DIR)/tests/test_x11_background_effect
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_x11_background_effect: tests/test_x11_background_effect.c $(X11_LIBRARY) tests/background-effects.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(X11_LIBRARY) -lX11 -lXfixes -o $@

.PHONY: test-wayland-background-effect
test: test-wayland-background-effect
test-wayland-background-effect: $(BUILD_DIR)/tests/test_wayland_background_effect
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<
$(BUILD_DIR)/tests/test_wayland_background_effect: tests/wayland/test_background_effect.c $(BACKGROUND_WAYLAND_SERVER_HEADER) $(BACKGROUND_WAYLAND_LIBRARY) tests/background-effects.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) -I$(WAYLAND_PROTOCOL_DIR) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(BACKGROUND_WAYLAND_LIBRARY) $(shell pkg-config --libs wayland-client wayland-server) -o $@

.PHONY: test-gtk-background-effect
test: test-gtk-background-effect
test-gtk-background-effect: $(BUILD_DIR)/tests/test_gtk3_background_effect $(BUILD_DIR)/tests/test_gtk4_background_effect
	GDK_BACKEND=wayland GTK_A11Y=none NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 $<
	GDK_BACKEND=wayland GSK_RENDERER=cairo GTK_A11Y=none NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 $(BUILD_DIR)/tests/test_gtk4_background_effect
$(BUILD_DIR)/tests/test_gtk3_background_effect: tests/gtk/test_background_effect.c tests/gtk/ime_server.c tests/gtk/ime_server.h $(GTK_IME_XDG_SERVER_HEADER) $(WAYLAND_TEXT_INPUT_SERVER_HEADER) $(WAYLAND_TEXT_INPUT_SOURCE) $(WAYLAND_XDG_SHELL_SOURCE) $(BACKGROUND_WAYLAND_SERVER_HEADER) $(BACKGROUND_WAYLAND_LIBRARY) $(BACKGROUND_GTK3_LIBRARY) tests/background-effects.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK3_CPPFLAGS) $(WAYLAND_CPPFLAGS) -I$(WAYLAND_PROTOCOL_DIR) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) $(SANITIZERS) -DBOXRIG_TEST_GTK3=1 -DBOXRIG_TEST_BACKGROUND_EFFECT=1 $< tests/gtk/ime_server.c $(WAYLAND_TEXT_INPUT_SOURCE) $(WAYLAND_XDG_SHELL_SOURCE) $(BACKGROUND_GTK3_LIBRARY) $(BACKGROUND_WAYLAND_LIBRARY) $(GTK3_LIBS) $(WAYLAND_LIBS) -lX11 -lXfixes -o $@
$(BUILD_DIR)/tests/test_gtk4_background_effect: tests/gtk/test_background_effect.c tests/gtk/ime_server.c tests/gtk/ime_server.h $(GTK_IME_XDG_SERVER_HEADER) $(WAYLAND_TEXT_INPUT_SERVER_HEADER) $(WAYLAND_TEXT_INPUT_SOURCE) $(WAYLAND_XDG_SHELL_SOURCE) $(BACKGROUND_WAYLAND_SERVER_HEADER) $(BACKGROUND_WAYLAND_LIBRARY) $(BACKGROUND_GTK4_LIBRARY) tests/background-effects.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK4_CPPFLAGS) $(WAYLAND_CPPFLAGS) -I$(WAYLAND_PROTOCOL_DIR) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) -DBOXRIG_TEST_BACKGROUND_EFFECT=1 $< tests/gtk/ime_server.c $(WAYLAND_TEXT_INPUT_SOURCE) $(WAYLAND_XDG_SHELL_SOURCE) $(BACKGROUND_GTK4_LIBRARY) $(BACKGROUND_WAYLAND_LIBRARY) $(GTK4_LIBS) $(WAYLAND_LIBS) -o $@

.PHONY: gtk-background-effects
gtk-background-effects: $(BUILD_DIR)/boxrig_term/gtk3/boxrig_term_effects $(BUILD_DIR)/boxrig_term/gtk4/boxrig_term_effects
$(BUILD_DIR)/boxrig_term/gtk3/boxrig_term_effects: $(GTK3_EXAMPLE_SOURCES) $(GTK3_LIBRARY) $(BACKGROUND_GTK3_LIBRARY) $(BACKGROUND_WAYLAND_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/background-effects.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/boxrig_term/gtk3
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) -DBOXRIG_TERM_ENABLE_BACKGROUND_EFFECT=1 $(GTK3_EXAMPLE_SOURCES) $(GTK3_LIBRARY) $(BACKGROUND_GTK3_LIBRARY) $(BACKGROUND_WAYLAND_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) -lX11 -lXfixes -lwayland-client -lutil $(POSIX_URI_LIBS) -o $@
$(BUILD_DIR)/boxrig_term/gtk4/boxrig_term_effects: $(GTK4_EXAMPLE_SOURCES) $(GTK4_LIBRARY) $(BACKGROUND_GTK4_LIBRARY) $(BACKGROUND_WAYLAND_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/background-effects.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/boxrig_term/gtk4
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) -DBOXRIG_TERM_ENABLE_BACKGROUND_EFFECT=1 $(GTK4_EXAMPLE_SOURCES) $(GTK4_LIBRARY) $(BACKGROUND_GTK4_LIBRARY) $(BACKGROUND_WAYLAND_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) -lwayland-client -lutil $(POSIX_URI_LIBS) -o $@

.PHONY: test-gtk3-background-effect-x11
test: test-gtk3-background-effect-x11
test-gtk3-background-effect-x11: $(BUILD_DIR)/tests/test_gtk3_background_effect_x11
	xvfb-run -a env GDK_BACKEND=x11 GDK_SCALE=1 NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<
	xvfb-run -a env GDK_BACKEND=x11 GDK_SCALE=2 NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<
$(BUILD_DIR)/tests/test_gtk3_background_effect_x11: tests/gtk/test_background_effect_x11.c $(BACKGROUND_GTK3_LIBRARY) $(BACKGROUND_WAYLAND_LIBRARY) tests/background-effects.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) -Werror=deprecated-declarations $(SANITIZERS) $< $(BACKGROUND_GTK3_LIBRARY) $(BACKGROUND_WAYLAND_LIBRARY) $(GTK3_LIBS) -lwayland-client -lX11 -lXfixes -o $@

.PHONY: background-effect-drivers
background-effect-drivers: $(BUILD_DIR)/tests/background_effect_scene $(BUILD_DIR)/tests/background_effect_x11 $(BUILD_DIR)/tests/background_effect_gtk3 $(BUILD_DIR)/tests/background_effect_gtk4 $(BUILD_DIR)/tests/background_effect_wayland $(BUILD_DIR)/tests/kwin_background_capture
$(BUILD_DIR)/tests/kwin_background_capture: tests/wayland/kwin_background_capture.c tests/background-effects.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CFLAGS) $(PROJECT_CFLAGS) $< $(shell pkg-config --cflags --libs gio-2.0 gio-unix-2.0) -o $@
$(BUILD_DIR)/tests/background_effect_scene: tests/x11/background_effect_scene.c tests/background-effects.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CFLAGS) $(PROJECT_CFLAGS) $< -lX11 -o $@
$(BUILD_DIR)/tests/background_effect_x11: tests/background_effect_probe.c $(EXAMPLE_SOURCES) $(UI_HEADERS) $(X11_HEADERS) examples/boxrig_term/x11/application_internal.h $(X11_OPENGL_LIBRARY) $(X11_LIBRARY) $(OPENGL_RENDERER_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/background-effects.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) $(XEXT_CPPFLAGS) $(DBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(EXAMPLE_SOURCES) $< $(X11_OPENGL_LIBRARY) $(X11_LIBRARY) $(OPENGL_RENDERER_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) $(XEXT_LIBS) $(DBUS_LIBS) $(OPENGL_RENDERER_LIBS) -lutil $(POSIX_URI_LIBS) -Wl,--wrap=boxrig_x11_terminal_component_set_key_router -o $@
$(BUILD_DIR)/tests/background_effect_gtk3: tests/background_effect_probe.c $(GTK3_EXAMPLE_SOURCES) examples/boxrig_term/gtk3/application_internal.h $(GTK3_LIBRARY) $(BACKGROUND_GTK3_LIBRARY) $(BACKGROUND_WAYLAND_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/background-effects.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) -DBOXRIG_TERM_ENABLE_BACKGROUND_EFFECT=1 -DBOXRIG_PROBE_GTK3=1 $(GTK3_EXAMPLE_SOURCES) $< $(GTK3_LIBRARY) $(BACKGROUND_GTK3_LIBRARY) $(BACKGROUND_WAYLAND_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) -lX11 -lXfixes -lwayland-client -lutil $(POSIX_URI_LIBS) -Wl,--wrap=boxrig_gtk3_terminal_widget_set_key_router -o $@
$(BUILD_DIR)/tests/background_effect_gtk4: tests/background_effect_probe.c $(GTK4_EXAMPLE_SOURCES) examples/boxrig_term/gtk4/application_internal.h $(GTK4_LIBRARY) $(BACKGROUND_GTK4_LIBRARY) $(BACKGROUND_WAYLAND_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/background-effects.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) -DBOXRIG_TERM_ENABLE_BACKGROUND_EFFECT=1 -DBOXRIG_PROBE_GTK4=1 $(GTK4_EXAMPLE_SOURCES) $< $(GTK4_LIBRARY) $(BACKGROUND_GTK4_LIBRARY) $(BACKGROUND_WAYLAND_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) -lwayland-client -lutil $(POSIX_URI_LIBS) -Wl,--wrap=boxrig_gtk4_terminal_widget_set_key_router -o $@
$(BUILD_DIR)/tests/background_effect_wayland: tests/background_effect_probe.c $(WAYLAND_EXAMPLE_SOURCES) examples/boxrig_term/wayland/application_internal.h $(WAYLAND_EXAMPLE_BINARY) tests/background-effects.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) -I$(WAYLAND_PROTOCOL_DIR) $(WAYLAND_CLIENT_CPPFLAGS) $(WAYLAND_EXAMPLE_CURSOR_CPPFLAGS) $(WAYLAND_EXAMPLE_LIBDECOR_CPPFLAGS) $(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_PROBE_WAYLAND=1 $(WAYLAND_EXAMPLE_SOURCES) $< $(WAYLAND_XDG_SHELL_SOURCE) $(WAYLAND_XDG_DECORATION_SOURCE) $(WAYLAND_OPENGL_LIBRARY) $(WAYLAND_LIBRARY) $(NOTIFICATION_LIBRARY) $(OPENGL_RENDERER_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(WAYLAND_EXAMPLE_PRIVATE_ARCHIVE_LDFLAGS) $(WAYLAND_CLIENT_LIBS) $(WAYLAND_EXAMPLE_CURSOR_LIBS) $(WAYLAND_OPENGL_LIBS) $(PANGO_CAIRO_LIBS) $(WAYLAND_EXAMPLE_LIBDECOR_LIBS) -lutil $(POSIX_URI_LIBS) -Wl,--wrap=boxrig_wayland_terminal_component_set_key_router -o $@
