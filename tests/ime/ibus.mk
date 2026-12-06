# Real IBus transport with a deterministic surrounding-text engine.
.PHONY: gtk-surrounding-driver test-gtk-surrounding-driver
gtk-surrounding-driver: $(BUILD_DIR)/tests/surrounding_engine $(BUILD_DIR)/tests/gtk3_surrounding_driver $(BUILD_DIR)/tests/gtk4_surrounding_driver $(BUILD_DIR)/tests/ime_capabilities

$(BUILD_DIR)/tests/ime_capabilities: tests/p2/ime_capabilities.c $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(UI_HEADERS) $(X11_HEADERS) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $$(pkg-config --cflags x11 wayland-client) $< $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) $$(pkg-config --libs wayland-client) -o $@

$(BUILD_DIR)/tests/surrounding_engine: tests/gtk/surrounding_engine.c tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -Wno-pedantic $$(pkg-config --cflags ibus-1.0) $< $$(pkg-config --libs ibus-1.0) -o $@

$(BUILD_DIR)/tests/gtk3_surrounding_driver: tests/gtk/test_surrounding_driver.c $(LIBRARY) $(CORE_HEADERS) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) -Iinclude $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) -Wno-pedantic $(GTK3_CPPFLAGS) $$(pkg-config --cflags ibus-1.0) $< $(LIBRARY) $(GTK3_LIBS) $$(pkg-config --libs ibus-1.0) -o $@

$(BUILD_DIR)/tests/gtk4_surrounding_driver: tests/gtk/test_surrounding_driver.c $(LIBRARY) $(CORE_HEADERS) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) -Iinclude $(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) $(GTK4_CPPFLAGS) $$(pkg-config --cflags ibus-1.0) $< $(LIBRARY) $(GTK4_LIBS) $$(pkg-config --libs ibus-1.0) -o $@

test-gtk-surrounding-driver: gtk-surrounding-driver
	$(XVFB_RUN) -a dbus-run-session -- env GDK_BACKEND=x11 GSK_RENDERER=cairo ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 bash tests/gtk/run_surrounding_driver.sh $(BUILD_DIR)
	$(XVFB_RUN) -a env BOXRIG_TEST_WESTON_BACKEND=x11 bash tests/gtk/run_gl_wayland.sh $(BUILD_DIR)/tests/ime_capabilities wayland

.PHONY: test-editable-context
$(BUILD_DIR)/tests/test_editable_context: tests/test_editable_context.c src/ui/editable.c src/ui/editable_private.h $(UI_HEADERS) $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< src/ui/editable.c $(UI_LIBRARY) $(LIBRARY) -Wl,--wrap=malloc -Wl,--wrap=calloc -lm -o $@

test-editable-context: $(BUILD_DIR)/tests/test_editable_context
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_editable_context

test: test-editable-context

.PHONY: test-editable-edits
$(BUILD_DIR)/tests/test_editable_edits: tests/test_editable_edits.c src/ui/editable.c src/ui/editable_private.h $(UI_HEADERS) $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< src/ui/editable.c $(UI_LIBRARY) $(LIBRARY) -Wl,--wrap=malloc -Wl,--wrap=calloc -lm -o $@

test-editable-edits: $(BUILD_DIR)/tests/test_editable_edits
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_editable_edits

test: test-editable-edits

.PHONY: test-editable-win32
test-editable-win32: $(MINGW_AMD64_INPUT_TEST) $(MINGW_I686_INPUT_TEST) $(P2_WIN32_RECONVERSION_HOST) $(MINGW_I686_RECONVERSION_HOST)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_INPUT_TEST))
	$(WINE_RUN) $(abspath $(MINGW_I686_INPUT_TEST))

.PHONY: test-gtk-editable
$(BUILD_DIR)/tests/gtk3_editable_widget: tests/gtk/test_editable_widget.c tests/editable_fixture.h src/gtk3/input.c src/gtk3/input.h $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_HEADERS) $(UI_HEADERS) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) $(SANITIZERS) -Wl,--wrap=gtk_im_multicontext_new,--wrap=gtk_im_context_set_surrounding,--wrap=boxrig_ui_editable_document_apply_edit $< src/gtk3/input.c $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) -lm -o $@

