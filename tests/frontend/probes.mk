FRONTEND_SAMPLE_PROBE_SOURCE := tests/frontend_sample_probe.c
FRONTEND_SAMPLE_PROBE_TEST_BINARY := $(BUILD_DIR)/tests/test_frontend_sample_probe
FRONTEND_SAMPLE_PROBE_LDFLAGS := -Wl,--wrap=boxrig_terminal_create \
	-Wl,--wrap=boxrig_terminal_destroy \
	-Wl,--wrap=boxrig_ui_model_create -Wl,--wrap=boxrig_ui_model_destroy \
	-Wl,--wrap=boxrig_ui_host_item_consumer_create \
	-Wl,--wrap=boxrig_ui_host_item_consumer_destroy \
	-Wl,--wrap=boxrig_ui_view_create \
	-Wl,--wrap=boxrig_ui_view_create_selection_snapshot \
	-Wl,--wrap=boxrig_text_snapshot_destroy \
	-Wl,--wrap=boxrig_composition_destroy \
	-Wl,--wrap=boxrig_session_create -Wl,--wrap=boxrig_session_destroy \
	-Wl,--wrap=boxrig_terminal_send_paste \
	-Wl,--wrap=boxrig_composition_create \
	-Wl,--wrap=boxrig_term_text_policy_create \
	-Wl,--wrap=boxrig_terminal_host_item_peek \
	-Wl,--wrap=boxrig_term_text_policy_resume \
	-Wl,--wrap=boxrig_term_text_policy_update_pointer_hover \
	-Wl,--wrap=boxrig_ui_view_consume_dirty \
	-Wl,--wrap=boxrig_ui_view_accept_allocation \
	-Wl,--wrap=boxrig_ui_view_destroy \
	-Wl,--wrap=boxrig_term_text_policy_destroy \
	-Wl,--wrap=boxrig_term_runtime_info_write
FRONTEND_SAMPLE_POSIX_PROBE_LDFLAGS := $(FRONTEND_SAMPLE_PROBE_LDFLAGS) \
	-Wl,--wrap=boxrig_posix_pty_spawn -Wl,--wrap=boxrig_posix_pty_destroy
FRONTEND_SAMPLE_GTK_PROBE_LDFLAGS := $(FRONTEND_SAMPLE_POSIX_PROBE_LDFLAGS) \
	-Wl,--wrap=gtk_application_window_new -Wl,--wrap=g_source_new \
	-Wl,--wrap=g_source_set_name \
	-Wl,--wrap=g_child_watch_source_new -Wl,--wrap=g_source_set_callback \
	-Wl,--wrap=g_source_unref
FRONTEND_SAMPLE_WIN32_PROBE_LDFLAGS := \
	$(FRONTEND_SAMPLE_PROBE_LDFLAGS) \
	-Wl,--wrap=boxrig_win32_pty_spawn_with_config -Wl,--wrap=boxrig_win32_pty_destroy \
	-Wl,--wrap=boxrig_win32_pty_session_create \
	-Wl,--wrap=boxrig_win32_pty_session_destroy \
	-Wl,--wrap=boxrig_win32_transparency_context_get_state \
	-Wl,--wrap=boxrig_win32_transparency_context_destroy \
	-Wl,--wrap=boxrig_win32_transparency_host_create \
	-Wl,--wrap=boxrig_win32_transparency_host_destroy \
	-Wl,--wrap=boxrig_win32_terminal_component_create_child \
	-Wl,--wrap=boxrig_win32_terminal_component_create_on_target \
	-Wl,--wrap=boxrig_win32_terminal_component_destroy \
	-Wl,--wrap=boxrig_win32_terminal_component_set_key_router \
	-Wl,--wrap=boxrig_win32_terminal_component_set_mouse_router \
	-Wl,--wrap=boxrig_win32_host_adapter_create \
	-Wl,--wrap=boxrig_win32_host_adapter_destroy
