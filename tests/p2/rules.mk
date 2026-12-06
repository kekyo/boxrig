.PHONY: test-p2 test-p2-x11 test-p2-x11-opengl test-p2-opengl test-p2-win32 test-gtk3-gestament

GTK3_GESTAMENT_TEST_DIR := tests/gtk3/gestament
GTK3_GESTAMENT_PACKAGE_FILES := \
	$(GTK3_GESTAMENT_TEST_DIR)/package.json \
	$(GTK3_GESTAMENT_TEST_DIR)/package-lock.json
GTK3_GESTAMENT_INSTALL_STAMP := \
	$(GTK3_GESTAMENT_TEST_DIR)/node_modules/.package-lock.json

P2_X11_IME_TEST_BINARY := $(BUILD_DIR)/tests/p2/test_x11_ime
P2_X11_IME_CHILD_BINARY := $(BUILD_DIR)/tests/p2/x11_ime_child
P2_WIN32_IME_CHILD_BINARY = $(MINGW_AMD64_BUILD_DIR)/tests/p2/win32_ime_child.exe
P2_WIN32_IME_CONTROL_BINARY = $(MINGW_AMD64_BUILD_DIR)/tests/p2/win32_ime_control.exe
P2_WIN32_IME_MOVEMENT_BINARY = $(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_ime_probe.exe
P2_WIN32_RECONVERSION_HOST = $(MINGW_AMD64_BUILD_DIR)/tests/p2/win32_reconversion_host.exe
MINGW_I686_RECONVERSION_HOST = $(MINGW_I686_BUILD_DIR)/tests/p2/win32_reconversion_host.exe
WIN32_RECONVERSION_REPORT_TEST := tools/test-win32-reconversion-report.mjs
P2_WIN32_TRANSPARENCY_BINARY = $(MINGW_AMD64_BUILD_DIR)/tests/p2/win32_transparency_host.exe
P2_WIN32_TRANSPARENCY_RESOURCE = $(MINGW_AMD64_BUILD_DIR)/tests/p2/win32_transparency_manifest.o
MINGW_AMD64_WGL_PROBE = $(MINGW_AMD64_BUILD_DIR)/tests/p2/win32_opengl_probe.exe
MINGW_I686_WGL_PROBE = $(MINGW_I686_BUILD_DIR)/tests/p2/win32_opengl_probe.exe
P2_WIN32_TEST_DIR := tests/p2/win32
P2_WIN32_TEST_PREREQUISITES = $(MINGW_AMD64_EXAMPLE) $(MINGW_AMD64_LAUNCHER) \
	$(MINGW_AMD64_SAMPLE_TEST) \
	$(MINGW_AMD64_FRONTEND_SAMPLE_PROBE) $(MINGW_I686_FRONTEND_SAMPLE_PROBE) \
	$(MINGW_AMD64_TEST_LAUNCHER) $(MINGW_I686_TEST_LAUNCHER) \
	$(P2_WIN32_IME_CHILD_BINARY) $(P2_WIN32_IME_CONTROL_BINARY) \
	$(P2_WIN32_IME_MOVEMENT_BINARY) \
	$(P2_WIN32_RECONVERSION_HOST) \
	$(P2_WIN32_TRANSPARENCY_BINARY) \
	$(MINGW_AMD64_WGL_PROBE) $(MINGW_I686_WGL_PROBE) \
	$(MINGW_AMD64_PTY_TEST) $(MINGW_AMD64_PTY_HELPER) \
	$(MINGW_AMD64_EMITTER) $(MINGW_I686_EXAMPLE) \
	$(MINGW_I686_LAUNCHER) $(MINGW_I686_SAMPLE_TEST) \
	$(MINGW_I686_PTY_TEST) \
	$(MINGW_I686_PTY_HELPER) $(MINGW_I686_EMITTER)

test-p2: test
	$(MAKE) test-gtk-surrounding-widget test-gtk-ime-video test-xim-capabilities test-wayland-surrounding-compositor
	$(MAKE) test-p2-x11 test-p2-x11-opengl test-p2-opengl test-p2-win32

test-p2-x11-opengl: $(X11_OPENGL_COMPONENT_TEST_BINARY)
	@if [ -z "$${DISPLAY:-}" ]; then \
		printf '%s\n' 'SKIP: P2 X11 OpenGL component probe (DISPLAY is undefined)'; \
	else \
		ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 \
			$(X11_OPENGL_COMPONENT_TEST_BINARY) native; \
	fi

test-p2-opengl: $(OPENGL_RUNTIME_TEST_BINARY)
	@if [ -z "$${DISPLAY:-}" ]; then \
		printf '%s\n' 'SKIP: P2 OpenGL physical-X11 probe (DISPLAY is undefined)'; \
	else \
		ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 \
			$(OPENGL_RUNTIME_TEST_BINARY) egl && \
		ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 \
			$(OPENGL_RUNTIME_TEST_BINARY) glx; \
	fi

test-p2-x11: $(P2_X11_IME_TEST_BINARY) $(P2_X11_IME_CHILD_BINARY) $(EXAMPLE_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 \
		UBSAN_OPTIONS=halt_on_error=1 \
		$(P2_X11_IME_TEST_BINARY) \
		$(abspath $(EXAMPLE_BINARY)) \
		$(abspath $(P2_X11_IME_CHILD_BINARY))

test-p2-win32: $(P2_WIN32_TEST_PREREQUISITES)
	$(MAKE) conpty-runtime-assets
	cd $(P2_WIN32_TEST_DIR) && npm ci --ignore-scripts && \
		BOXRIG_P2_WIN32_SOURCE_DIR="$(abspath .)" npm test

test-p2-win32: conpty-runtime-assets \
	$(MINGW_AMD64_NOTIFICATION_EXAMPLE) $(MINGW_I686_NOTIFICATION_EXAMPLE) \
	$(MINGW_AMD64_SHUTDOWN_PROBE_EXAMPLE) $(MINGW_I686_SHUTDOWN_PROBE_EXAMPLE) \
	$(MINGW_AMD64_IME_MOVEMENT_PROBE_EXAMPLE) $(MINGW_I686_IME_MOVEMENT_PROBE_EXAMPLE)

test-gtk3-gestament: $(GTK3_EXAMPLE_BINARY) $(PTY_HELPER_BINARY) \
		$(GTK3_CLIPBOARD_PEER_BINARY) $(GTK3_GESTAMENT_INSTALL_STAMP)
	cd $(GTK3_GESTAMENT_TEST_DIR) && \
		BOXRIG_GTK3_SAMPLE="$(abspath $(GTK3_EXAMPLE_BINARY))" \
		BOXRIG_GTK3_PTY_HELPER="$(abspath $(PTY_HELPER_BINARY))" \
		BOXRIG_GTK3_CLIPBOARD_PEER="$(abspath $(GTK3_CLIPBOARD_PEER_BINARY))" \
		npm test

$(GTK3_GESTAMENT_INSTALL_STAMP): $(GTK3_GESTAMENT_PACKAGE_FILES)
	cd $(GTK3_GESTAMENT_TEST_DIR) && npm ci --ignore-scripts
	test -f $@

$(P2_X11_IME_TEST_BINARY): tests/p2/test_x11_ime.c tests/x11_video.h tests/p2/rules.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/p2
	$(CC) $(CPPFLAGS) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) \
		$(XTEST_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) \
		$< $(X11_LIBS) $(XTEST_LIBS) $(SANITIZERS) -o $@

$(P2_X11_IME_CHILD_BINARY): tests/p2/x11_ime_child.c tests/p2/rules.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/p2
	$(CC) $(CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) $< $(SANITIZERS) -o $@

$(P2_WIN32_IME_CHILD_BINARY): tests/p2/win32_ime_child.c tests/p2/rules.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests/p2
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) $< -municode -o $@