$(BUILD_DIR)/tests/gtk4_editable_widget: tests/gtk/test_editable_widget.c tests/editable_fixture.h src/gtk4/input.c src/gtk4/input.h $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_HEADERS) $(UI_HEADERS) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) -Wl,--wrap=gtk_im_multicontext_new,--wrap=gtk_im_context_set_surrounding_with_selection,--wrap=gtk_event_controller_focus_new,--wrap=boxrig_ui_editable_document_apply_edit $< src/gtk4/input.c $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) -lm -o $@

test-gtk-editable: $(BUILD_DIR)/tests/gtk3_editable_widget $(BUILD_DIR)/tests/gtk4_editable_widget
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GSK_RENDERER=cairo GTK_IM_MODULE=gtk-im-context-simple NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/gtk3_editable_widget
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GSK_RENDERER=cairo GTK_IM_MODULE=gtk-im-context-simple NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/gtk4_editable_widget

test: test-gtk-editable

.PHONY: test-xim-editable
$(BUILD_DIR)/tests/test_xim_editable: tests/x11/test_xim_editable.c tests/editable_fixture.h src/x11/input.c include/boxrig/x11/input.h $(UI_HEADERS) $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< src/x11/input.c $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) $(DBUS_LIBS) -Wl,--wrap=XOpenIM,--wrap=XCloseIM,--wrap=XGetIMValues,--wrap=XCreateIC,--wrap=XSetICValues,--wrap=XSetICFocus,--wrap=XUnsetICFocus,--wrap=XDestroyIC,--wrap=Xutf8ResetIC,--wrap=XFilterEvent,--wrap=Xutf8LookupString,--wrap=malloc,--wrap=calloc -o $@

# Each case reconnects; keep the isolated server from resetting between clients.
test-xim-editable: $(BUILD_DIR)/tests/test_xim_editable
	$(XVFB_RUN) -a -e /dev/stderr -s '-screen 0 1280x1024x24 -noreset' env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

test: test-xim-editable

.PHONY: test-xim-capabilities
test-xim-capabilities: $(BUILD_DIR)/tests/surrounding_engine $(BUILD_DIR)/tests/ime_capabilities
	$(XVFB_RUN) -a dbus-run-session -- env GDK_BACKEND=x11 BOXRIG_PROBE_XIM_ONLY=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 bash tests/gtk/run_surrounding_driver.sh $(BUILD_DIR) $(BUILD_DIR)/test-results/step25/25-6/xim

.PHONY: gtk-surrounding-widget test-gtk-surrounding-widget
gtk-surrounding-widget: $(BUILD_DIR)/tests/surrounding_engine $(BUILD_DIR)/tests/ime_capabilities $(BUILD_DIR)/tests/gtk3_surrounding_widget $(BUILD_DIR)/tests/gtk4_surrounding_widget

$(BUILD_DIR)/tests/gtk3_surrounding_widget: tests/gtk/test_surrounding_widget.c tests/x11_video.h $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_HEADERS) $(UI_HEADERS) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK3_CPPFLAGS) $$(pkg-config --cflags ibus-1.0) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) $(SANITIZERS) -Wno-pedantic -Wl,--wrap=gtk_im_multicontext_new $< $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) $$(pkg-config --libs ibus-1.0) -lm -o $@

$(BUILD_DIR)/tests/gtk4_surrounding_widget: tests/gtk/test_surrounding_widget.c tests/x11_video.h $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_HEADERS) $(UI_HEADERS) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK4_CPPFLAGS) $$(pkg-config --cflags ibus-1.0) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) -Wl,--wrap=gtk_im_multicontext_new $< $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) $$(pkg-config --libs ibus-1.0) -lm -o $@