FRONTEND_SAMPLE_PROBE_DIR := $(BUILD_DIR)/tests/frontend_sample_probes
FRONTEND_SAMPLE_X11_PROBE_BINARY := $(FRONTEND_SAMPLE_PROBE_DIR)/x11/boxrig_term
FRONTEND_SAMPLE_GTK3_PROBE_BINARY := $(FRONTEND_SAMPLE_PROBE_DIR)/gtk3/boxrig_term
FRONTEND_SAMPLE_GTK4_PROBE_BINARY := $(FRONTEND_SAMPLE_PROBE_DIR)/gtk4/boxrig_term
FRONTEND_SAMPLE_WAYLAND_PROBE_BINARY := $(FRONTEND_SAMPLE_PROBE_DIR)/wayland/boxrig_term

MINGW_AMD64_FRONTEND_SAMPLE_PROBE := $(MINGW_AMD64_BUILD_DIR)/boxrig-sample-probe.exe
MINGW_I686_FRONTEND_SAMPLE_PROBE := $(MINGW_I686_BUILD_DIR)/boxrig-sample-probe.exe

test: $(FRONTEND_SAMPLE_PROBE_TEST_BINARY) \
	$(FRONTEND_SAMPLE_X11_PROBE_BINARY) $(FRONTEND_SAMPLE_GTK3_PROBE_BINARY) \
	$(FRONTEND_SAMPLE_GTK4_PROBE_BINARY) $(FRONTEND_SAMPLE_WAYLAND_PROBE_BINARY) \
	$(MINGW_AMD64_FRONTEND_SAMPLE_PROBE) $(MINGW_I686_FRONTEND_SAMPLE_PROBE)

$(FRONTEND_SAMPLE_PROBE_DIR)/x11 $(FRONTEND_SAMPLE_PROBE_DIR)/gtk3 \
		$(FRONTEND_SAMPLE_PROBE_DIR)/gtk4 $(FRONTEND_SAMPLE_PROBE_DIR)/wayland:
	mkdir -p $@

$(FRONTEND_SAMPLE_X11_PROBE_BINARY) $(FRONTEND_SAMPLE_GTK3_PROBE_BINARY) \
$(FRONTEND_SAMPLE_GTK4_PROBE_BINARY) $(FRONTEND_SAMPLE_WAYLAND_PROBE_BINARY) \
$(MINGW_AMD64_FRONTEND_SAMPLE_PROBE) $(MINGW_I686_FRONTEND_SAMPLE_PROBE): \
	$(FRONTEND_SAMPLE_SCENARIO_HEADER) \
	examples/boxrig_term/common/runtime_info.h \
	examples/boxrig_term/common/text_policy.h

# These binaries keep the real application and event loop; only the test-only
# linker seam applies overlays, observes lifetimes, and fills the paste queue.
$(FRONTEND_SAMPLE_X11_PROBE_BINARY): $(EXAMPLE_BINARY) \
		$(FRONTEND_SAMPLE_PROBE_SOURCE) tests/frontend/probes.mk $(TEST_CONFIG_FILES) | $(FRONTEND_SAMPLE_PROBE_DIR)/x11
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(X11_CPPFLAGS) $(XEXT_CPPFLAGS) $(DBUS_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) -DBOXRIG_TEST_SAMPLE_X11 \
		$(EXAMPLE_SOURCES) $(FRONTEND_SAMPLE_PROBE_SOURCE) \
		$(X11_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) \
		$(LIBRARY) $(X11_LIBS) $(XEXT_LIBS) $(DBUS_LIBS) \
		$(FRONTEND_SAMPLE_POSIX_PROBE_LDFLAGS) \
		-Wl,--wrap=boxrig_x11_opengl_component_config_default \
		-Wl,--wrap=boxrig_x11_opengl_terminal_component_get_window_requirements \
		-Wl,--wrap=boxrig_x11_opengl_terminal_component_create_on_target \
		-Wl,--wrap=boxrig_x11_terminal_component_create_on_target \
		-Wl,--wrap=boxrig_x11_terminal_component_destroy \
		-Wl,--wrap=boxrig_x11_terminal_component_frame \
		-Wl,--wrap=boxrig_x11_terminal_component_set_key_router \
		-Wl,--wrap=boxrig_x11_terminal_component_set_mouse_router \
		-Wl,--wrap=boxrig_terminal_send_key \
		-Wl,--wrap=boxrig_session_dispatch \
		-Wl,--wrap=boxrig_x11_host_adapter_create \
		-Wl,--wrap=boxrig_x11_host_adapter_destroy \
		-Wl,--wrap=boxrig_x11_input_adapter_quiesce \
		-Wl,--wrap=XConvertSelection \
		-Wl,--wrap=XCloseDisplay $(OPENGL_RENDERER_LIBS) -lutil $(POSIX_URI_LIBS) -o $@

