EXAMPLE_RUNTIME_INFO_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_example_runtime_info
EXAMPLE_TEXT_POLICY_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_example_text_policy
EXAMPLE_MOUSE_POLICY_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_example_mouse_policy

INPUT_SHORTCUT_TEST_BINARY := $(BUILD_DIR)/tests/test_input_shortcuts

EXAMPLE_LAYOUT_TEST_BINARY := $(BUILD_DIR)/tests/test_example_layout
UI_GUIDE_TEST_BINARY := $(BUILD_DIR)/tests/test_ui_guide
EMITTER_TEST_BINARY := $(BUILD_DIR)/tests/test_emitter

.PHONY: test-input-control
test: test-input-control
test-input-control: $(BUILD_DIR)/tests/test_ui_input_control
	$(BUILD_DIR)/tests/test_ui_input_control

$(BUILD_DIR)/tests/test_ui_input_control: tests/test_ui_input_control.c $(UI_LIBRARY) $(LIBRARY) tests/frontend/interaction.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) $(SANITIZERS) -o $@

$(EXAMPLE_RUNTIME_INFO_TEST_BINARY): tests/test_example_runtime_info.c \
		examples/boxrig_term/common/runtime_info.c \
		examples/boxrig_term/common/runtime_info.h tests/frontend/interaction.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/test_example_runtime_info.c \
		examples/boxrig_term/common/runtime_info.c $(SANITIZERS) -o $@

$(EXAMPLE_TEXT_POLICY_TEST_BINARY): tests/test_example_text_policy.c \
		examples/boxrig_term/common/text_policy.c \
		examples/boxrig_term/common/text_policy.h $(UI_LIBRARY) $(LIBRARY) tests/frontend/interaction.mk $(TEST_CONFIG_FILES) | \
		$(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) \
		-Iexamples/boxrig_term/common $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/test_example_text_policy.c \
		examples/boxrig_term/common/text_policy.c $(UI_LIBRARY) $(LIBRARY) \
		$(SANITIZERS) -o $@

$(EXAMPLE_MOUSE_POLICY_TEST_BINARY): tests/test_example_mouse_policy.c \
		examples/boxrig_term/common/mouse_policy.c \
		examples/boxrig_term/common/mouse_policy.h $(UI_LIBRARY) $(LIBRARY) tests/frontend/interaction.mk $(TEST_CONFIG_FILES) | \
		$(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) \
		-Iexamples/boxrig_term/common $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/test_example_mouse_policy.c \
		examples/boxrig_term/common/mouse_policy.c $(UI_LIBRARY) $(LIBRARY) \
		$(SANITIZERS) -o $@

$(INPUT_SHORTCUT_TEST_BINARY): tests/test_input_shortcuts.c $(UI_LIBRARY) $(LIBRARY) tests/frontend/interaction.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_input_shortcuts.c $(UI_LIBRARY) $(LIBRARY) $(SANITIZERS) -o $@

$(EXAMPLE_LAYOUT_TEST_BINARY): tests/test_example_layout.c tests/frontend/interaction.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(SANITIZERS) -o $@

$(UI_GUIDE_TEST_BINARY): tests/test_ui_guide.c tests/frontend/interaction.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(SANITIZERS) -o $@

.PHONY: test-simple-ui-guide
test: test-simple-ui-guide
test-simple-ui-guide:
	$(MAKE) -C docs/ja/step-by-step check

$(EMITTER_TEST_BINARY): tests/test_emitter.c examples/boxrig_emitter/common/emitter.c examples/boxrig_emitter/common/emitter.h $(LIBRARY) tests/frontend/interaction.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Iexamples/boxrig_emitter/common $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_emitter.c examples/boxrig_emitter/common/emitter.c $(LIBRARY) $(SANITIZERS) -o $@

$(BUILD_DIR)/tests/test_example_wheel_policy: tests/test_example_wheel_policy.c examples/boxrig_term/common/mouse_policy.c examples/boxrig_term/common/mouse_policy.h $(UI_LIBRARY) $(LIBRARY) tests/frontend/interaction.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Iexamples/boxrig_term/common $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_example_wheel_policy.c examples/boxrig_term/common/mouse_policy.c $(UI_LIBRARY) $(LIBRARY) $(SANITIZERS) -o $@

.PHONY: test-wheel-policy test-native-wheel-policy
.PHONY: test-native-pixel-mouse
test: test-native-pixel-mouse
test-native-pixel-mouse: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	BOXRIG_TEST_PIXEL_MOUSE=1 $(MAKE) test-native-wheel-policy