test-gtk-surrounding-widget: gtk-surrounding-widget
	$(XVFB_RUN) -a dbus-run-session -- env BOXRIG_PROBE_WIDGET=1 GDK_BACKEND=x11 GSK_RENDERER=cairo ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 bash tests/gtk/run_surrounding_driver.sh $(BUILD_DIR) $(BUILD_DIR)/test-results/step25/25-3-x11
	$(XVFB_RUN) -a env BOXRIG_TEST_WESTON_BACKEND=x11 bash tests/gtk/run_gl_wayland.sh dbus-run-session -- env BOXRIG_PROBE_WIDGET=1 bash tests/gtk/run_surrounding_driver.sh $(BUILD_DIR) $(BUILD_DIR)/test-results/step25/25-3-wayland

.PHONY: test-gtk-ime-video
test-gtk-ime-video: gtk-surrounding-widget
	$(XVFB_RUN) -a dbus-run-session -- env BOXRIG_PROBE_WIDGET=1 BOXRIG_PROBE_VIDEO=1 BOXRIG_PROBE_GTK_VERSIONS=4 BOXRIG_PROBE_RENDERERS=cairo BOXRIG_PROBE_MODES=mozc GDK_BACKEND=x11 GSK_RENDERER=cairo ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 bash tests/gtk/run_surrounding_driver.sh $(BUILD_DIR) $(BUILD_DIR)/test-results/step25/25-3-video

# Unmodified test-only protocol from swaywm/wlroots commit
# 0855cdacb2eeeff35849e2e9c4db0aa996d78d10/protocol/input-method-unstable-v2.xml.
# https://github.com/swaywm/wlroots/blob/0855cdacb2eeeff35849e2e9c4db0aa996d78d10/protocol/input-method-unstable-v2.xml
$(WAYLAND_PROTOCOL_DIR)/input-method-v2-client-protocol.h: tests/wayland/protocols/input-method-unstable-v2.xml tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) client-header $< $@

$(WAYLAND_PROTOCOL_DIR)/input-method-v2-protocol.c: tests/wayland/protocols/input-method-unstable-v2.xml tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) private-code $< $@