$(FRONTEND_SAMPLE_GTK3_PROBE_BINARY): $(GTK3_EXAMPLE_BINARY) \
		$(FRONTEND_SAMPLE_PROBE_SOURCE) tests/frontend/probes.mk $(TEST_CONFIG_FILES) | $(FRONTEND_SAMPLE_PROBE_DIR)/gtk3
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) \
		-DBOXRIG_TEST_SAMPLE_GTK3 \
		$(GTK3_EXAMPLE_SOURCES) $(FRONTEND_SAMPLE_PROBE_SOURCE) \
		$(GTK3_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) \
		$(LIBRARY) $(GTK3_LIBS) $(FRONTEND_SAMPLE_GTK_PROBE_LDFLAGS) \
		-Wl,--wrap=gtk_clipboard_request_contents \
		-Wl,--wrap=boxrig_gtk3_terminal_widget_create \
		-Wl,--wrap=boxrig_gtk3_terminal_widget_take_layout_action \
		-Wl,--wrap=boxrig_gtk3_terminal_widget_complete_size_command \
		-Wl,--wrap=boxrig_gtk3_terminal_widget_complete_grid_resize \
		-Wl,--wrap=boxrig_gtk3_terminal_widget_quiesce -lutil $(POSIX_URI_LIBS) -o $@

$(FRONTEND_SAMPLE_GTK4_PROBE_BINARY): $(GTK4_EXAMPLE_BINARY) \
		$(FRONTEND_SAMPLE_PROBE_SOURCE) tests/frontend/probes.mk $(TEST_CONFIG_FILES) | $(FRONTEND_SAMPLE_PROBE_DIR)/gtk4
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) \
		-DBOXRIG_TEST_SAMPLE_GTK4 \
		$(GTK4_EXAMPLE_SOURCES) $(FRONTEND_SAMPLE_PROBE_SOURCE) \
		$(GTK4_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) \
		$(LIBRARY) $(GTK4_LIBS) $(FRONTEND_SAMPLE_GTK_PROBE_LDFLAGS) \
		-Wl,--wrap=gdk_clipboard_read_async -Wl,--wrap=gdk_clipboard_read_finish \
		-Wl,--wrap=g_input_stream_read_async -Wl,--wrap=g_cancellable_cancel \
		-Wl,--wrap=boxrig_gtk4_terminal_widget_create \
		-Wl,--wrap=boxrig_gtk4_terminal_widget_frame \
		-Wl,--wrap=boxrig_terminal_send_mouse \
		-Wl,--wrap=boxrig_gtk4_terminal_widget_quiesce -lutil $(POSIX_URI_LIBS) -o $@