test-wheel-policy: $(BUILD_DIR)/tests/test_example_wheel_policy $(BUILD_DIR)/tests/test_gtk3_wheel $(BUILD_DIR)/tests/test_gtk4_wheel
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_example_wheel_policy
	$(XVFB_RUN) -a env GDK_BACKEND=x11 NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk3_wheel
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GSK_RENDERER=cairo NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk4_wheel
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_SCALE=2 NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk3_wheel
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GDK_SCALE=2 GSK_RENDERER=cairo NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk4_wheel

$(BUILD_DIR)/tests/test_gtk3_wheel: tests/gtk3/test_gtk3_wheel.c $(GTK3_HEADERS) $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/frontend/interaction.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) $(SANITIZERS) $< $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) -lm -o $@

$(BUILD_DIR)/tests/test_gtk4_wheel: tests/gtk4/test_gtk4_wheel.c $(GTK4_HEADERS) $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/frontend/interaction.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) $< $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) -lm -o $@

test: test-native-wheel-policy
test-native-wheel-policy: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(X11_SAMPLE_TEST_BINARY) $(X11_FAKE_NOTIFICATION_SERVICE) $(POSIX_EMITTER_BINARY)
	dbus-run-session -- env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_SAMPLE_TEST_BINARY) $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(X11_FAKE_NOTIFICATION_SERVICE) $(POSIX_EMITTER_BINARY) --wheel-zoom
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env  node tests/run_native_wheel_policy.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/x11-software x11
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_wheel_policy.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/x11-opengl opengl
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env GDK_BACKEND=x11 node tests/run_native_wheel_policy.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/gtk3-x11
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env GDK_BACKEND=x11 GDK_SCALE=2 node tests/run_native_wheel_policy.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/gtk3-x11-2x
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GSK_RENDERER=cairo node tests/run_native_wheel_policy.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/gtk4-x11
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GSK_RENDERER=cairo GDK_SCALE=2 node tests/run_native_wheel_policy.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/gtk4-x11-2x
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_WHEEL_WAYLAND=1 GDK_BACKEND=wayland node tests/run_native_wheel_policy.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/gtk3-wayland
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_WHEEL_WAYLAND=1 GDK_BACKEND=wayland BOXRIG_TEST_WHEEL_SCALE=2 node tests/run_native_wheel_policy.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/gtk3-wayland-2x
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env $(GTK4_TEST_IM_ENV) BOXRIG_TEST_WHEEL_WAYLAND=1 GDK_BACKEND=wayland GSK_RENDERER=cairo node tests/run_native_wheel_policy.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/gtk4-wayland
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env $(GTK4_TEST_IM_ENV) BOXRIG_TEST_WHEEL_WAYLAND=1 GDK_BACKEND=wayland GSK_RENDERER=cairo BOXRIG_TEST_WHEEL_SCALE=2 node tests/run_native_wheel_policy.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/gtk4-wayland-2x
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_WHEEL_WAYLAND=1 node tests/run_native_wheel_policy.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/wayland-software wayland
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_WHEEL_WAYLAND=1 BOXRIG_TEST_WHEEL_SCALE=2 node tests/run_native_wheel_policy.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/wayland-software-2x wayland
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_WHEEL_WAYLAND=1 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_wheel_policy.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/wayland-opengl opengl
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_WHEEL_WAYLAND=1 LIBGL_ALWAYS_SOFTWARE=1 BOXRIG_TEST_WHEEL_SCALE=2 node tests/run_native_wheel_policy.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/wayland-opengl-2x opengl
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env GDK_BACKEND=x11 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_wheel_policy.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/gtk3-x11-opengl opengl
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GSK_RENDERER=cairo LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_wheel_policy.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/gtk4-x11-opengl opengl
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_WHEEL_WAYLAND=1 GDK_BACKEND=wayland LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_wheel_policy.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/gtk3-wayland-opengl opengl
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env $(GTK4_TEST_IM_ENV) BOXRIG_TEST_WHEEL_WAYLAND=1 GDK_BACKEND=wayland GSK_RENDERER=cairo LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_wheel_policy.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-wheel/gtk4-wayland-opengl opengl