$(BUILD_DIR)/tests/wayland_surrounding_compositor: tests/wayland/test_surrounding_compositor.c $(WAYLAND_PROTOCOL_DIR)/input-method-v2-client-protocol.h $(WAYLAND_PROTOCOL_DIR)/input-method-v2-protocol.c $(WAYLAND_XDG_SHELL_HEADER) $(WAYLAND_XDG_SHELL_SOURCE) $(WAYLAND_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) -I$(WAYLAND_PROTOCOL_DIR) $(WAYLAND_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(WAYLAND_PROTOCOL_DIR)/input-method-v2-protocol.c $(WAYLAND_XDG_SHELL_SOURCE) $(WAYLAND_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(WAYLAND_LIBS) $(PANGO_CAIRO_LIBS) -o $@

.PHONY: test-wayland-editable test-wayland-surrounding-compositor
test-wayland-editable: $(WAYLAND_CONTEXT_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 dbus-run-session -- node tests/wayland/run_ibus_context.mjs "$(WAYLAND_CONTEXT_TEST_BINARY)" "$(TEST_FONT_FILE)" "$(BUILD_DIR)/tests/wayland_ibus_engine" "$(BUILD_DIR)/test-results/ime-compat/ibus"

test-wayland-surrounding-compositor: $(BUILD_DIR)/tests/wayland_surrounding_compositor
	$(XVFB_RUN) -a bash tests/wayland/run_surrounding_compositor.sh $(BUILD_DIR)

# The IME fixture uses its own bus, deterministic engine, and panel service.
test test-wayland-editable: $(BUILD_DIR)/tests/wayland_ibus_engine
.PHONY: test-wayland-input
test-wayland-input: $(WAYLAND_CONTEXT_TEST_BINARY) $(BUILD_DIR)/tests/wayland_ibus_engine
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 dbus-run-session -- node tests/wayland/run_ibus_context.mjs "$(WAYLAND_CONTEXT_TEST_BINARY)" "$(TEST_FONT_FILE)" "$(BUILD_DIR)/tests/wayland_ibus_engine" "$(BUILD_DIR)/test-results/ime-compat/ibus"
$(BUILD_DIR)/tests/wayland_ibus_engine: tests/wayland/ibus_engine.c tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -Wno-pedantic $(IBUS_CPPFLAGS) $< $(IBUS_LIBS) -o $@

.PHONY: test-ime-clause
test-ime-clause: $(GTK3_WIDGET_TEST_BINARY) $(GTK4_WIDGET_TEST_BINARY) $(POSIX_EXAMPLE_COMMON_TEST_BINARY)
	$(XVFB_RUN) -a env -u GDK_SCALE GDK_BACKEND=x11 NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 LSAN_OPTIONS=suppressions=$(abspath tests/gtk3/gdk_scale_leaks.supp):print_suppressions=1 UBSAN_OPTIONS=halt_on_error=1 $(GTK3_WIDGET_TEST_BINARY) "$(TEST_FONT_FILE)"
	$(XVFB_RUN) -a env GDK_SCALE=2 GDK_BACKEND=x11 NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(GTK3_WIDGET_TEST_BINARY) "$(TEST_FONT_FILE)"
	$(GTK3_WAYLAND_TEST_RUNNER) "$(WESTON)" "$(GTK3_WIDGET_TEST_BINARY)" "$(TEST_FONT_FILE)"
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GSK_RENDERER=cairo NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(GTK4_WIDGET_TEST_BINARY) "$(TEST_FONT_FILE)"
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GDK_SCALE=2 GSK_RENDERER=cairo NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(GTK4_WIDGET_TEST_BINARY) "$(TEST_FONT_FILE)"
	env $(GTK4_TEST_IM_ENV) $(GTK4_WAYLAND_TEST_RUNNER) "$(WESTON)" "$(GTK4_WIDGET_TEST_BINARY)" "$(TEST_FONT_FILE)"
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(POSIX_EXAMPLE_COMMON_TEST_BINARY)

# Direct IBus uses a private daemon and engine, never the desktop input method.
.PHONY: test-gtk-ibus-direct
$(BUILD_DIR)/tests/test_gtk4_ibus: tests/gtk/test_ibus_widget.c include/boxrig/gtk/input.h $(IME_SOURCES) $(IME_HEADERS) $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK4_CPPFLAGS) $(IBUS_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) $< $(IME_SOURCES) $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) $(IBUS_LIBS) $(SANITIZERS) -Wl,--wrap=gtk_im_multicontext_new,--wrap=gtk_event_controller_key_new,--wrap=gtk_event_controller_focus_new -o $@

$(BUILD_DIR)/tests/test_gtk3_ibus: tests/gtk/test_ibus_widget.c include/boxrig/gtk/input.h $(IME_SOURCES) $(IME_HEADERS) $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK3_CPPFLAGS) $(IBUS_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) $(SANITIZERS) -DBOXRIG_TEST_GTK3=1 $< $(IME_SOURCES) $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) $(IBUS_LIBS) $(SANITIZERS) -o $@

test-gtk-ibus-direct: $(BUILD_DIR)/tests/test_gtk3_ibus $(BUILD_DIR)/tests/test_gtk4_ibus $(BUILD_DIR)/tests/wayland_ibus_engine
	@for gtk in 3 4; do for scale in 1 2; do for renderer in cairo opengl; do \
		$(XVFB_RUN) -a env BOXRIG_TEST_WESTON_BACKEND=x11 GDK_SCALE=$$scale BOXRIG_TEST_DELAY_ESCAPE_RELEASE=1 BOXRIG_TEST_IBUS_WAYLAND=1 GIO_USE_VFS=local GTK_A11Y=none dbus-run-session --config-file=tests/ime/session.conf -- bash tests/gtk/run_gl_wayland.sh node tests/wayland/run_ibus_context.mjs "$(BUILD_DIR)/tests/test_gtk$${gtk}_ibus" "$(TEST_FONT_FILE)" "$(BUILD_DIR)/tests/wayland_ibus_engine" "$(BUILD_DIR)/test-results/gtk$${gtk}-ibus/$$scale-$$renderer" $$renderer || exit $$?; \
	done; done; done

