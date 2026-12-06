POSIX_URI_TEST_OBJECT := $(BUILD_DIR)/tests/uri_launcher.o

.PHONY: test-example-link-required
test-example-link-required: $(EXAMPLE_TEXT_POLICY_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

.PHONY: test-native-links
test: test-native-links
$(BUILD_DIR)/tests/link_cursor_probe: tests/x11/link_cursor_probe.c tests/links.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CFLAGS) $(PROJECT_CFLAGS) $< $(shell pkg-config --cflags --libs x11 xfixes xcursor) -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/link_cursor_probe.exe: tests/win32/link_cursor_probe.c tests/links.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CFLAGS) $(PROJECT_CFLAGS) $(MINGW_WIN32_CPPFLAGS) $< -luser32 -o $@

test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/link_cursor_probe.exe

$(MINGW_I686_BUILD_DIR)/tests/link_cursor_probe.exe: tests/win32/link_cursor_probe.c tests/links.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CFLAGS) $(PROJECT_CFLAGS) $(MINGW_WIN32_CPPFLAGS) $< -luser32 -o $@

test-p2-win32: $(MINGW_I686_BUILD_DIR)/tests/link_cursor_probe.exe

test-native-links: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=1 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 node tests/run_native_link_policy.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/x11-enabled x11
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=1 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_link_policy.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/x11-opengl-enabled opengl
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=1 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=x11 node tests/run_native_link_policy.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/gtk3-x11-enabled
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=1 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=x11 $(GTK4_TEST_IM_ENV) GSK_RENDERER=cairo node tests/run_native_link_policy.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/gtk4-x11-enabled
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=1 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=wayland BOXRIG_TEST_LINK_WAYLAND=1 node tests/run_native_link_policy.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/gtk3-wayland-enabled
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=1 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=wayland $(GTK4_TEST_IM_ENV) GSK_RENDERER=cairo BOXRIG_TEST_LINK_WAYLAND=1 node tests/run_native_link_policy.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/gtk4-wayland-enabled
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=1 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 BOXRIG_TEST_LINK_WAYLAND=1 node tests/run_native_link_policy.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/wayland-enabled wayland
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=1 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 BOXRIG_TEST_LINK_WAYLAND=1 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_link_policy.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/wayland-opengl-enabled opengl
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=0 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 node tests/run_native_link_policy.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/x11-disabled x11
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=0 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_link_policy.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/x11-opengl-disabled opengl
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=0 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=x11 node tests/run_native_link_policy.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/gtk3-x11-disabled
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=0 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=x11 $(GTK4_TEST_IM_ENV) GSK_RENDERER=cairo node tests/run_native_link_policy.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/gtk4-x11-disabled
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=0 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=wayland BOXRIG_TEST_LINK_WAYLAND=1 node tests/run_native_link_policy.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/gtk3-wayland-disabled
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=0 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=wayland $(GTK4_TEST_IM_ENV) GSK_RENDERER=cairo BOXRIG_TEST_LINK_WAYLAND=1 node tests/run_native_link_policy.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/gtk4-wayland-disabled
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=0 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 BOXRIG_TEST_LINK_WAYLAND=1 node tests/run_native_link_policy.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/wayland-disabled wayland
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_AUTO_URLS=0 XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 BOXRIG_TEST_LINK_WAYLAND=1 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_link_policy.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-link-pointer/wayland-opengl-disabled opengl

$(POSIX_URI_TEST_OBJECT): $(POSIX_URI_SOURCE) $(POSIX_URI_HEADERS) deps/cardio/include/cardio.h tests/links.mk $(TEST_CONFIG_FILES)
	@mkdir -p $(@D)
	$(CXX) $(CPPFLAGS) $(POSIX_URI_CPPFLAGS) -Ideps/cardio/include -DCARDIO_WITH_GLIB=1 -DCARDIO_WITH_GIO=1 $(CFLAGS) -std=c++20 $(WARNINGS) $(SANITIZERS) -c $< -o $@

$(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(WAYLAND_NO_LIBDECOR_TEST_BINARY): examples/boxrig_term/common/link_gesture.h $(POSIX_URI_HEADERS)

$(BUILD_DIR)/tests/test_example_link_gesture: tests/test_example_link_gesture.c examples/boxrig_term/common/link_gesture.c examples/boxrig_term/common/link_gesture.h examples/boxrig_term/common/text_policy.c examples/boxrig_term/common/mouse_policy.c $(UI_LIBRARY) $(LIBRARY) tests/links.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Iexamples/boxrig_term/common $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_example_link_gesture.c examples/boxrig_term/common/link_gesture.c examples/boxrig_term/common/text_policy.c examples/boxrig_term/common/mouse_policy.c $(UI_LIBRARY) $(LIBRARY) -lm -o $@

$(BUILD_DIR)/tests/test_uri_launcher.o: tests/test_uri_launcher.c $(POSIX_URI_HEADERS) tests/links.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(POSIX_URI_CPPFLAGS) -Iexamples/boxrig_term/posix $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) -c $< -o $@

$(BUILD_DIR)/tests/test_uri_launcher: $(BUILD_DIR)/tests/test_uri_launcher.o $(POSIX_URI_TEST_OBJECT) tests/links.mk $(TEST_CONFIG_FILES)
	$(CXX) $(CFLAGS) $(SANITIZERS) $(filter-out %.mk,$^) $(POSIX_URI_LIBS) -o $@

