UI_PLATFORM_FIXTURE_TEST_BINARY := $(BUILD_DIR)/tests/test_ui_platform_fixture
PANGO_CAIRO_FIXTURE_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_pango_cairo_fixture
FRONTEND_COMPONENT_FIXTURE_SOURCES := tests/frontend_component_fixture.c
FRONTEND_CONFORMANCE_MATRIX := tests/frontend_conformance_matrix.def
FRONTEND_PUBLIC_CONTRACTS := tests/frontend_public_contracts.def
# Enumerate nested public headers on every invocation, including new directories.
frontend_public_headers = $(wildcard $(1)/*.h) $(foreach directory,$(wildcard $(1)/*/),$(call frontend_public_headers,$(patsubst %/,%,$(directory))))
FRONTEND_PUBLIC_HEADERS := $(call frontend_public_headers,include/boxrig)
FRONTEND_COMPONENT_FIXTURE_HEADER := tests/frontend_component_fixture.h \
	tests/external_scrollbar_example.h $(wildcard examples/*/external_scrollbar.h) \
	tests/frontend_conformance_cases.h $(FRONTEND_CONFORMANCE_MATRIX)
FRONTEND_CONFORMANCE_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_frontend_conformance
FRONTEND_SAMPLE_SCENARIO_SOURCE := tests/frontend_sample_scenario.c
FRONTEND_SAMPLE_SCENARIO_HEADER := tests/frontend_sample_scenario.h
FRONTEND_SAMPLE_SCENARIO_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_frontend_sample_scenario
FRONTEND_SAMPLE_X11_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_frontend_sample_x11

X11_COMPONENT_FIXTURE_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_x11_component_fixture
X11_OPENGL_COMPONENT_FIXTURE_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_x11_opengl_component_fixture
X11_OPENGL_COMPONENT_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_x11_opengl_component
GTK4_WIDGET_TEST_BINARY := $(BUILD_DIR)/tests/test_gtk4_widget
GTK3_WIDGET_TEST_BINARY := $(BUILD_DIR)/tests/test_gtk3_widget
GTK4_SAMPLE_TEST_BINARY := $(BUILD_DIR)/tests/test_gtk4_sample
GTK3_SAMPLE_TEST_BINARY := $(BUILD_DIR)/tests/test_gtk3_sample
GTK4_WAYLAND_TEST_RUNNER := tests/gtk4/run_wayland_test.sh
GTK3_WAYLAND_TEST_RUNNER := tests/gtk3/run_wayland_test.sh
GTK3_WAYLAND_SAMPLE_TEST_RUNNER := tests/gtk3/run_wayland_sample_test.sh
GTK3_WAYLAND_SAMPLE_CHILD_SOURCE := tests/gtk3/wayland_sample_child.c
GTK3_WAYLAND_SAMPLE_CHILD_BINARY := \
	$(BUILD_DIR)/tests/gtk3_wayland_sample_child
GTK3_CLIPBOARD_PEER_SOURCE := tests/gtk3/clipboard_peer.c
GTK3_CLIPBOARD_PEER_BINARY := $(BUILD_DIR)/tests/gtk3_clipboard_peer

WAYLAND_CONTEXT_TEST_BINARY := $(BUILD_DIR)/tests/test_wayland_context
WAYLAND_WESTON_TEST_SOURCE := tests/wayland/test_wayland_weston.c
WAYLAND_WESTON_TEST_BINARY := $(BUILD_DIR)/tests/test_wayland_weston
WAYLAND_OPENGL_WESTON_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_wayland_opengl_weston
WAYLAND_WESTON_TEST_RUNNER := tests/wayland/run_weston_test.sh
WAYLAND_SAMPLE_TEST_RUNNER := tests/wayland/run_sample_test.sh
WAYLAND_INTERACTIVE_SAMPLE_TEST_RUNNER := \
	tests/wayland/run_interactive_sample_test.sh
WAYLAND_FRONTEND_SAMPLE_TEST_RUNNER := \
	tests/wayland/run_frontend_sample_scenario.sh
WAYLAND_X11_PIXEL_PROBE_SOURCE := tests/wayland/x11_pixel_probe.c
WAYLAND_X11_PIXEL_PROBE_BINARY := $(BUILD_DIR)/tests/wayland_x11_pixel_probe
WAYLAND_SAMPLE_BUILD_TEST_RUNNER := tests/wayland/test_sample_build.sh
WAYLAND_NO_LIBDECOR_TEST_BINARY := \
	$(BUILD_DIR)/tests/boxrig_term_wayland_no_libdecor
WAYLAND_ROOT_POLICY_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_wayland_root_backing_policy
WAYLAND_SHORTCUT_POLICY_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_wayland_shortcut_policy
WAYLAND_DECORATION_POLICY_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_wayland_decoration_policy

X11_TEST_BINARY := $(BUILD_DIR)/tests/test_x11_renderer
X11_HOST_TEST_BINARY := $(BUILD_DIR)/tests/test_x11_host_adapter
X11_NOTIFICATION_TEST_BINARY := $(BUILD_DIR)/tests/test_x11_notifications
X11_INPUT_TEST_BINARY := $(BUILD_DIR)/tests/test_x11_input_adapter
X11_EVENT_WAIT_TEST_BINARY := $(BUILD_DIR)/tests/test_x11_event_wait
X11_TRANSPARENCY_TEST_BINARY := $(BUILD_DIR)/tests/test_x11_transparency
X11_COMPOSITOR_TEST_BINARY := $(BUILD_DIR)/tests/test_x11_compositor
X11_COMPONENT_TEST_BINARY := $(BUILD_DIR)/tests/test_x11_component
X11_SAMPLE_TEST_BINARY := $(BUILD_DIR)/tests/test_x11_sample
X11_FAKE_NOTIFICATION_SERVICE := $(BUILD_DIR)/tests/fake_notification_service

$(FRONTEND_CONFORMANCE_TEST_BINARY): tests/test_frontend_conformance.c \
		$(FRONTEND_CONFORMANCE_MATRIX) $(FRONTEND_COMPONENT_FIXTURE_HEADER) \
		$(FRONTEND_SAMPLE_SCENARIO_HEADER) $(FRONTEND_PUBLIC_CONTRACTS) \
		$(FRONTEND_PUBLIC_HEADERS) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | \
		$(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/test_frontend_conformance.c $(SANITIZERS) -o $@

$(FRONTEND_SAMPLE_SCENARIO_TEST_BINARY): \
		tests/test_frontend_sample_scenario.c \
		$(FRONTEND_SAMPLE_SCENARIO_SOURCE) \
		$(FRONTEND_SAMPLE_SCENARIO_HEADER) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/test_frontend_sample_scenario.c \
		$(FRONTEND_SAMPLE_SCENARIO_SOURCE) $(SANITIZERS) -o $@

$(FRONTEND_SAMPLE_X11_TEST_BINARY): \
		tests/x11_video.h \
		tests/x11/test_frontend_sample_scenario.c \
		$(FRONTEND_SAMPLE_SCENARIO_HEADER) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) \
		$(XTEST_CPPFLAGS) $(XEXT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) \
		tests/x11/test_frontend_sample_scenario.c \
		$(X11_LIBS) $(XTEST_LIBS) $(XEXT_LIBS) $(SANITIZERS) -o $@

$(UI_PLATFORM_FIXTURE_TEST_BINARY): tests/test_ui_platform_fixture.c \
		src/ui/renderer_lifecycle.h src/x11/renderer_private.h src/pangocairo/glyph_fit.h src/ui/glyph_fit.h \
		$(X11_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) \
		$(LIBRARY) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc $(POSIX_CPPFLAGS) \
		$(X11_CPPFLAGS) $(DBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) -DBOXRIG_TEST_FRONTEND_X11 $< \
		$(X11_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) \
		$(LIBRARY) \
		$(X11_LIBS) $(DBUS_LIBS) -lutil $(SANITIZERS) -o $@

$(PANGO_CAIRO_FIXTURE_TEST_BINARY): tests/test_ui_platform_fixture.c \
		src/ui/view_private.h src/ui/color_private.h \
		src/pangocairo/renderer.c $(PANGO_CANDIDATE_OBJECT) src/pangocairo/renderer.h \
		src/pangocairo/renderer_private.h src/pangocairo/glyph_fit.h src/ui/glyph_fit.h src/ui/renderer_lifecycle.h \
		$(UI_LIBRARY) $(LIBRARY) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc $(POSIX_CPPFLAGS) \
		$(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) \
		-DBOXRIG_TEST_FRONTEND_PANGO_CAIRO -DBOXRIG_TEST_ROW_READS $< \
		src/pangocairo/renderer.c $(PANGO_CANDIDATE_OBJECT) $(UI_LIBRARY) $(LIBRARY) \
		-Wl,--wrap=boxrig_terminal_get_cell -Wl,--wrap=boxrig_ui_color_resolve_cell \
		$(PANGO_CAIRO_LIBS) $(SANITIZERS) -o $@

$(X11_COMPONENT_FIXTURE_TEST_BINARY): \
		tests/x11/test_x11_component_fixture.c \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(FRONTEND_COMPONENT_FIXTURE_HEADER) $(X11_LIBRARY) $(UI_LIBRARY) \
		$(LIBRARY) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(X11_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) \
		tests/x11/test_x11_component_fixture.c \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) \
		$(DBUS_LIBS) $(SANITIZERS) -o $@

$(X11_OPENGL_COMPONENT_FIXTURE_TEST_BINARY): \
		tests/x11/test_x11_component_fixture.c \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(FRONTEND_COMPONENT_FIXTURE_HEADER) \
		$(X11_OPENGL_LIBRARY) $(X11_LIBRARY) $(OPENGL_RENDERER_LIBRARY) \
		$(UI_LIBRARY) $(LIBRARY) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | \
		$(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) -DBOXRIG_TEST_X11_OPENGL=1 -Isrc \
		$(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) \
		$(OPENGL_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) \
		tests/x11/test_x11_component_fixture.c \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(X11_OPENGL_LIBRARY) $(X11_LIBRARY) $(OPENGL_RENDERER_LIBRARY) \
		$(UI_LIBRARY) $(LIBRARY) \
		$(X11_LIBS) $(DBUS_LIBS) $(OPENGL_RENDERER_LIBS) \
		$(SANITIZERS) -o $@

$(X11_OPENGL_COMPONENT_TEST_BINARY): \
		tests/x11/test_x11_opengl_component.c \
		$(X11_OPENGL_LIBRARY) $(X11_LIBRARY) $(OPENGL_RENDERER_LIBRARY) \
		$(UI_LIBRARY) $(LIBRARY) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) -Isrc $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(X11_CPPFLAGS) $(OPENGL_RENDERER_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) $(SANITIZERS) $< \
		$(X11_OPENGL_LIBRARY) $(X11_LIBRARY) $(OPENGL_RENDERER_LIBRARY) \
		$(UI_LIBRARY) $(LIBRARY) \
		$(X11_LIBS) $(DBUS_LIBS) $(OPENGL_RENDERER_LIBS) \
		-Wl,--wrap=eglCreateContext -Wl,--wrap=eglMakeCurrent \
		-Wl,--wrap=eglCreateWindowSurface -Wl,--wrap=eglDestroySurface \
		-Wl,--wrap=eglQuerySurface \
		-Wl,--wrap=eglSwapBuffers -Wl,--wrap=eglGetError \
		-Wl,--wrap=eglGetConfigAttrib -Wl,--wrap=eglGetProcAddress \
		-Wl,--wrap=FcConfigParseAndLoad \
		$(SANITIZERS) -o $@

$(GTK4_WIDGET_TEST_BINARY): tests/gtk4/test_gtk4_widget.c \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(FRONTEND_COMPONENT_FIXTURE_HEADER) $(GTK4_LIBRARY) $(UI_LIBRARY) \
		$(LIBRARY) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(GTK4_CPPFLAGS) $(X11_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) \
		tests/gtk4/test_gtk4_widget.c $(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) $(X11_LIBS) \
		$(SANITIZERS) \
		-Wl,--wrap=gtk_event_controller_get_current_event_state \
		-Wl,--wrap=gtk_im_context_set_cursor_location,--wrap=gtk_im_multicontext_new -o $@

$(GTK3_WIDGET_TEST_BINARY): tests/gtk3/test_gtk3_widget.c \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(FRONTEND_COMPONENT_FIXTURE_HEADER) include/boxrig/gtk3.h \
		$(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(GTK3_CPPFLAGS) $(X11_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) $(SANITIZERS) \
		tests/gtk3/test_gtk3_widget.c $(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) $(X11_LIBS) \
		-Wl,--wrap=cairo_image_surface_create \
		-Wl,--wrap=gtk_im_context_set_cursor_location $(SANITIZERS) -o $@

$(GTK4_SAMPLE_TEST_BINARY): tests/gtk4/test_gtk4_sample.c \
		examples/boxrig_term/gtk4/event_source_policy.c \
		examples/boxrig_term/gtk4/event_source_policy.h \
		tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) \
		$(XTEST_CPPFLAGS) $(XDIRTY_CPPFLAGS) \
		-Iexamples/boxrig_term/gtk4 $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/gtk4/test_gtk4_sample.c \
		examples/boxrig_term/gtk4/event_source_policy.c $(X11_LIBS) \
		$(XTEST_LIBS) $(XDIRTY_LIBS) $(SANITIZERS) -o $@

$(GTK3_SAMPLE_TEST_BINARY): tests/gtk3/test_gtk3_sample.c \
		examples/boxrig_term/gtk3/event_source_policy.c \
		examples/boxrig_term/gtk3/event_source_policy.h \
		tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) \
		$(XTEST_CPPFLAGS) $(XDIRTY_CPPFLAGS) \
		-Iexamples/boxrig_term/gtk3 $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/gtk3/test_gtk3_sample.c \
		examples/boxrig_term/gtk3/event_source_policy.c $(X11_LIBS) \
		$(XTEST_LIBS) $(XDIRTY_LIBS) $(SANITIZERS) -o $@

$(GTK3_WAYLAND_SAMPLE_CHILD_BINARY): \
		$(GTK3_WAYLAND_SAMPLE_CHILD_SOURCE) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) $< $(SANITIZERS) -o $@

$(WAYLAND_CONTEXT_TEST_BINARY): tests/wayland/test_wayland_context.c tests/editable_fixture.h $(UI_LIBRARY) $(LIBRARY) \
        src/wayland/input.c src/wayland/ibus.c $(IME_SOURCES) $(IME_HEADERS) $(WAYLAND_PRIVATE_HEADERS) \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(FRONTEND_COMPONENT_FIXTURE_HEADER) \
		$(WAYLAND_HEADERS) $(WAYLAND_LIBRARY) $(WAYLAND_VIEWPORTER_SERVER_HEADER) \
		$(WAYLAND_FRACTIONAL_SCALE_SERVER_HEADER) $(WAYLAND_TEXT_INPUT_SERVER_HEADER) \
		$(WAYLAND_PRIMARY_SELECTION_SERVER_HEADER) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) \
		-I$(WAYLAND_PROTOCOL_DIR) $(WAYLAND_CPPFLAGS) $(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) \
		-Isrc/ui tests/wayland/test_wayland_context.c src/wayland/input.c src/wayland/ibus.c $(IME_SOURCES) \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(WAYLAND_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(WAYLAND_LIBS) \
		$(PANGO_CAIRO_LIBS) $(SANITIZERS) -Wl,--wrap=boxrig_ui_editable_document_apply_edit,--wrap=boxrig_composition_apply_event,--wrap=wl_proxy_create_wrapper -o $@

$(WAYLAND_WESTON_TEST_BINARY): $(WAYLAND_WESTON_TEST_SOURCE) \
		$(WAYLAND_HEADERS) $(WAYLAND_LIBRARY) $(WAYLAND_XDG_SHELL_HEADER) \
		$(WAYLAND_XDG_SHELL_SOURCE) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) \
		-I$(WAYLAND_PROTOCOL_DIR) $(WAYLAND_CPPFLAGS) $(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) $(WAYLAND_WESTON_TEST_SOURCE) $(WAYLAND_XDG_SHELL_SOURCE) \
		$(WAYLAND_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(WAYLAND_LIBS) \
		$(PANGO_CAIRO_LIBS) $(SANITIZERS) -Wl,--wrap=boxrig_wayland_shm_pool_copy_cairo,--wrap=boxrig_wayland_shm_buffer_copy_cairo -o $@

$(WAYLAND_OPENGL_WESTON_TEST_BINARY): $(WAYLAND_WESTON_TEST_SOURCE) \
		include/boxrig/wayland/opengl_component.h $(WAYLAND_HEADERS) \
		$(WAYLAND_OPENGL_LIBRARY) $(WAYLAND_LIBRARY) \
		$(OPENGL_RENDERER_LIBRARY) $(WAYLAND_XDG_SHELL_HEADER) \
		$(WAYLAND_XDG_SHELL_SOURCE) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) \
		-DBOXRIG_TEST_WAYLAND_OPENGL=1 -Isrc -I$(WAYLAND_PROTOCOL_DIR) \
		$(WAYLAND_CPPFLAGS) $(WAYLAND_OPENGL_CPPFLAGS) \
		$(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) \
		$(WAYLAND_WESTON_TEST_SOURCE) $(WAYLAND_XDG_SHELL_SOURCE) \
		$(WAYLAND_OPENGL_LIBRARY) $(WAYLAND_LIBRARY) \
		$(OPENGL_RENDERER_LIBRARY) $(UI_LIBRARY) $(LIBRARY) \
		$(WAYLAND_LIBS) $(WAYLAND_OPENGL_LIBS) $(PANGO_CAIRO_LIBS) \
		$(SANITIZERS) -Wl,--wrap=boxrig_ogl_renderer_create,--wrap=eglCreateWindowSurface,--wrap=eglSwapBuffers,--wrap=glBlitFramebuffer -o $@

$(WAYLAND_X11_PIXEL_PROBE_BINARY): $(WAYLAND_X11_PIXEL_PROBE_SOURCE) \
		tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(X11_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$< $(X11_LIBS) -o $@

$(WAYLAND_ROOT_POLICY_TEST_BINARY): \
		tests/wayland/test_root_backing_policy.c \
		examples/boxrig_term/wayland/root_backing_policy.c \
		examples/boxrig_term/wayland/root_backing_policy.h tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(POSIX_CPPFLAGS) \
		-Iexamples/boxrig_term/wayland $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/wayland/test_root_backing_policy.c \
		examples/boxrig_term/wayland/root_backing_policy.c \
		$(SANITIZERS) -o $@

$(WAYLAND_SHORTCUT_POLICY_TEST_BINARY): \
		tests/wayland/test_shortcut_policy.c \
		examples/boxrig_term/wayland/shortcut_policy.c \
		examples/boxrig_term/wayland/shortcut_policy.h $(UI_LIBRARY) $(LIBRARY) \
		tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) \
		-Iexamples/boxrig_term/wayland $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/wayland/test_shortcut_policy.c \
		examples/boxrig_term/wayland/shortcut_policy.c $(UI_LIBRARY) \
		$(LIBRARY) $(SANITIZERS) -o $@

$(WAYLAND_DECORATION_POLICY_TEST_BINARY): \
		tests/wayland/test_decoration_policy.c \
		examples/boxrig_term/wayland/decoration_policy.c \
		examples/boxrig_term/wayland/decoration_policy.h tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(POSIX_CPPFLAGS) \
		-Iexamples/boxrig_term/wayland $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/wayland/test_decoration_policy.c \
		examples/boxrig_term/wayland/decoration_policy.c \
		$(SANITIZERS) -o $@

$(GTK3_CLIPBOARD_PEER_BINARY): $(GTK3_CLIPBOARD_PEER_SOURCE) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) \
		$< $(GTK3_LIBS) -o $@

$(X11_TEST_BINARY): tests/x11/test_x11_renderer.c $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/x11/test_x11_renderer.c $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) $(DBUS_LIBS) $(SANITIZERS) -o $@

$(X11_HOST_TEST_BINARY): tests/x11/test_x11_host_adapter.c $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) $(DBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/x11/test_x11_host_adapter.c $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) $(DBUS_LIBS) $(SANITIZERS) -o $@

$(X11_NOTIFICATION_TEST_BINARY): tests/x11/test_x11_notifications.c $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) $(DBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/x11/test_x11_notifications.c $(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) $(DBUS_LIBS) $(SANITIZERS) -Wl,--wrap=boxrig_terminal_complete_host_request -o $@

.PHONY: test-x11-input-portability
test: test-x11-input-portability
test-x11-input-portability:
	# Exercise unsigned wchar_t without linking against the host's wchar_t ABI.
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(X11_CPPFLAGS) $(DBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		-fshort-wchar -fsyntax-only src/x11/input.c

$(X11_INPUT_TEST_BINARY): tests/x11/test_x11_input_adapter.c \
		tests/composition_fixture.h src/x11/input.c \
		include/boxrig/x11/input.h src/ui/utf8.h $(UI_LIBRARY) $(LIBRARY) \
		tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(X11_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) $(SANITIZERS) \
		tests/x11/test_x11_input_adapter.c src/x11/input.c \
		$(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) \
		$(SANITIZERS) -Wl,--wrap=XFilterEvent \
		-Wl,--wrap=Xutf8LookupString -Wl,--wrap=XSetICValues \
		-Wl,--wrap=XkbKeycodeToKeysym \
		-Wl,--wrap=XMaxRequestSize \
		-Wl,--wrap=XExtendedMaxRequestSize -o $@

$(X11_EVENT_WAIT_TEST_BINARY): tests/x11/test_x11_event_wait.c \
		examples/boxrig_term/x11/output_frame.h \
		$(X11_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) \
		$(LIBRARY) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) \
		tests/x11/test_x11_event_wait.c $(X11_LIBRARY) $(POSIX_LIBRARY) \
		$(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) \
		$(DBUS_LIBS) -lutil \
		$(SANITIZERS) -o $@

$(X11_TRANSPARENCY_TEST_BINARY): tests/x11/test_x11_transparency.c \
		$(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< \
		$(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) \
		$(DBUS_LIBS) $(SANITIZERS) -o $@

$(X11_COMPOSITOR_TEST_BINARY): tests/x11/test_x11_compositor.c \
		$(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) \
		$(XDIRTY_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< \
		$(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) \
		$(XDIRTY_LIBS) $(DBUS_LIBS) $(SANITIZERS) -o $@

$(X11_COMPONENT_TEST_BINARY): tests/x11/test_x11_component.c \
		$(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< \
		$(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) \
		$(DBUS_LIBS) $(SANITIZERS) -o $@

$(X11_SAMPLE_TEST_BINARY): tests/x11/test_x11_sample.c \
		tests/x11_video.h \
		$(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) \
		$(XEXT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< \
		$(X11_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(X11_LIBS) \
		$(XEXT_LIBS) $(DBUS_LIBS) $(SANITIZERS) -o $@

$(X11_FAKE_NOTIFICATION_SERVICE): tests/x11/fake_notification_service.c tests/frontend/fixtures.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(POSIX_CPPFLAGS) $(DBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(DBUS_LIBS) $(SANITIZERS) -o $@

$(WAYLAND_NO_LIBDECOR_TEST_BINARY): $(WAYLAND_EXAMPLE_SOURCES) $(NOTIFICATION_LIBRARY) \
		tests/frontend/fixtures.mk \
		examples/boxrig_term/wayland/application.h \
		examples/boxrig_term/wayland/application_internal.h \
		examples/boxrig_term/wayland/decoration_policy.h \
		examples/boxrig_term/wayland/root_backing_policy.h \
		examples/boxrig_term/wayland/shortcut_policy.h \
		$(UI_HEADERS) $(WAYLAND_HEADERS) include/boxrig/posix.h \
		include/boxrig/session.h $(WAYLAND_XDG_SHELL_HEADER) \
		$(WAYLAND_XDG_SHELL_SOURCE) $(WAYLAND_XDG_DECORATION_HEADER) \
		$(WAYLAND_XDG_DECORATION_SOURCE) $(WAYLAND_LIBRARY) \
		$(WAYLAND_OPENGL_LIBRARY) $(OPENGL_RENDERER_LIBRARY) \
		$(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) \
		src/build-config.mk | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) \
		-I$(WAYLAND_PROTOCOL_DIR) $(WAYLAND_CLIENT_CPPFLAGS) $(WAYLAND_EXAMPLE_CURSOR_CPPFLAGS) \
		-DBOXRIG_HAVE_LIBDECOR=0 \
		$(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(WAYLAND_EXAMPLE_SOURCES) $(WAYLAND_XDG_SHELL_SOURCE) \
		$(WAYLAND_XDG_DECORATION_SOURCE) $(WAYLAND_OPENGL_LIBRARY) \
		$(WAYLAND_LIBRARY) $(NOTIFICATION_LIBRARY) $(OPENGL_RENDERER_LIBRARY) \
		$(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) \
		$(WAYLAND_EXAMPLE_PRIVATE_ARCHIVE_LDFLAGS) \
		$(WAYLAND_CLIENT_LIBS) $(WAYLAND_EXAMPLE_CURSOR_LIBS) $(WAYLAND_OPENGL_LIBS) $(PANGO_CAIRO_LIBS) \
		-lutil $(POSIX_URI_LIBS) -o $@

$(GTK3_SAMPLE_TEST_BINARY): tests/x11/fake_window_manager.h

$(WAYLAND_NO_LIBDECOR_TEST_BINARY): examples/boxrig_term/common/font_demo.h