.PHONY: test-gtk-ibus-auto
test-gtk-ibus-auto: $(BUILD_DIR)/tests/test_gtk3_ibus $(BUILD_DIR)/tests/test_gtk4_ibus $(BUILD_DIR)/tests/wayland_ibus_engine
	@for gtk in 3 4; do \
		$(XVFB_RUN) -a env BOXRIG_TEST_WESTON_BACKEND=x11 GDK_SCALE=1 BOXRIG_TEST_IBUS_WAYLAND=1 GIO_USE_VFS=local GTK_A11Y=none dbus-run-session --config-file=tests/ime/session.conf -- bash tests/gtk/run_gl_wayland.sh node tests/wayland/run_ibus_context.mjs "$(BUILD_DIR)/tests/test_gtk$${gtk}_ibus" "$(TEST_FONT_FILE)" "$(BUILD_DIR)/tests/wayland_ibus_engine" "$(BUILD_DIR)/test-results/gtk$${gtk}-ibus/auto" cairo auto || exit $$?; \
	done

.PHONY: test-gtk-ime-startup
test-gtk-ime-startup: $(POSIX_EXAMPLE_COMMON_TEST_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(BUILD_DIR)/tests/wayland_ibus_engine
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(POSIX_EXAMPLE_COMMON_TEST_BINARY)
	xvfb-run -a env GDK_BACKEND=x11 GTK_USE_PORTAL=0 dbus-run-session -- node tests/wayland/run_ibus_context.mjs "$(shell command -v node)" tests/gtk/test_sample_ime.mjs "$(BUILD_DIR)/tests/wayland_ibus_engine" "$(BUILD_DIR)/test-results/gtk-ime-startup" "$(GTK3_EXAMPLE_BINARY)" "$(GTK4_EXAMPLE_BINARY)"

# A private compositor drives the real loaded GTK library through text-input-v3.
GTK_IME_XDG_SERVER_HEADER := $(WAYLAND_PROTOCOL_DIR)/xdg-shell-server-protocol.h
$(GTK_IME_XDG_SERVER_HEADER): $(WAYLAND_XDG_SHELL_XML) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) server-header $< $@

$(BUILD_DIR)/tests/test_gtk3_ime_protocol: tests/gtk/test_ime_protocol.c tests/gtk/ime_server.c tests/gtk/ime_server.h $(GTK_IME_XDG_SERVER_HEADER) $(WAYLAND_TEXT_INPUT_SERVER_HEADER) $(WAYLAND_TEXT_INPUT_SOURCE) $(WAYLAND_XDG_SHELL_SOURCE) $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK3_CPPFLAGS) $(WAYLAND_CPPFLAGS) -I$(WAYLAND_PROTOCOL_DIR) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) $(SANITIZERS) -DBOXRIG_TEST_GTK3=1 $< tests/gtk/ime_server.c $(WAYLAND_TEXT_INPUT_SOURCE) $(WAYLAND_XDG_SHELL_SOURCE) $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) $(WAYLAND_LIBS) $(SANITIZERS) -o $@

$(BUILD_DIR)/tests/test_gtk4_ime_protocol: tests/gtk/test_ime_protocol.c tests/gtk/ime_server.c tests/gtk/ime_server.h $(GTK_IME_XDG_SERVER_HEADER) $(WAYLAND_TEXT_INPUT_SERVER_HEADER) $(WAYLAND_TEXT_INPUT_SOURCE) $(WAYLAND_XDG_SHELL_SOURCE) $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK4_CPPFLAGS) $(WAYLAND_CPPFLAGS) -I$(WAYLAND_PROTOCOL_DIR) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) $< tests/gtk/ime_server.c $(WAYLAND_TEXT_INPUT_SOURCE) $(WAYLAND_XDG_SHELL_SOURCE) $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) $(WAYLAND_LIBS) $(SANITIZERS) -o $@