$(FRONTEND_SAMPLE_WAYLAND_PROBE_BINARY): $(WAYLAND_EXAMPLE_BINARY) \
		$(FRONTEND_SAMPLE_PROBE_SOURCE) tests/frontend_sample_wayland_probe.h \
		$(GTK3_CLIPBOARD_PEER_BINARY) tests/frontend/probes.mk $(TEST_CONFIG_FILES) | $(FRONTEND_SAMPLE_PROBE_DIR)/wayland
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) \
		-I$(WAYLAND_PROTOCOL_DIR) $(WAYLAND_CLIENT_CPPFLAGS) $(WAYLAND_EXAMPLE_CURSOR_CPPFLAGS) \
		$(WAYLAND_EXAMPLE_LIBDECOR_CPPFLAGS) \
		$(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		-DBOXRIG_TEST_SAMPLE_WAYLAND -include tests/frontend_sample_wayland_probe.h \
		$(WAYLAND_EXAMPLE_SOURCES) $(FRONTEND_SAMPLE_PROBE_SOURCE) \
		$(WAYLAND_XDG_SHELL_SOURCE) $(WAYLAND_XDG_DECORATION_SOURCE) \
		$(WAYLAND_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) \
		$(UI_LIBRARY) $(LIBRARY) $(WAYLAND_EXAMPLE_PRIVATE_ARCHIVE_LDFLAGS) \
		$(WAYLAND_CLIENT_LIBS) $(WAYLAND_EXAMPLE_CURSOR_LIBS) $(PANGO_CAIRO_LIBS) \
		$(WAYLAND_EXAMPLE_LIBDECOR_LIBS) $(FRONTEND_SAMPLE_POSIX_PROBE_LDFLAGS) \
		-Wl,--wrap=boxrig_wayland_opengl_component_config_default \
		-Wl,--wrap=boxrig_wayland_opengl_terminal_component_create_with_config \
		-Wl,--wrap=boxrig_wayland_terminal_component_create \
		-Wl,--wrap=boxrig_wayland_terminal_component_destroy \
		-Wl,--wrap=boxrig_wayland_terminal_component_set_key_router \
		-Wl,--wrap=boxrig_wayland_terminal_component_set_mouse_router \
		-Wl,--wrap=boxrig_wayland_terminal_component_apply_view_action \
		-Wl,--wrap=close \
		-Wl,--wrap=boxrig_wayland_context_create \
		-Wl,--wrap=boxrig_wayland_context_destroy \
		-Wl,--wrap=wl_event_queue_destroy -Wl,--wrap=wl_display_disconnect \
		$(WAYLAND_OPENGL_LIBS) -lutil $(POSIX_URI_LIBS) -o $@

$(MINGW_AMD64_FRONTEND_SAMPLE_PROBE): $(MINGW_AMD64_EXAMPLE) \
		$(FRONTEND_SAMPLE_PROBE_SOURCE) tests/frontend/probes.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) \
		$(FRONTEND_SAMPLE_PROBE_SOURCE) $(MINGW_AMD64_EXAMPLE_RESOURCE) \
		$(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) \
		$(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) \
		-municode -mwindows \
		$(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) \
		-ladvapi32 $(FRONTEND_SAMPLE_WIN32_PROBE_LDFLAGS) -lcomctl32 -o $@

$(MINGW_I686_FRONTEND_SAMPLE_PROBE): $(MINGW_I686_EXAMPLE) \
		$(FRONTEND_SAMPLE_PROBE_SOURCE) tests/frontend/probes.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) \
		$(FRONTEND_SAMPLE_PROBE_SOURCE) $(MINGW_I686_EXAMPLE_RESOURCE) \
		$(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) \
		$(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) \
		-municode -mwindows \
		$(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) \
		-ladvapi32 $(FRONTEND_SAMPLE_WIN32_PROBE_LDFLAGS) -lcomctl32 -o $@

$(FRONTEND_SAMPLE_PROBE_TEST_BINARY): tests/test_frontend_sample_probe.c \
		$(FRONTEND_SAMPLE_PROBE_SOURCE) $(FRONTEND_SAMPLE_SCENARIO_HEADER) \
		examples/boxrig_term/common/text_policy.c \
		examples/boxrig_term/common/text_policy.h \
		$(CORE_HEADERS) $(UI_HEADERS) $(POSIX_LIBRARY) $(SESSION_LIBRARY) \
		$(UI_LIBRARY) $(LIBRARY) tests/frontend/probes.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/test_frontend_sample_probe.c \
		$(FRONTEND_SAMPLE_PROBE_SOURCE) examples/boxrig_term/common/text_policy.c \
		$(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) \
		$(FRONTEND_SAMPLE_POSIX_PROBE_LDFLAGS) $(SANITIZERS) -lutil -o $@