.PHONY: test-example-copy test-native-copy-policy
test-example-copy: $(EXAMPLE_MOUSE_POLICY_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

test: test-native-copy-policy
test-native-copy-policy: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(GTK3_CLIPBOARD_PEER_BINARY)
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env  node tests/run_native_copy_policy.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/test-results/step23-copy/x11 x11
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_copy_policy.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/test-results/step23-copy/x11-opengl opengl
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env GDK_BACKEND=x11 node tests/run_native_copy_policy.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/test-results/step23-copy/gtk3-x11 cairo
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env GDK_BACKEND=x11 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_copy_policy.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/test-results/step23-copy/gtk3-x11-opengl opengl
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GSK_RENDERER=cairo node tests/run_native_copy_policy.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/test-results/step23-copy/gtk4-x11
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_COPY_WAYLAND=1 GDK_BACKEND=wayland node tests/run_native_copy_policy.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/test-results/step23-copy/gtk3-wayland
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env $(GTK4_TEST_IM_ENV) BOXRIG_TEST_COPY_WAYLAND=1 GDK_BACKEND=wayland GSK_RENDERER=cairo node tests/run_native_copy_policy.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/test-results/step23-copy/gtk4-wayland
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_COPY_WAYLAND=1 node tests/run_native_copy_policy.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/test-results/step23-copy/wayland wayland
	$(XVFB_RUN) -a -s '-screen 0 1920x1200x24' env BOXRIG_TEST_COPY_WAYLAND=1 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_copy_policy.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/test-results/step23-copy/wayland-opengl opengl

.PHONY: test-sync-recovery-videos
test-sync-recovery-videos: $(BUILD_DIR)/tests/test_frontend_sample_x11 $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a env GDK_BACKEND=x11 node tests/run_sync_recovery_video.mjs $(BUILD_DIR)/tests/test_frontend_sample_x11 GTK3 $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-blink/sync-gtk3
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 node tests/run_sync_recovery_video.mjs $(BUILD_DIR)/tests/test_frontend_sample_x11 GTK4 $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-blink/sync-gtk4

.PHONY: test-continuous-output-videos
test: test-continuous-output-videos
test-continuous-output-videos: $(BUILD_DIR)/tests/test_frontend_sample_x11 $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a env GDK_BACKEND=x11 node tests/run_continuous_output_video.mjs $(BUILD_DIR)/tests/test_frontend_sample_x11 GTK3 $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-i4-continuous-output/gtk3
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 node tests/run_continuous_output_video.mjs $(BUILD_DIR)/tests/test_frontend_sample_x11 GTK4 $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/test-results/step23-i4-continuous-output/gtk4

# Step 23 I3b: native link gestures and nonblocking external URI dispatch.

.PHONY: test-native-interaction-integration
test: test-native-interaction-integration

test-native-interaction-integration: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe
	$(XVFB_RUN) -a -s '-screen 0 2000x1300x24' node tests/run_native_interaction_integration.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-interaction/x11 x11
	$(XVFB_RUN) -a -s '-screen 0 2000x1300x24' env LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_interaction_integration.mjs $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-interaction/x11-opengl opengl
	$(XVFB_RUN) -a -s '-screen 0 2000x1300x24' env BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=x11 node tests/run_native_interaction_integration.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-interaction/gtk3-x11
	$(XVFB_RUN) -a -s '-screen 0 2000x1300x24' env BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=x11 $(GTK4_TEST_IM_ENV) GSK_RENDERER=cairo node tests/run_native_interaction_integration.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-interaction/gtk4-x11
	$(XVFB_RUN) -a -s '-screen 0 2000x1300x24' env BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=wayland BOXRIG_TEST_LINK_WAYLAND=1 node tests/run_native_interaction_integration.mjs $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-interaction/gtk3-wayland
	$(XVFB_RUN) -a -s '-screen 0 2000x1300x24' env BOXRIG_TEST_LINK_GTK=1 GDK_BACKEND=wayland $(GTK4_TEST_IM_ENV) GSK_RENDERER=cairo BOXRIG_TEST_LINK_WAYLAND=1 node tests/run_native_interaction_integration.mjs $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-interaction/gtk4-wayland
	$(XVFB_RUN) -a -s '-screen 0 2000x1300x24' env BOXRIG_TEST_LINK_WAYLAND=1 node tests/run_native_interaction_integration.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-interaction/wayland wayland
	$(XVFB_RUN) -a -s '-screen 0 2000x1300x24' env BOXRIG_TEST_LINK_WAYLAND=1 LIBGL_ALWAYS_SOFTWARE=1 node tests/run_native_interaction_integration.mjs $(WAYLAND_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(BUILD_DIR)/tests/uri_open_peer $(GTK3_CLIPBOARD_PEER_BINARY) $(BUILD_DIR)/tests/link_cursor_probe $(BUILD_DIR)/test-results/step23-interaction/wayland-opengl opengl