.PHONY: test-gtk-ime-routing
test-gtk-ime-routing: $(BUILD_DIR)/tests/test_gtk3_ime_protocol $(BUILD_DIR)/tests/test_gtk4_ime_protocol $(BUILD_DIR)/tests/wayland_ibus_engine
	node tests/gtk/run_ime_protocol.mjs "$(BUILD_DIR)/tests/test_gtk3_ime_protocol" "$(BUILD_DIR)/tests/test_gtk4_ime_protocol" "$(TEST_FONT_FILE)" "$(BUILD_DIR)/tests/wayland_ibus_engine" "$(BUILD_DIR)/test-results/gtk-ime-routing"

# X11 uses GTK IBus, including AUTO without GTK_IM_MODULE.

$(BUILD_DIR)/tests/test_ibus_candidates: tests/wayland/test_ibus_candidates.c $(IME_SOURCES) $(IME_HEADERS) $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(POSIX_CPPFLAGS) $(IBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(IME_SOURCES) $(UI_LIBRARY) $(LIBRARY) $(IBUS_LIBS) $(SANITIZERS) -Wl,--wrap=ibus_input_context_new_async_finish -o $@

.PHONY: test-ibus-candidates
test-ibus-candidates: $(BUILD_DIR)/tests/test_ibus_candidates $(BUILD_DIR)/tests/wayland_ibus_engine
	env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 dbus-run-session -- node tests/wayland/run_ibus_context.mjs "$(BUILD_DIR)/tests/test_ibus_candidates" "$(TEST_FONT_FILE)" "$(BUILD_DIR)/tests/wayland_ibus_engine" "$(BUILD_DIR)/test-results/ibus-candidates"

$(BUILD_DIR)/tests/test_gtk3_ime_x11: tests/gtk/test_ibus_widget.c $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK3_CPPFLAGS) $(shell pkg-config --cflags xtst x11) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) $(SANITIZERS) -DBOXRIG_TEST_GTK3=1 -DBOXRIG_TEST_IME_X11=1 $< $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) $(shell pkg-config --libs xtst x11) $(SANITIZERS) -o $@

$(BUILD_DIR)/tests/test_gtk4_ime_x11: tests/gtk/test_ibus_widget.c $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK4_CPPFLAGS) $(shell pkg-config --cflags xtst x11) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) -DBOXRIG_TEST_IME_X11=1 $< $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) $(shell pkg-config --libs xtst x11) $(SANITIZERS) -Wl,--wrap=gtk_im_multicontext_new,--wrap=gtk_event_controller_key_new,--wrap=gtk_event_controller_focus_new -o $@

.PHONY: test-gtk-ime-x11
test-gtk-ime-x11: $(BUILD_DIR)/tests/test_gtk3_ime_x11 $(BUILD_DIR)/tests/test_gtk4_ime_x11 $(BUILD_DIR)/tests/wayland_ibus_engine
	@for gtk in 4 3; do for scale in 1 2; do for renderer in cairo opengl; do \
		for module in auto ibus direct; do \
			xvfb-run -a -s '-screen 0 1600x1200x24' env GDK_BACKEND=x11 GDK_SCALE=$$scale GDK_DEBUG=gl-prefer-gl GSK_RENDERER=cairo GTK_USE_PORTAL=0 GTK_A11Y=none LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 dbus-run-session -- node tests/wayland/run_ibus_context.mjs "$(BUILD_DIR)/tests/test_gtk$${gtk}_ime_x11" "$(TEST_FONT_FILE)" "$(BUILD_DIR)/tests/wayland_ibus_engine" "$(BUILD_DIR)/test-results/gtk$${gtk}-ibus/x11-$$scale-$$renderer-$$module" "$$renderer" "$$module" || exit $$?; \
		done; \
	done; done; done

# Client candidates are rendered inside the terminal viewport.
$(BUILD_DIR)/tests/test_gtk3_candidates: tests/gtk/test_gtk3_candidates.c $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) $(SANITIZERS) $< $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) $(SANITIZERS) -o $@