$(BUILD_DIR)/tests/uri_open_peer: tests/uri_open_peer.c tests/links.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_uri_launcher.exe: tests/win32/test_uri_launcher.c examples/boxrig_term/win32/uri_launcher.c examples/boxrig_term/win32/uri_launcher.h tests/links.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -mnop-fun-dllimport tests/win32/test_uri_launcher.c examples/boxrig_term/win32/uri_launcher.c -lole32 -lshell32 -Wl,--wrap=CoInitializeEx -Wl,--wrap=CoUninitialize -Wl,--wrap=ShellExecuteExW -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_uri_launcher.exe: tests/win32/test_uri_launcher.c examples/boxrig_term/win32/uri_launcher.c examples/boxrig_term/win32/uri_launcher.h tests/links.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -mnop-fun-dllimport tests/win32/test_uri_launcher.c examples/boxrig_term/win32/uri_launcher.c -lole32 -lshell32 -Wl,--wrap=CoInitializeEx@8 -Wl,--wrap=CoUninitialize@0 -Wl,--wrap=ShellExecuteExW@4 -o $@

$(BUILD_DIR)/tests/frontend_link_probes/win32/amd64/boxrig_term.exe: $(MINGW_AMD64_EXAMPLE) $(WIN32_EXAMPLE_SOURCES) tests/win32/link_open_probe.c tests/links.mk $(TEST_CONFIG_FILES)
	@mkdir -p $(@D)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(WIN32_TERM_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -mnop-fun-dllimport $(WIN32_EXAMPLE_SOURCES) tests/win32/link_open_probe.c $(MINGW_AMD64_EXAMPLE_RESOURCE) $(WIN32_TERM_AMD64_RENDERER_LIBRARIES) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) $(WIN32_TERM_RENDERER_LIBS) -ladvapi32 -lcomctl32 -Wl,--wrap=ShellExecuteExW -Wl,--wrap=DefSubclassProc -o $@

$(BUILD_DIR)/tests/frontend_link_probes/win32/i686/boxrig_term.exe: $(MINGW_I686_EXAMPLE) $(WIN32_EXAMPLE_SOURCES) tests/win32/link_open_probe.c tests/links.mk $(TEST_CONFIG_FILES)
	@mkdir -p $(@D)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(WIN32_TERM_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -mnop-fun-dllimport $(WIN32_EXAMPLE_SOURCES) tests/win32/link_open_probe.c $(MINGW_I686_EXAMPLE_RESOURCE) $(WIN32_TERM_I686_RENDERER_LIBRARIES) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) $(WIN32_TERM_RENDERER_LIBS) -ladvapi32 -lcomctl32 -Wl,--wrap=ShellExecuteExW@4 -Wl,--wrap=DefSubclassProc@16 -o $@

.PHONY: test-link-activation test-native-link-activation
test: test-link-activation test-native-link-activation
test-p2-win32: $(BUILD_DIR)/tests/frontend_link_probes/win32/amd64/boxrig_term.exe $(BUILD_DIR)/tests/frontend_link_probes/win32/i686/boxrig_term.exe

test-link-activation: $(BUILD_DIR)/tests/test_example_link_gesture $(BUILD_DIR)/tests/test_uri_launcher $(BUILD_DIR)/tests/uri_open_peer $(MINGW_AMD64_BUILD_DIR)/tests/test_uri_launcher.exe $(MINGW_I686_BUILD_DIR)/tests/test_uri_launcher.exe
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_example_link_gesture
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_uri_launcher $(abspath $(BUILD_DIR)/tests/uri_open_peer)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_uri_launcher $(abspath $(BUILD_DIR)/tests/uri_open_peer) --glib
	$(XVFB_RUN) -a env WINEPREFIX=$(WINE_PREFIX) WINEDEBUG=-all $(WINE) $(MINGW_AMD64_BUILD_DIR)/tests/test_uri_launcher.exe
	$(XVFB_RUN) -a env WINEPREFIX=$(WINE_PREFIX) WINEDEBUG=-all $(WINE) $(MINGW_I686_BUILD_DIR)/tests/test_uri_launcher.exe

test-native-link-activation: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' node tests/run_native_link_activation.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(BUILD_DIR)/test-results/step23-link-activation/x11 x11
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_link_activation.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(BUILD_DIR)/test-results/step23-link-activation/x11-opengl opengl
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=x11 node tests/run_native_link_activation.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(BUILD_DIR)/test-results/step23-link-activation/gtk3-x11
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=x11 $(GTK4_TEST_IM_ENV) GSK_RENDERER=cairo node tests/run_native_link_activation.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(BUILD_DIR)/test-results/step23-link-activation/gtk4-x11
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=wayland BOXRIG_TEST_LINK_WAYLAND=1 node tests/run_native_link_activation.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(BUILD_DIR)/test-results/step23-link-activation/gtk3-wayland
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=wayland $(GTK4_TEST_IM_ENV) GSK_RENDERER=cairo BOXRIG_TEST_LINK_WAYLAND=1 node tests/run_native_link_activation.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(BUILD_DIR)/test-results/step23-link-activation/gtk4-wayland
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_LINK_WAYLAND=1 node tests/run_native_link_activation.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(BUILD_DIR)/test-results/step23-link-activation/wayland wayland
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_LINK_WAYLAND=1 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_link_activation.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(BUILD_DIR)/test-results/step23-link-activation/wayland-opengl opengl