$(FRONTEND_SAMPLE_X11_PROBE_BINARY) $(FRONTEND_SAMPLE_GTK3_PROBE_BINARY) \
$(FRONTEND_SAMPLE_GTK4_PROBE_BINARY) $(FRONTEND_SAMPLE_WAYLAND_PROBE_BINARY) \
$(WAYLAND_NO_LIBDECOR_TEST_BINARY): examples/boxrig_term/common/color_demo.h

# Real sample GSource regression, using an isolated GLib main context.
SAMPLE_RECOGNITION_SOURCES := tests/gtk/test_sample_recognition.c \
	examples/boxrig_term/common/text_policy.c \
	examples/boxrig_term/common/font_demo.c \
	examples/boxrig_term/common/scrollbar_demo.c

$(BUILD_DIR)/tests/test_gtk3_sample_recognition: $(SAMPLE_RECOGNITION_SOURCES) \
		examples/boxrig_term/gtk3/event_source.c examples/boxrig_term/gtk3/application_internal.h \
		examples/boxrig_term/gtk3/event_source_policy.c $(GTK3_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/frontend/probes.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK3_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) -ffunction-sections -fdata-sections \
		$(SAMPLE_RECOGNITION_SOURCES) examples/boxrig_term/gtk3/event_source_policy.c \
		$(GTK3_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) \
		-Wl,--gc-sections,--wrap=boxrig_term_text_policy_resume $(SANITIZERS) -o $@

$(BUILD_DIR)/tests/test_gtk4_sample_recognition: $(SAMPLE_RECOGNITION_SOURCES) \
		examples/boxrig_term/gtk4/event_source.c examples/boxrig_term/gtk4/application_internal.h \
		examples/boxrig_term/gtk4/event_source_policy.c $(GTK4_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/frontend/probes.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK4_CPPFLAGS) \
		$(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) -ffunction-sections -fdata-sections \
		$(SAMPLE_RECOGNITION_SOURCES) examples/boxrig_term/gtk4/event_source_policy.c \
		$(GTK4_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) \
		-Wl,--gc-sections,--wrap=boxrig_term_text_policy_resume $(SANITIZERS) -o $@

.PHONY: test-gtk-sample-recognition
test: test-gtk-sample-recognition
test-gtk-sample-recognition: $(BUILD_DIR)/tests/test_gtk3_sample_recognition $(BUILD_DIR)/tests/test_gtk4_sample_recognition $(FRONTEND_SAMPLE_GTK3_PROBE_BINARY) $(FRONTEND_SAMPLE_GTK4_PROBE_BINARY)
	$(XVFB_RUN) -a env GDK_BACKEND=x11 LIBGL_ALWAYS_SOFTWARE=1 NO_AT_BRIDGE=1 GTK_A11Y=none ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk3_sample_recognition
	$(XVFB_RUN) -a env GDK_BACKEND=x11 LIBGL_ALWAYS_SOFTWARE=1 NO_AT_BRIDGE=1 GTK_A11Y=none GSK_RENDERER=cairo $(GTK4_TEST_IM_ENV) ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk4_sample_recognition
	$(XVFB_RUN) -a env GDK_BACKEND=x11 LIBGL_ALWAYS_SOFTWARE=1 NO_AT_BRIDGE=1 GTK_A11Y=none node tests/gtk/run_sample_recognition.mjs $(FRONTEND_SAMPLE_GTK3_PROBE_BINARY)
	$(XVFB_RUN) -a env GDK_BACKEND=x11 LIBGL_ALWAYS_SOFTWARE=1 NO_AT_BRIDGE=1 GTK_A11Y=none $(GTK4_TEST_IM_ENV) node tests/gtk/run_sample_recognition.mjs $(FRONTEND_SAMPLE_GTK4_PROBE_BINARY)