$(P2_WIN32_IME_CONTROL_BINARY): tests/p2/win32_ime_control.c \
		tests/p2/win32_reconversion_control.h tests/p2/rules.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests/p2
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) $< -limm32 -luser32 -o $@

$(P2_WIN32_IME_MOVEMENT_BINARY): $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h \
		tests/p2/win32_ime_placement_probe.c $(MINGW_AMD64_EXAMPLE_RESOURCE) \
		$(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_AMD64_WIN32_LIBRARY) \
		$(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) \
		$(MINGW_AMD64_LIBRARY) $(CONPTY_HEADER) \
		tests/p2/rules.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/boxrig_term/win32/amd64
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) \
		tests/p2/win32_ime_placement_probe.c $(MINGW_AMD64_EXAMPLE_RESOURCE) \
		$(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) \
		$(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) \
		-municode -mwindows \
		$(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) \
		-ladvapi32 -Wl,--wrap=boxrig_win32_input_adapter_create \
		-Wl,--wrap=boxrig_win32_input_adapter_synchronize_candidate \
		-Wl,--wrap=boxrig_win32_input_adapter_resynchronize_candidate -lcomctl32 -o $@

$(P2_WIN32_RECONVERSION_HOST): tests/p2/win32_reconversion_host.c \
		tests/p2/win32_reconversion_control.h \
		$(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) \
		$(MINGW_AMD64_LIBRARY) tests/p2/rules.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests/p2
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_WIN32_LIBRARY) \
		$(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode \
		-mwindows $(WIN32_RENDERER_LIBS) -limm32 -luser32 -lshell32 -o $@

$(MINGW_I686_RECONVERSION_HOST): tests/p2/win32_reconversion_host.c \
		tests/p2/win32_reconversion_control.h \
		$(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) \
		$(MINGW_I686_LIBRARY) tests/p2/rules.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests/p2
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_WIN32_LIBRARY) \
		$(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode \
		-mwindows $(WIN32_RENDERER_LIBS) -limm32 -luser32 -lshell32 -o $@

$(P2_WIN32_TRANSPARENCY_RESOURCE): tests/p2/win32_transparency.rc \
	tests/p2/win32_transparency.manifest tests/p2/rules.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests/p2
	$(MINGW_AMD64_WINDRES) $(CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $< -o $@

$(P2_WIN32_TRANSPARENCY_BINARY): tests/p2/win32_transparency_host.c \
	$(P2_WIN32_TRANSPARENCY_RESOURCE) $(MINGW_AMD64_WIN32_LIBRARY) \
	$(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/p2/rules.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests/p2
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $< $(P2_WIN32_TRANSPARENCY_RESOURCE) \
		$(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) \
		$(MINGW_AMD64_LIBRARY) \
		-municode -mwindows $(WIN32_TRANSPARENCY_LIBS) -ldwmapi -limm32 -o $@

$(MINGW_AMD64_WGL_PROBE): tests/p2/win32_opengl_probe.c tests/win32/wgl_surface_fixture.c \
		src/win32_opengl/surface_private.h include/boxrig/win32/wgl.h include/boxrig/win32/opengl.h \
		$(MINGW_AMD64_WGL_LIBRARY) $(MINGW_AMD64_OGL_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) \
		$(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/p2/rules.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests/p2
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_PROBE_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) tests/p2/win32_opengl_probe.c tests/win32/wgl_surface_fixture.c \
		$(MINGW_AMD64_WGL_LIBRARY) $(MINGW_AMD64_OGL_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) \
		$(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -lopengl32 -lm -Wl,--wrap=boxrig_win32_renderer_create -o $@

$(MINGW_I686_WGL_PROBE): tests/p2/win32_opengl_probe.c tests/win32/wgl_surface_fixture.c \
		src/win32_opengl/surface_private.h include/boxrig/win32/wgl.h include/boxrig/win32/opengl.h \
		$(MINGW_I686_WGL_LIBRARY) $(MINGW_I686_OGL_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) \
		$(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/p2/rules.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests/p2
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_PROBE_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) tests/p2/win32_opengl_probe.c tests/win32/wgl_surface_fixture.c \
		$(MINGW_I686_WGL_LIBRARY) $(MINGW_I686_OGL_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) \
		$(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -lopengl32 -lm -Wl,--wrap=boxrig_win32_renderer_create -o $@

$(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_ogl.exe: $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h tests/win32/opengl_sample.c  $(MINGW_AMD64_EXAMPLE_RESOURCE) $(MINGW_AMD64_WGL_LIBRARY) $(MINGW_AMD64_OGL_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(CONPTY_HEADER) tests/p2/rules.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TERM_ENABLE_OPENGL $(WIN32_EXAMPLE_SOURCES) tests/win32/opengl_sample.c  $(MINGW_AMD64_EXAMPLE_RESOURCE) $(MINGW_AMD64_WGL_LIBRARY) $(MINGW_AMD64_OGL_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -lcomctl32 -lopengl32 -ladvapi32 -Wl,--wrap=boxrig_term_win32_run -Wl,--wrap=boxrig_win32_opengl_terminal_component_create_child  -lcomctl32 -o $@
test-p2-win32: $(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_ogl.exe

$(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_ogl_ime_probe.exe: $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h tests/win32/opengl_sample.c tests/p2/win32_ime_placement_probe.c $(MINGW_AMD64_EXAMPLE_RESOURCE) $(MINGW_AMD64_WGL_LIBRARY) $(MINGW_AMD64_OGL_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(CONPTY_HEADER) tests/p2/rules.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TERM_ENABLE_OPENGL $(WIN32_EXAMPLE_SOURCES) tests/win32/opengl_sample.c tests/p2/win32_ime_placement_probe.c $(MINGW_AMD64_EXAMPLE_RESOURCE) $(MINGW_AMD64_WGL_LIBRARY) $(MINGW_AMD64_OGL_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -lcomctl32 -lopengl32 -ladvapi32 -Wl,--wrap=boxrig_term_win32_run -Wl,--wrap=boxrig_win32_opengl_terminal_component_create_child -Wl,--wrap=boxrig_win32_input_adapter_create -Wl,--wrap=boxrig_win32_input_adapter_synchronize_candidate -Wl,--wrap=boxrig_win32_input_adapter_resynchronize_candidate -lcomctl32 -o $@
test-p2-win32: $(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_ogl_ime_probe.exe

$(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_ogl.exe: $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h tests/win32/opengl_sample.c  $(MINGW_I686_EXAMPLE_RESOURCE) $(MINGW_I686_WGL_LIBRARY) $(MINGW_I686_OGL_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(CONPTY_HEADER) tests/p2/rules.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TERM_ENABLE_OPENGL $(WIN32_EXAMPLE_SOURCES) tests/win32/opengl_sample.c  $(MINGW_I686_EXAMPLE_RESOURCE) $(MINGW_I686_WGL_LIBRARY) $(MINGW_I686_OGL_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -lcomctl32 -lopengl32 -ladvapi32 -Wl,--wrap=boxrig_term_win32_run -Wl,--wrap=boxrig_win32_opengl_terminal_component_create_child  -lcomctl32 -o $@
test-p2-win32: $(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_ogl.exe

$(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_ogl_ime_probe.exe: $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h tests/win32/opengl_sample.c tests/p2/win32_ime_placement_probe.c $(MINGW_I686_EXAMPLE_RESOURCE) $(MINGW_I686_WGL_LIBRARY) $(MINGW_I686_OGL_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(CONPTY_HEADER) tests/p2/rules.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TERM_ENABLE_OPENGL $(WIN32_EXAMPLE_SOURCES) tests/win32/opengl_sample.c tests/p2/win32_ime_placement_probe.c $(MINGW_I686_EXAMPLE_RESOURCE) $(MINGW_I686_WGL_LIBRARY) $(MINGW_I686_OGL_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -lcomctl32 -lopengl32 -ladvapi32 -Wl,--wrap=boxrig_term_win32_run -Wl,--wrap=boxrig_win32_opengl_terminal_component_create_child -Wl,--wrap=boxrig_win32_input_adapter_create -Wl,--wrap=boxrig_win32_input_adapter_synchronize_candidate -Wl,--wrap=boxrig_win32_input_adapter_resynchronize_candidate -lcomctl32 -o $@
test-p2-win32: $(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_ogl_ime_probe.exe

test-p2-win32: test-win32-sdk $(MINGW_AMD64_BUILD_DIR)/tests/test_pty_runtime.exe $(MINGW_I686_BUILD_DIR)/tests/test_pty_runtime.exe
