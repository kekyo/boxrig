.PHONY: test

# Run the integration cases in sequence after their drivers and feature tests finish.
test: test-terminal-io-integration test-text-blink test-x11-scheduler-required test-blink \
	test-colors test-win32-alpha-report test-win32-opacity-policy test-win32-core-artifacts \
	test-win32-ui-artifacts $(MINGW_AMD64_OPACITY_NATIVE_TEST) $(MINGW_I686_OPACITY_NATIVE_TEST) \
	$(MINGW_AMD64_HOST_TRANSPARENCY_TEST) $(MINGW_I686_HOST_TRANSPARENCY_TEST)

test: test-default-goal test-core-ui-boundary $(FRONTEND_CONFORMANCE_TEST_BINARY) \
	$(FRONTEND_SAMPLE_SCENARIO_TEST_BINARY) $(FRONTEND_SAMPLE_X11_TEST_BINARY) \
	$(WAYLAND_CONTEXT_TEST_BINARY) $(WAYLAND_WESTON_TEST_BINARY) $(WAYLAND_ROOT_POLICY_TEST_BINARY) \
	$(WAYLAND_SHORTCUT_POLICY_TEST_BINARY) $(WAYLAND_DECORATION_POLICY_TEST_BINARY) \
	$(WAYLAND_NO_LIBDECOR_TEST_BINARY) $(WAYLAND_X11_PIXEL_PROBE_BINARY) $(TEST_BINARY) \
	$(TEXT_WORKLOAD_MEASUREMENT_BINARY) $(PARSER_TEST_BINARY) $(GRAPHICS_TEST_BINARY) \
	$(SCREEN_TEST_BINARY) $(TEXT_LAYOUT_TEST_BINARY) $(SEARCH_TRANSFORM_PROTOTYPE_TEST_BINARY) \
	$(COMPOSITION_TEST_BINARY) $(UTF8_TEST_BINARY) $(IMAGE_COMPOSITOR_TEST_BINARY) \
	$(UI_LIFECYCLE_TEST_BINARY) $(RENDERER_LIFECYCLE_TEST_BINARY) $(OPENGL_RUNTIME_TEST_BINARY) \
	$(UI_TEST_BINARY) $(SELECTION_TEST_BINARY) $(UI_PLATFORM_FIXTURE_TEST_BINARY) \
	$(PANGO_CAIRO_FIXTURE_TEST_BINARY) $(X11_COMPONENT_FIXTURE_TEST_BINARY) \
	$(X11_OPENGL_COMPONENT_FIXTURE_TEST_BINARY) $(X11_OPENGL_COMPONENT_TEST_BINARY) \
	$(GTK4_WIDGET_TEST_BINARY) $(GTK3_WIDGET_TEST_BINARY) $(GTK4_SAMPLE_TEST_BINARY) \
	$(GTK3_SAMPLE_TEST_BINARY) $(GTK3_WAYLAND_SAMPLE_CHILD_BINARY) test-gtk4-package test-gtk3-package \
	test-wayland-package $(SESSION_TEST_BINARY) $(POSIX_SESSION_TEST_BINARY) \
	$(POSIX_EXAMPLE_COMMON_TEST_BINARY) $(EXAMPLE_RUNTIME_INFO_TEST_BINARY) \
	$(EXAMPLE_TEXT_POLICY_TEST_BINARY) $(EXAMPLE_MOUSE_POLICY_TEST_BINARY) \
	$(OSC_RECOGNIZER_REGRESSION_TEST_BINARY) $(INPUT_SHORTCUT_TEST_BINARY) \
	$(NOTIFICATION_POLICY_TEST_BINARY) $(SCROLLBAR_TEST_BINARY) $(EXAMPLE_LAYOUT_TEST_BINARY) \
	$(UI_GUIDE_TEST_BINARY) $(EMITTER_TEST_BINARY) $(TERMINFO_TEST_BINARY) $(PTY_TEST_BINARY) \
	$(PTY_HELPER_BINARY) $(X11_TEST_BINARY) $(X11_HOST_TEST_BINARY) $(X11_NOTIFICATION_TEST_BINARY) \
	$(X11_INPUT_TEST_BINARY) $(X11_EVENT_WAIT_TEST_BINARY) $(X11_TRANSPARENCY_TEST_BINARY) \
	$(X11_COMPOSITOR_TEST_BINARY) $(X11_COMPONENT_TEST_BINARY) $(X11_SAMPLE_TEST_BINARY) \
	$(X11_FAKE_NOTIFICATION_SERVICE) $(EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) \
	$(WAYLAND_EXAMPLE_BINARY) $(POSIX_EMITTER_BINARY) $(MINGW_AMD64_CORE_TEST) $(MINGW_I686_CORE_TEST) \
	$(MINGW_AMD64_GRAPHICS_TEST) $(MINGW_I686_GRAPHICS_TEST) $(MINGW_AMD64_UI_PLATFORM_FIXTURE_TEST) \
	$(MINGW_I686_UI_PLATFORM_FIXTURE_TEST) $(MINGW_AMD64_COMPONENT_FIXTURE_TEST) \
	$(MINGW_I686_COMPONENT_FIXTURE_TEST) $(MINGW_AMD64_SESSION_TEST) $(MINGW_I686_SESSION_TEST) \
	$(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_AMD64_PTY_TEST) \
	$(MINGW_I686_PTY_TEST) $(MINGW_AMD64_PTY_HELPER) $(MINGW_I686_PTY_HELPER) \
	$(MINGW_AMD64_RENDERER_TEST) $(MINGW_I686_RENDERER_TEST) $(MINGW_AMD64_TRANSPARENCY_TEST) \
	$(MINGW_I686_TRANSPARENCY_TEST) $(MINGW_AMD64_EVENT_LOOP_TEST) $(MINGW_I686_EVENT_LOOP_TEST) \
	$(MINGW_AMD64_HOST_TEST) $(MINGW_I686_HOST_TEST) $(MINGW_AMD64_INPUT_TEST) \
	$(MINGW_I686_INPUT_TEST) $(MINGW_AMD64_COMPONENT_TEST) $(MINGW_I686_COMPONENT_TEST) \
	$(MINGW_AMD64_SAMPLE_TEST) $(MINGW_I686_SAMPLE_TEST) $(P2_WIN32_RECONVERSION_HOST) \
	$(MINGW_I686_RECONVERSION_HOST) $(MINGW_AMD64_EXAMPLE) $(MINGW_I686_EXAMPLE) \
	$(MINGW_AMD64_EMITTER) $(MINGW_I686_EMITTER) $(MINGW_AMD64_SHUTDOWN_PROBE_EXAMPLE) \
	$(MINGW_I686_SHUTDOWN_PROBE_EXAMPLE) $(MINGW_AMD64_IME_MOVEMENT_PROBE_EXAMPLE) \
	$(MINGW_I686_IME_MOVEMENT_PROBE_EXAMPLE) $(MINGW_AMD64_NOTIFICATION_EXAMPLE) \
	$(MINGW_I686_NOTIFICATION_EXAMPLE) $(MINGW_AMD64_LAUNCHER) $(MINGW_I686_LAUNCHER) \
	$(MINGW_AMD64_TEST_LAUNCHER) $(MINGW_I686_TEST_LAUNCHER)