.PHONY: test-gtk3-candidates
test-gtk3-candidates: $(BUILD_DIR)/tests/test_gtk3_candidates $(BUILD_DIR)/tests/wayland_ibus_engine
	xvfb-run -a env GDK_BACKEND=x11 GDK_SCALE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 dbus-run-session -- node tests/wayland/run_ibus_context.mjs "$(BUILD_DIR)/tests/test_gtk3_candidates" "$(TEST_FONT_FILE)" "$(BUILD_DIR)/tests/wayland_ibus_engine" "$(BUILD_DIR)/test-results/gtk3-candidates" "$(BUILD_DIR)/test-results/gtk3-candidates"

$(BUILD_DIR)/tests/test_ui_candidates: tests/test_ui_candidates.c src/ui/candidates_private.h $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) $(SANITIZERS) -o $@

.PHONY: test-ui-candidates
test-ui-candidates: $(BUILD_DIR)/tests/test_ui_candidates
	env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_pangocairo_candidates: tests/pangocairo/test_candidates.c $(PANGO_CANDIDATE_OBJECT) $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(PANGO_CANDIDATE_OBJECT) $(UI_LIBRARY) $(LIBRARY) $(PANGO_CAIRO_LIBS) $(SANITIZERS) -o $@

.PHONY: test-pangocairo-candidates
test-pangocairo-candidates: $(BUILD_DIR)/tests/test_pangocairo_candidates
	mkdir -p $(BUILD_DIR)/test-results/pangocairo-candidates
	env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $< $(BUILD_DIR)/test-results/pangocairo-candidates/bounded.png

test: test-ui-candidates test-pangocairo-candidates

$(BUILD_DIR)/tests/test_opengl_candidates: tests/test_opengl_candidates.c tests/opengl_host.c tests/opengl_host.h $(OPENGL_RENDERER_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc -Itests $(POSIX_CPPFLAGS) $(OPENGL_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< tests/opengl_host.c $(OPENGL_RENDERER_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(OPENGL_RENDERER_LIBS) -o $@

.PHONY: test-opengl-candidates
test-opengl-candidates: $(BUILD_DIR)/tests/test_opengl_candidates
	env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_gtk4_candidates: tests/gtk/test_gtk4_candidates.c $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/ime/ibus.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) $< $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) $(SANITIZERS) -Wl,--wrap=gtk_event_controller_key_new,--wrap=gtk_event_controller_focus_new,--wrap=gtk_gesture_click_new,--wrap=gtk_event_controller_motion_new,--wrap=gtk_event_controller_scroll_new -o $@

.PHONY: test-gtk4-candidates
test-gtk4-candidates: $(BUILD_DIR)/tests/test_gtk4_candidates $(BUILD_DIR)/tests/wayland_ibus_engine
	xvfb-run -a env BOXRIG_TEST_WESTON_BACKEND=x11 BOXRIG_TEST_IBUS_WAYLAND=1 GDK_SCALE=1 GTK_USE_PORTAL=0 GTK_A11Y=none dbus-run-session -- bash tests/gtk/run_gl_wayland.sh node tests/wayland/run_ibus_context.mjs "$(BUILD_DIR)/tests/test_gtk4_candidates" "$(TEST_FONT_FILE)" "$(BUILD_DIR)/tests/wayland_ibus_engine" "$(BUILD_DIR)/test-results/gtk4-candidates" "$(BUILD_DIR)/test-results/gtk4-candidates"

.PHONY: test-wayland-candidates-startup
test-wayland-candidates-startup: $(WAYLAND_EXAMPLE_BINARY) $(BUILD_DIR)/tests/wayland_ibus_engine
	$(XVFB_RUN) -a env BOXRIG_TEST_WESTON_BACKEND=x11 BOXRIG_TEST_IBUS_WAYLAND=1 GIO_USE_VFS=local GTK_A11Y=none dbus-run-session --config-file=tests/ime/session.conf -- bash tests/gtk/run_gl_wayland.sh node tests/wayland/run_ibus_context.mjs "$(shell command -v node)" tests/wayland/test_sample_candidates.mjs "$(BUILD_DIR)/tests/wayland_ibus_engine" "$(BUILD_DIR)/test-results/wayland-candidates-startup" "$(WAYLAND_EXAMPLE_BINARY)"