test: test-cppcheck test-package-licenses test-wayland-candidates-startup test-wayland-input \
	test-gtk-ime-x11 test-opengl-candidates test-gtk4-candidates test-gtk3-candidates \
	test-ibus-candidates test-gtk-ime-startup test-gtk-ime-routing test-gtk-ibus-auto \
	test-gtk-ibus-direct test-xim-editable test-ime-clause test-wayland-input test-terminal-codec \
	test-terminal-key-mapping test-terminal-newline test-decoration-backends test-selection-style \
	test-example-link-required test-example-copy test-wheel-policy test-animation-integration \
	test-cursor-style test-text-blink-core test-native-blink test-colors test-win32-arguments \
	$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_opengl_component.exe \
	$(MINGW_I686_BUILD_DIR)/tests/test_win32_opengl_component.exe \
	$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_opengl_component_fixture.exe \
	$(MINGW_I686_BUILD_DIR)/tests/test_win32_opengl_component_fixture.exe \
	$(OPENGL_RENDERER_FIXTURE_TEST_BINARY) $(MINGW_AMD64_WGL_PROBE) $(MINGW_I686_WGL_PROBE) \
	$(WAYLAND_OPENGL_WESTON_TEST_BINARY) test-opengl-packages
	$(WINE_RUN) $(abspath $(MINGW_AMD64_OPACITY_NATIVE_TEST))
	$(WINE_RUN) $(abspath $(MINGW_I686_OPACITY_NATIVE_TEST))
	$(WINE_RUN) $(abspath $(MINGW_AMD64_HOST_TRANSPARENCY_TEST))
	$(WINE_RUN) $(abspath $(MINGW_I686_HOST_TRANSPARENCY_TEST))
	@for architecture in amd64 i686; do \
		for mode in ordinary static; do \
			$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/core/consumer-$$mode.exe" || exit $$?; \
			$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/render-d3d11/consumer-$$mode.exe" || exit $$?; \
			$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/win32-d3d11/consumer-$$mode.exe" || exit $$?; \
			$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/win32-d3d11/example-$$mode.exe" --check --fallback --color-filter || exit $$?; \
			$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/software/consumer-$$mode.exe" || exit $$?; \
		done; \
		$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/software/win32-consumer.exe" "Z:$(TEST_FONT_FILE)" || exit $$?; \
		$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/software/component-software.exe" --check --color-filter || exit $$?; \
		$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/software/host-opacity.exe" --check || exit $$?; \
		$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/software/host-opacity.exe" --check --decline || exit $$?; \
		$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/software/host-opacity.exe" --check --apply || exit $$?; \
		$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/software/host-opacity.exe" --check --apply --opaque || exit $$?; \
		$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/software/host-opacity.exe" --check --helper  || exit $$?; \
		$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/software/host-opacity.exe" --check --helper --decline || exit $$?; \
		$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/software/host-opacity.exe" --check --helper --apply || exit $$?; \
		$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/software/host-opacity.exe" --check --helper --apply --two || exit $$?; \
		$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/software/host-opacity.exe" --check --helper --apply --opaque || exit $$?; \
		$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/software/host-opacity.exe" --check --helper --apply --background || exit $$?; \
		$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/software/host-opacity.exe" --check --helper --apply --fallback || exit $$?; \
		for mode in static shared; do \
			$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/ogl/renderer-$$mode.exe" --check || exit $$?; \
			$(WINE_RUN) "$(abspath $(BUILD_DIR))/tests/win32-sdk-$$architecture/ogl/component-$$mode.exe" --check --require-opengl --color-filter || exit $$?; \
		done; \
	done
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_opengl_component.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_win32_opengl_component.exe)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_opengl_component_fixture.exe) "Z:$(TEST_FONT_FILE)"
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_win32_opengl_component_fixture.exe) "Z:$(TEST_FONT_FILE)"
	$(WINE_RUN) $(abspath $(MINGW_AMD64_RENDERER_TEST)) "Z:$(TEST_FONT_FILE)"
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_basic_ui.exe) "Z:$(TEST_FONT_FILE)"
	$(WINE_RUN) $(abspath $(MINGW_I686_RENDERER_TEST)) "Z:$(TEST_FONT_FILE)"
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_basic_ui.exe) "Z:$(TEST_FONT_FILE)"
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_legacy_host.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_legacy_host.exe)
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(OPENGL_RENDERER_FIXTURE_TEST_BINARY)
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 BOXRIG_TEST_GL_API=gles ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(OPENGL_RENDERER_FIXTURE_TEST_BINARY)
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/wgl-package-amd64/test_wgl_package-static.exe) static
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/wgl-package-amd64/test_wgl_package-shared.exe) shared
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/wgl-package-i686/test_wgl_package-static.exe) static
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/wgl-package-i686/test_wgl_package-shared.exe) shared
	$(WINE_RUN) $(abspath $(MINGW_AMD64_WGL_PROBE)) \
		--expect-environment wine \
		--report "Z:$(abspath $(MINGW_AMD64_BUILD_DIR)/tests/p2/wgl-probe-wine.json)"
	$(WINE_RUN) $(abspath $(MINGW_I686_WGL_PROBE)) \
		--expect-environment wine \
		--report "Z:$(abspath $(MINGW_I686_BUILD_DIR)/tests/p2/wgl-probe-wine.json)"
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_CONFORMANCE_TEST_BINARY) $(FRONTEND_PUBLIC_HEADERS)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(EXAMPLE_LAYOUT_TEST_BINARY) $(EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(MINGW_AMD64_EXAMPLE) $(MINGW_AMD64_LAUNCHER) $(MINGW_I686_EXAMPLE) $(MINGW_I686_LAUNCHER) $(POSIX_EMITTER_BINARY) $(MINGW_AMD64_EMITTER) $(MINGW_I686_EMITTER)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_PROBE_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_SCENARIO_TEST_BINARY)
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 BOXRIG_TEST_SAMPLE_GRAPHICS_API='OpenGL ES' ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) X11 $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) --color-demo
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 BOXRIG_TEST_SAMPLE_RENDERER=--renderer=opengl BOXRIG_TEST_SAMPLE_GRAPHICS_API='OpenGL ES' ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) X11 $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) --color-demo
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 MESA_GLES_VERSION_OVERRIDE=2.0 BOXRIG_TEST_SAMPLE_GRAPHICS_API=OpenGL ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) X11 $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) --color-demo
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 MESA_GLES_VERSION_OVERRIDE=2.0 MESA_GL_VERSION_OVERRIDE=2.1 BOXRIG_TEST_SAMPLE_GRAPHICS_API=Cairo ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) X11 $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) --color-demo
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) GTK3 $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) --color-demo
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) GTK4 $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) --color-demo
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) X11 $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) GTK3 $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) GTK4 $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) GTK3 $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) --continuous-output
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) GTK4 $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) --continuous-output
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) GTK3 $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) --sync-recovery
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) GTK4 $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) --sync-recovery
	$(XVFB_RUN) -a env BOXRIG_TEST_SAMPLE_COLORS=1 $(WAYLAND_FRONTEND_SAMPLE_TEST_RUNNER) \
		GTK3 "$(WESTON)" "$(GTK3_EXAMPLE_BINARY)" \
		"$(PTY_HELPER_BINARY)" "$(WAYLAND_X11_PIXEL_PROBE_BINARY)"
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) BOXRIG_TEST_SAMPLE_COLORS=1 \
		$(WAYLAND_FRONTEND_SAMPLE_TEST_RUNNER) \
		GTK4 "$(WESTON)" "$(GTK4_EXAMPLE_BINARY)" \
		"$(PTY_HELPER_BINARY)" "$(WAYLAND_X11_PIXEL_PROBE_BINARY)"
	@if [ "$(WAYLAND_LIBDECOR_ENABLED)" = 1 ]; then \
		$(XVFB_RUN) -a env BOXRIG_TEST_SAMPLE_COLORS=1 BOXRIG_TEST_SAMPLE_RENDERER=opengl \
			$(WAYLAND_FRONTEND_SAMPLE_TEST_RUNNER) \
			native-Wayland "$(WESTON)" "$(WAYLAND_EXAMPLE_BINARY)" \
			"$(PTY_HELPER_BINARY)" "$(WAYLAND_X11_PIXEL_PROBE_BINARY)" && \
		$(XVFB_RUN) -a env BOXRIG_TEST_SAMPLE_COLORS=1 BOXRIG_TEST_SAMPLE_RENDERER=wayland \
			$(WAYLAND_FRONTEND_SAMPLE_TEST_RUNNER) \
			native-Wayland "$(WESTON)" "$(WAYLAND_EXAMPLE_BINARY)" \
			"$(PTY_HELPER_BINARY)" "$(WAYLAND_X11_PIXEL_PROBE_BINARY)"; \
	else \
		echo "SKIP shared native Wayland sample scenario (disabled)"; \
	fi
	$(XVFB_RUN) -a env BOXRIG_TEST_SAMPLE_PASTE_PRESSURE=1 BOXRIG_TEST_SAMPLE_OVERLAYS=1 BOXRIG_TEST_SAMPLE_GEOMETRY=1 BOXRIG_TEST_SAMPLE_PENDING_CLIPBOARD=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) X11 $(FRONTEND_SAMPLE_X11_PROBE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a env BOXRIG_TEST_SAMPLE_PASTE_PRESSURE=1 BOXRIG_TEST_SAMPLE_OVERLAYS=1 BOXRIG_TEST_SAMPLE_GEOMETRY=1 BOXRIG_TEST_SAMPLE_PENDING_CLIPBOARD=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) GTK3 $(FRONTEND_SAMPLE_GTK3_PROBE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) BOXRIG_TEST_SAMPLE_PASTE_PRESSURE=1 BOXRIG_TEST_SAMPLE_OVERLAYS=1 BOXRIG_TEST_SAMPLE_GEOMETRY=1 BOXRIG_TEST_SAMPLE_PENDING_CLIPBOARD=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(FRONTEND_SAMPLE_X11_TEST_BINARY) GTK4 $(FRONTEND_SAMPLE_GTK4_PROBE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a env BOXRIG_TEST_SAMPLE_PASTE_PRESSURE=1 BOXRIG_TEST_SAMPLE_OVERLAYS=1 BOXRIG_TEST_SAMPLE_GEOMETRY=1 \
		BOXRIG_TEST_SAMPLE_PENDING_CLIPBOARD=1 \
		BOXRIG_TEST_CLIPBOARD_PEER="$(abspath $(GTK3_CLIPBOARD_PEER_BINARY))" \
		$(WAYLAND_FRONTEND_SAMPLE_TEST_RUNNER) GTK3 "$(WESTON)" \
		"$(FRONTEND_SAMPLE_GTK3_PROBE_BINARY)" \
		"$(PTY_HELPER_BINARY)" "$(WAYLAND_X11_PIXEL_PROBE_BINARY)"
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) BOXRIG_TEST_SAMPLE_PASTE_PRESSURE=1 BOXRIG_TEST_SAMPLE_OVERLAYS=1 BOXRIG_TEST_SAMPLE_GEOMETRY=1 \
		BOXRIG_TEST_SAMPLE_PENDING_CLIPBOARD=1 \
		BOXRIG_TEST_CLIPBOARD_PEER="$(abspath $(GTK3_CLIPBOARD_PEER_BINARY))" \
		$(WAYLAND_FRONTEND_SAMPLE_TEST_RUNNER) GTK4 "$(WESTON)" \
		"$(FRONTEND_SAMPLE_GTK4_PROBE_BINARY)" \
		"$(PTY_HELPER_BINARY)" "$(WAYLAND_X11_PIXEL_PROBE_BINARY)"
	@if [ "$(WAYLAND_LIBDECOR_ENABLED)" = 1 ]; then \
		$(XVFB_RUN) -a env BOXRIG_TEST_SAMPLE_PASTE_PRESSURE=1 BOXRIG_TEST_SAMPLE_OVERLAYS=1 BOXRIG_TEST_SAMPLE_GEOMETRY=1 \
			BOXRIG_TEST_SAMPLE_PENDING_CLIPBOARD=1 \
			BOXRIG_TEST_CLIPBOARD_PEER="$(abspath $(GTK3_CLIPBOARD_PEER_BINARY))" \
			$(WAYLAND_FRONTEND_SAMPLE_TEST_RUNNER) native-Wayland "$(WESTON)" \
			"$(FRONTEND_SAMPLE_WAYLAND_PROBE_BINARY)" \
			"$(PTY_HELPER_BINARY)" "$(WAYLAND_X11_PIXEL_PROBE_BINARY)"; \
	else \
		echo "SKIP shared native Wayland sample paste pressure (disabled)"; \
	fi
	@if [ "$(WAYLAND_LIBDECOR_ENABLED)" = 1 ]; then \
		$(XVFB_RUN) -a $(WAYLAND_INTERACTIVE_SAMPLE_TEST_RUNNER) \
			"$(WESTON)" "$(WAYLAND_EXAMPLE_BINARY)" \
			"$(GTK3_WAYLAND_SAMPLE_CHILD_BINARY)" \
			"$(WAYLAND_X11_PIXEL_PROBE_BINARY)"; \
	else \
		echo "SKIP native Wayland libdecor interaction (disabled)"; \
	fi
	$(WAYLAND_WESTON_TEST_RUNNER) "$(WESTON)" "$(WAYLAND_WESTON_TEST_BINARY)"
	$(WAYLAND_WESTON_TEST_RUNNER) "$(WESTON)" \
		"$(WAYLAND_OPENGL_WESTON_TEST_BINARY)" gl
	$(WAYLAND_SAMPLE_TEST_RUNNER) "$(WESTON)" \
		"$(WAYLAND_EXAMPLE_BINARY)" "$(GTK3_WAYLAND_SAMPLE_CHILD_BINARY)" \
		auto $(WAYLAND_SAMPLE_EXPECTED_VIEWS)
	$(WAYLAND_SAMPLE_TEST_RUNNER) "$(WESTON)" \
		"$(WAYLAND_NO_LIBDECOR_TEST_BINARY)" \
		"$(GTK3_WAYLAND_SAMPLE_CHILD_BINARY)" auto undecorated
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 \
		$(WAYLAND_ROOT_POLICY_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 \
		$(WAYLAND_SHORTCUT_POLICY_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 \
		$(WAYLAND_DECORATION_POLICY_TEST_BINARY)
	$(WAYLAND_SAMPLE_BUILD_TEST_RUNNER) $(WAYLAND_LIBDECOR_ENABLED) \
		"$(WAYLAND_EXAMPLE_BINARY)" "$(WAYLAND_NO_LIBDECOR_TEST_BINARY)"
	$(TEXT_WORKLOAD_MEASUREMENT_BINARY) self-test
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(PARSER_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(GRAPHICS_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(SCREEN_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(TEXT_LAYOUT_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(SEARCH_TRANSFORM_PROTOTYPE_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(COMPOSITION_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(UTF8_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(IMAGE_COMPOSITOR_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(UI_LIFECYCLE_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(RENDERER_LIFECYCLE_TEST_BINARY)
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(OPENGL_RUNTIME_TEST_BINARY) egl
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(OPENGL_RUNTIME_TEST_BINARY) egl-gles
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 MESA_GLES_VERSION_OVERRIDE=3.0 MESA_EXTENSION_OVERRIDE=-GL_EXT_sRGB_write_control ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(OPENGL_RUNTIME_TEST_BINARY) egl-gles
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(OPENGL_RUNTIME_TEST_BINARY) glx
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(UI_TEST_BINARY)
	node tools/unicode/generate-word-break.mjs --check
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(SELECTION_TEST_BINARY) resources/unicode/18.0.0/WordBreakTest.txt
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(UI_PLATFORM_FIXTURE_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(PANGO_CAIRO_FIXTURE_TEST_BINARY)
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_COMPONENT_FIXTURE_TEST_BINARY) "$(TEST_FONT_FILE)"
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_OPENGL_COMPONENT_FIXTURE_TEST_BINARY) "$(TEST_FONT_FILE)"
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_OPENGL_COMPONENT_TEST_BINARY)
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_OPENGL_COMPONENT_TEST_BINARY) desktop-context
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_OPENGL_COMPONENT_TEST_BINARY) desktop-renderer
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_OPENGL_COMPONENT_TEST_BINARY) desktop-config
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_OPENGL_COMPONENT_TEST_BINARY) gles-config
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 MESA_GLES_VERSION_OVERRIDE=3.0 MESA_EXTENSION_OVERRIDE=-GL_EXT_sRGB_write_control ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_OPENGL_COMPONENT_TEST_BINARY)
	$(XVFB_RUN) -a env $(GTK4_TEST_IM_ENV) GDK_BACKEND=x11 GSK_RENDERER=cairo NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(GTK4_SAMPLE_TEST_BINARY) $(GTK4_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(XVFB_RUN) -a env GDK_BACKEND=x11 NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(GTK3_SAMPLE_TEST_BINARY) $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY)
	$(MAKE) test-gtk3-gestament
	$(GTK3_WAYLAND_SAMPLE_TEST_RUNNER) "$(WESTON)" \
		"$(GTK3_EXAMPLE_BINARY)" "$(GTK3_WAYLAND_SAMPLE_CHILD_BINARY)"
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(SESSION_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(POSIX_SESSION_TEST_BINARY) $(PTY_HELPER_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(EXAMPLE_RUNTIME_INFO_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(EXAMPLE_TEXT_POLICY_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(EXAMPLE_MOUSE_POLICY_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(OSC_RECOGNIZER_REGRESSION_TEST_BINARY)
	@if nm -u $(POSIX_EXAMPLE_COMMON_TEST_BINARY) | rg -q 'X(Open|Close|Create|Destroy)|gtk_|gdk_'; then \
		echo "FAIL portable POSIX example common code has native symbols"; \
		exit 1; \
	fi
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(INPUT_SHORTCUT_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(NOTIFICATION_POLICY_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(SCROLLBAR_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(EMITTER_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(TERMINFO_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(PTY_TEST_BINARY) $(PTY_HELPER_BINARY) $(POSIX_EMITTER_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_TEST_BINARY) "$(TEST_FONT_FILE)"
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_HOST_TEST_BINARY)
	dbus-run-session -- $(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_NOTIFICATION_TEST_BINARY)
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_INPUT_TEST_BINARY)
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_EVENT_WAIT_TEST_BINARY)
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_TRANSPARENCY_TEST_BINARY)
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_COMPOSITOR_TEST_BINARY)
	$(XVFB_RUN) -a env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_COMPONENT_TEST_BINARY) "$(TEST_FONT_FILE)"
	dbus-run-session -- env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(X11_SAMPLE_TEST_BINARY) $(EXAMPLE_BINARY) $(PTY_HELPER_BINARY) $(X11_FAKE_NOTIFICATION_SERVICE) $(POSIX_EMITTER_BINARY)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_custom_ui.exe)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_CORE_TEST))
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_custom_ui.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_CORE_TEST))
	$(WINE_RUN) $(abspath $(MINGW_AMD64_GRAPHICS_TEST))
	$(WINE_RUN) $(abspath $(MINGW_I686_GRAPHICS_TEST))
	$(WINE_RUN) $(abspath $(MINGW_AMD64_UI_PLATFORM_FIXTURE_TEST))
	$(WINE_RUN) $(abspath $(MINGW_I686_UI_PLATFORM_FIXTURE_TEST))
	$(WINE_RUN) $(abspath $(MINGW_AMD64_COMPONENT_FIXTURE_TEST)) "Z:$(TEST_FONT_FILE)"
	$(WINE_RUN) $(abspath $(MINGW_I686_COMPONENT_FIXTURE_TEST)) "Z:$(TEST_FONT_FILE)"
	$(WINE_RUN) $(abspath $(MINGW_AMD64_SESSION_TEST)) $(abspath $(MINGW_AMD64_PTY_HELPER))
	$(WINE_RUN) $(abspath $(MINGW_I686_SESSION_TEST)) $(abspath $(MINGW_I686_PTY_HELPER))
	$(WINE_RUN) $(abspath $(MINGW_AMD64_PTY_TEST)) $(abspath $(MINGW_AMD64_PTY_HELPER)) $(abspath $(MINGW_AMD64_LAUNCHER)) $(abspath $(MINGW_AMD64_EMITTER))
	$(WINE_RUN) $(abspath $(MINGW_I686_PTY_TEST)) $(abspath $(MINGW_I686_PTY_HELPER)) $(abspath $(MINGW_I686_LAUNCHER)) $(abspath $(MINGW_I686_EMITTER))
	$(WINE_RUN) $(abspath $(MINGW_AMD64_TRANSPARENCY_TEST))
	$(WINE_RUN) $(abspath $(MINGW_I686_TRANSPARENCY_TEST))
	$(WINE_RUN) $(abspath $(MINGW_AMD64_EVENT_LOOP_TEST))
	$(WINE_RUN) $(abspath $(MINGW_I686_EVENT_LOOP_TEST))
	$(WINE_RUN) $(abspath $(MINGW_AMD64_HOST_TEST))
	$(WINE_RUN) $(abspath $(MINGW_I686_HOST_TEST))
	$(WINE_RUN) $(abspath $(MINGW_AMD64_INPUT_TEST))
	$(WINE_RUN) $(abspath $(MINGW_I686_INPUT_TEST))
	$(WINE_RUN) $(abspath $(P2_WIN32_RECONVERSION_HOST)) --self-test "Z:$(abspath $(MINGW_AMD64_BUILD_DIR)/tests/p2/reconversion-report.json)"
	node $(WIN32_RECONVERSION_REPORT_TEST) $(MINGW_AMD64_BUILD_DIR)/tests/p2/reconversion-report.json
	$(WINE_RUN) $(abspath $(MINGW_I686_RECONVERSION_HOST)) --self-test "Z:$(abspath $(MINGW_I686_BUILD_DIR)/tests/p2/reconversion-report.json)"
	node $(WIN32_RECONVERSION_REPORT_TEST) $(MINGW_I686_BUILD_DIR)/tests/p2/reconversion-report.json
	$(WINE_RUN) $(abspath $(MINGW_AMD64_COMPONENT_TEST)) "Z:$(TEST_FONT_FILE)"
	$(WINE_RUN) $(abspath $(MINGW_I686_COMPONENT_TEST)) "Z:$(TEST_FONT_FILE)"
	$(WINE_RUN) $(abspath $(MINGW_AMD64_SAMPLE_TEST)) --pointer $(abspath $(MINGW_AMD64_EXAMPLE)) $(abspath $(MINGW_AMD64_PTY_HELPER))
	$(WINE_RUN) $(abspath $(MINGW_I686_SAMPLE_TEST)) --pointer $(abspath $(MINGW_I686_EXAMPLE)) $(abspath $(MINGW_I686_PTY_HELPER))
	env BOXRIG_TEST_SAMPLE_COLORS=1 $(WINE_RUN) $(abspath $(MINGW_AMD64_SAMPLE_TEST)) --shared-scenario $(abspath $(MINGW_AMD64_EXAMPLE)) $(abspath $(MINGW_AMD64_PTY_HELPER))
	env BOXRIG_TEST_SAMPLE_COLORS=1 $(WINE_RUN) $(abspath $(MINGW_I686_SAMPLE_TEST)) --shared-scenario $(abspath $(MINGW_I686_EXAMPLE)) $(abspath $(MINGW_I686_PTY_HELPER))
	env BOXRIG_TEST_SAMPLE_PASTE_PRESSURE=1 BOXRIG_TEST_SAMPLE_OVERLAYS=1 BOXRIG_TEST_SAMPLE_GEOMETRY=1 $(WINE_RUN) $(abspath $(MINGW_AMD64_SAMPLE_TEST)) --shared-scenario $(abspath $(MINGW_AMD64_FRONTEND_SAMPLE_PROBE)) $(abspath $(MINGW_AMD64_PTY_HELPER))
	env BOXRIG_TEST_SAMPLE_PASTE_PRESSURE=1 BOXRIG_TEST_SAMPLE_OVERLAYS=1 BOXRIG_TEST_SAMPLE_GEOMETRY=1 $(WINE_RUN) $(abspath $(MINGW_I686_SAMPLE_TEST)) --shared-scenario $(abspath $(MINGW_I686_FRONTEND_SAMPLE_PROBE)) $(abspath $(MINGW_I686_PTY_HELPER))
	$(WINE_RUN) $(abspath $(MINGW_AMD64_SAMPLE_TEST)) --ime-movement $(abspath $(MINGW_AMD64_IME_MOVEMENT_PROBE_EXAMPLE)) $(abspath $(MINGW_AMD64_PTY_HELPER))
	$(WINE_RUN) $(abspath $(MINGW_I686_SAMPLE_TEST)) --ime-movement $(abspath $(MINGW_I686_IME_MOVEMENT_PROBE_EXAMPLE)) $(abspath $(MINGW_I686_PTY_HELPER))
	$(WINE_RUN) $(abspath $(MINGW_AMD64_SAMPLE_TEST)) $(abspath $(MINGW_AMD64_EXAMPLE)) $(abspath $(MINGW_AMD64_NOTIFICATION_EXAMPLE)) $(abspath $(MINGW_AMD64_PTY_HELPER)) $(abspath $(MINGW_AMD64_EMITTER))
	$(WINE_RUN) $(abspath $(MINGW_I686_SAMPLE_TEST)) $(abspath $(MINGW_I686_EXAMPLE)) $(abspath $(MINGW_I686_NOTIFICATION_EXAMPLE)) $(abspath $(MINGW_I686_PTY_HELPER)) $(abspath $(MINGW_I686_EMITTER))
	$(WINE_RUN) $(abspath $(MINGW_AMD64_SAMPLE_TEST)) $(abspath $(MINGW_AMD64_SHUTDOWN_PROBE_EXAMPLE)) $(abspath $(MINGW_AMD64_NOTIFICATION_EXAMPLE)) $(abspath $(MINGW_AMD64_PTY_HELPER)) -
	$(WINE_RUN) $(abspath $(MINGW_I686_SAMPLE_TEST)) $(abspath $(MINGW_I686_SHUTDOWN_PROBE_EXAMPLE)) $(abspath $(MINGW_I686_NOTIFICATION_EXAMPLE)) $(abspath $(MINGW_I686_PTY_HELPER)) -
