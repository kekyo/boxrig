.PHONY: test-win32-alpha-report
test-win32-alpha-report: $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_alpha_report.exe $(MINGW_I686_BUILD_DIR)/tests/test_win32_alpha_report.exe
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_alpha_report.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_win32_alpha_report.exe)

test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_alpha_report.exe $(MINGW_I686_BUILD_DIR)/tests/test_win32_alpha_report.exe

.PHONY: test-win32-transparency-report
test: test-win32-transparency-report
test-win32-transparency-report: $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_transparency_report.exe $(MINGW_I686_BUILD_DIR)/tests/test_win32_transparency_report.exe
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_transparency_report.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_win32_transparency_report.exe)

test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_transparency_report.exe

$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_transparency_report.exe: tests/win32/test_win32_transparency_report.c tests/p2/win32_transparency_host.c $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode $(WIN32_TRANSPARENCY_LIBS) -ldwmapi -limm32 -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_win32_transparency_report.exe: tests/win32/test_win32_transparency_report.c tests/p2/win32_transparency_host.c $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode $(WIN32_TRANSPARENCY_LIBS) -ldwmapi -limm32 -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_alpha_report.exe: tests/win32/test_win32_alpha_report.cpp tests/p2/win32_alpha_feasibility.cpp tests/win32/presentation.mk $(TEST_CONFIG_FILES)
	mkdir -p $(@D)
	x86_64-w64-mingw32-g++ -std=c++20 -Wall -Wextra -Werror -O2 -municode -static -fno-exceptions -fno-rtti $< -lopengl32 -lgdi32 -luser32 -lole32 -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_win32_alpha_report.exe: tests/win32/test_win32_alpha_report.cpp tests/p2/win32_alpha_feasibility.cpp tests/win32/presentation.mk $(TEST_CONFIG_FILES)
	mkdir -p $(@D)
	i686-w64-mingw32-g++ -std=c++20 -Wall -Wextra -Werror -O2 -municode -static -fno-exceptions -fno-rtti $< -lopengl32 -lgdi32 -luser32 -lole32 -o $@

.PHONY: test-win32-startup
test: test-win32-startup
test-win32-startup: $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_startup.exe $(MINGW_I686_BUILD_DIR)/tests/test_win32_startup.exe $(MINGW_AMD64_EXAMPLE) $(MINGW_I686_EXAMPLE)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_startup.exe) "Z:$(abspath $(MINGW_AMD64_EXAMPLE))"
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_win32_startup.exe) "Z:$(abspath $(MINGW_I686_EXAMPLE))"

MINGW_AMD64_PHASE_TRACE_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_phase_trace.exe
MINGW_I686_PHASE_TRACE_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_win32_phase_trace.exe
WIN32_PHASE_TRACE_TEST_SOURCES := tests/win32/test_win32_phase_trace.c examples/boxrig_term/win32/phase_trace.c
WIN32_PHASE_TRACE_TEST_HEADER := examples/boxrig_term/win32/phase_trace.h
$(MINGW_AMD64_PHASE_TRACE_TEST): $(WIN32_PHASE_TRACE_TEST_SOURCES) $(WIN32_PHASE_TRACE_TEST_HEADER) tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_PHASE_TRACE_TEST_SOURCES) -o $@
$(MINGW_I686_PHASE_TRACE_TEST): $(WIN32_PHASE_TRACE_TEST_SOURCES) $(WIN32_PHASE_TRACE_TEST_HEADER) tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_PHASE_TRACE_TEST_SOURCES) -o $@
.PHONY: test-win32-phase-trace
test: test-win32-phase-trace
test-win32-phase-trace: $(MINGW_AMD64_PHASE_TRACE_TEST) $(MINGW_I686_PHASE_TRACE_TEST)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_PHASE_TRACE_TEST))
	$(WINE_RUN) $(abspath $(MINGW_I686_PHASE_TRACE_TEST))

MINGW_AMD64_RENDERER_TRACE_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_renderer_trace.exe
MINGW_I686_RENDERER_TRACE_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_win32_renderer_trace.exe
WIN32_RENDERER_TRACE_TEST_SOURCES := tests/win32/test_win32_renderer_trace.c \
	examples/boxrig_term/win32/renderer_trace.c examples/boxrig_term/win32/phase_trace.c
WIN32_RENDERER_TRACE_TEST_HEADER := examples/boxrig_term/win32/renderer_trace.h \
	examples/boxrig_term/win32/phase_trace.h src/win32/renderer_private.h
$(MINGW_AMD64_RENDERER_TRACE_TEST): $(WIN32_RENDERER_TRACE_TEST_SOURCES) $(WIN32_RENDERER_TRACE_TEST_HEADER) tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_RENDERER_TRACE_TEST_SOURCES) -o $@
$(MINGW_I686_RENDERER_TRACE_TEST): $(WIN32_RENDERER_TRACE_TEST_SOURCES) $(WIN32_RENDERER_TRACE_TEST_HEADER) tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_RENDERER_TRACE_TEST_SOURCES) -o $@
.PHONY: test-win32-renderer-trace
test: test-win32-renderer-trace
test-win32-renderer-trace: $(MINGW_AMD64_RENDERER_TRACE_TEST) $(MINGW_I686_RENDERER_TRACE_TEST)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_RENDERER_TRACE_TEST))
	$(WINE_RUN) $(abspath $(MINGW_I686_RENDERER_TRACE_TEST))

MINGW_AMD64_FIRST_FRAME_FENCE_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_first_frame_fence.exe
MINGW_I686_FIRST_FRAME_FENCE_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_win32_first_frame_fence.exe
WIN32_FIRST_FRAME_FENCE_TEST_SOURCES := tests/win32/test_win32_first_frame_fence.c \
	examples/boxrig_term/win32/first_frame_fence.c
WIN32_FIRST_FRAME_FENCE_TEST_HEADER := examples/boxrig_term/win32/first_frame_fence.h
$(MINGW_AMD64_FIRST_FRAME_FENCE_TEST): $(WIN32_FIRST_FRAME_FENCE_TEST_SOURCES) $(WIN32_FIRST_FRAME_FENCE_TEST_HEADER) tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_FIRST_FRAME_FENCE_TEST_SOURCES) -o $@
$(MINGW_I686_FIRST_FRAME_FENCE_TEST): $(WIN32_FIRST_FRAME_FENCE_TEST_SOURCES) $(WIN32_FIRST_FRAME_FENCE_TEST_HEADER) tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_FIRST_FRAME_FENCE_TEST_SOURCES) -o $@
.PHONY: test-win32-first-frame-fence
test: test-win32-first-frame-fence
test-win32-first-frame-fence: $(MINGW_AMD64_FIRST_FRAME_FENCE_TEST) $(MINGW_I686_FIRST_FRAME_FENCE_TEST)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_FIRST_FRAME_FENCE_TEST))
	$(WINE_RUN) $(abspath $(MINGW_I686_FIRST_FRAME_FENCE_TEST))

.PHONY: test-win32-sample-first-frame-fence test-win32-sample-dpi
test: test-win32-sample-first-frame-fence test-win32-sample-dpi

test-win32-sample-dpi: $(MINGW_AMD64_SAMPLE_TEST) $(MINGW_I686_SAMPLE_TEST)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_SAMPLE_TEST)) --dpi-probe
	$(WINE_RUN) $(abspath $(MINGW_I686_SAMPLE_TEST)) --dpi-probe
test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/first_frame_child.exe $(MINGW_I686_BUILD_DIR)/tests/first_frame_child.exe
$(MINGW_AMD64_BUILD_DIR)/tests/first_frame_child.exe: tests/win32/first_frame_child.c tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< -o $@
$(MINGW_I686_BUILD_DIR)/tests/first_frame_child.exe: tests/win32/first_frame_child.c tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< -o $@
test-win32-sample-first-frame-fence: $(MINGW_AMD64_SAMPLE_TEST) $(MINGW_I686_SAMPLE_TEST) $(MINGW_AMD64_EXAMPLE) $(MINGW_I686_EXAMPLE) $(MINGW_AMD64_BUILD_DIR)/tests/first_frame_child.exe $(MINGW_I686_BUILD_DIR)/tests/first_frame_child.exe
	$(WINE_RUN) $(abspath $(MINGW_AMD64_SAMPLE_TEST)) --first-frame-fence $(abspath $(MINGW_AMD64_EXAMPLE)) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/first_frame_child.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_SAMPLE_TEST)) --first-frame-fence $(abspath $(MINGW_I686_EXAMPLE)) $(abspath $(MINGW_I686_BUILD_DIR)/tests/first_frame_child.exe)

# Win32 application options are also checked without a Windows runtime.
.PHONY: test-win32-arguments
test-win32-arguments: $(BUILD_DIR)/tests/test_win32_arguments
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_win32_arguments: tests/test_win32_arguments.c examples/boxrig_term/win32/arguments.c examples/boxrig_term/win32/arguments.h tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_win32_arguments.c examples/boxrig_term/win32/arguments.c $(SANITIZERS) -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_renderer_cli.exe: tests/win32/test_win32_renderer_cli.c tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CFLAGS) $(PROJECT_CFLAGS) -municode $< -o $@

test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_renderer_cli.exe

$(MINGW_I686_BUILD_DIR)/tests/test_win32_renderer_cli.exe: tests/win32/test_win32_renderer_cli.c tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CFLAGS) $(PROJECT_CFLAGS) -municode $< -o $@

test-p2-win32: $(MINGW_I686_BUILD_DIR)/tests/test_win32_renderer_cli.exe

.PHONY: test-win32-renderer-cli
test: test-win32-renderer-cli
test-win32-renderer-cli: $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_renderer_cli.exe $(MINGW_I686_BUILD_DIR)/tests/test_win32_renderer_cli.exe $(MINGW_AMD64_EXAMPLE) $(MINGW_I686_EXAMPLE) $(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_gl_unavailable.exe $(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_gl_unavailable.exe
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_renderer_cli.exe) "Z:$(abspath $(MINGW_AMD64_EXAMPLE))"
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_win32_renderer_cli.exe) "Z:$(abspath $(MINGW_I686_EXAMPLE))"
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_renderer_cli.exe) "Z:$(abspath $(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_gl_unavailable.exe)" --gl-unavailable
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_win32_renderer_cli.exe) "Z:$(abspath $(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_gl_unavailable.exe)" --gl-unavailable

$(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_gl_unavailable.exe: $(MINGW_AMD64_EXAMPLE) tests/win32/unavailable_opengl_sample.c tests/win32/presentation.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(WIN32_TERM_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) tests/win32/unavailable_opengl_sample.c $(MINGW_AMD64_EXAMPLE_RESOURCE) $(WIN32_TERM_AMD64_RENDERER_LIBRARIES) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) $(WIN32_TERM_RENDERER_LIBS) -ladvapi32 -lcomctl32 -Wl,--wrap=boxrig_win32_opengl_terminal_component_create_child -o $@

$(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_gl_unavailable.exe: $(MINGW_I686_EXAMPLE) tests/win32/unavailable_opengl_sample.c tests/win32/presentation.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(WIN32_TERM_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) tests/win32/unavailable_opengl_sample.c $(MINGW_I686_EXAMPLE_RESOURCE) $(WIN32_TERM_I686_RENDERER_LIBRARIES) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) $(WIN32_TERM_RENDERER_LIBS) -ladvapi32 -lcomctl32 -Wl,--wrap=boxrig_win32_opengl_terminal_component_create_child -o $@

$(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_ime_probe.exe: $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h \
		tests/p2/win32_ime_placement_probe.c $(MINGW_I686_EXAMPLE_RESOURCE) \
		$(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_I686_WIN32_LIBRARY) \
		$(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) \
		$(MINGW_I686_LIBRARY) $(CONPTY_HEADER) \
		tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/boxrig_term/win32/i686
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) \
		tests/p2/win32_ime_placement_probe.c $(MINGW_I686_EXAMPLE_RESOURCE) \
		$(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) \
		$(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) \
		-municode -mwindows \
		$(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) \
		-ladvapi32 -Wl,--wrap=boxrig_win32_input_adapter_create \
		-Wl,--wrap=boxrig_win32_input_adapter_synchronize_candidate \
		-Wl,--wrap=boxrig_win32_input_adapter_resynchronize_candidate -lcomctl32 -o $@

test-p2-win32: $(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_ime_probe.exe

# Layered child windows require the Windows 8 compatibility manifest on Windows.
$(MINGW_AMD64_OPACITY_NATIVE_TEST): tests/win32/test_win32_opacity_native.c include/boxrig/win32/opacity_native.h src/win32/opacity_native_private.h $(MINGW_AMD64_BUILD_DIR)/tests/basic_ui_manifest.o tests/win32/presentation.mk $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Isrc/win32 $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_BUILD_DIR)/tests/basic_ui_manifest.o $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_TRANSPARENCY_LIBS) -o $@

$(MINGW_I686_OPACITY_NATIVE_TEST): tests/win32/test_win32_opacity_native.c include/boxrig/win32/opacity_native.h src/win32/opacity_native_private.h $(MINGW_I686_BUILD_DIR)/tests/basic_ui_manifest.o tests/win32/presentation.mk $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Isrc/win32 $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_BUILD_DIR)/tests/basic_ui_manifest.o $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_TRANSPARENCY_LIBS) -o $@

# Exercise new application policies before the remaining complete regression suite.
# Each sample resolves the console launcher beside its own executable.
.PHONY: test-win32-opacity-policy
test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/boxrig-opacity-unavailable.exe $(MINGW_I686_BUILD_DIR)/boxrig-opacity-unavailable.exe
test-win32-opacity-policy: $(MINGW_AMD64_BUILD_DIR)/boxrig-opacity-unavailable.exe \
	$(MINGW_AMD64_SAMPLE_TEST) $(MINGW_AMD64_EXAMPLE) $(MINGW_AMD64_PTY_HELPER) \
	$(MINGW_AMD64_LAUNCHER) $(MINGW_AMD64_TEST_LAUNCHER) \
	$(MINGW_I686_BUILD_DIR)/boxrig-opacity-unavailable.exe \
	$(MINGW_I686_SAMPLE_TEST) $(MINGW_I686_EXAMPLE) $(MINGW_I686_PTY_HELPER) \
	$(MINGW_I686_LAUNCHER) $(MINGW_I686_TEST_LAUNCHER)
	BOXRIG_TRANSPARENCY_MODE=opaque $(WINE_RUN) $(abspath $(MINGW_AMD64_SAMPLE_TEST)) --background-opacity $(abspath $(MINGW_AMD64_EXAMPLE)) $(abspath $(MINGW_AMD64_PTY_HELPER))
	$(WINE_RUN) $(abspath $(MINGW_AMD64_SAMPLE_TEST)) --fallback-opacity $(abspath $(MINGW_AMD64_BUILD_DIR)/boxrig-opacity-unavailable.exe) $(abspath $(MINGW_AMD64_PTY_HELPER))
	BOXRIG_TRANSPARENCY_MODE=opaque $(WINE_RUN) $(abspath $(MINGW_I686_SAMPLE_TEST)) --background-opacity $(abspath $(MINGW_I686_EXAMPLE)) $(abspath $(MINGW_I686_PTY_HELPER))
	$(WINE_RUN) $(abspath $(MINGW_I686_SAMPLE_TEST)) --fallback-opacity $(abspath $(MINGW_I686_BUILD_DIR)/boxrig-opacity-unavailable.exe) $(abspath $(MINGW_I686_PTY_HELPER))

$(MINGW_AMD64_BUILD_DIR)/boxrig-opacity-unavailable.exe: $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h tests/win32/opacity_unavailable.c $(MINGW_AMD64_EXAMPLE_RESOURCE) $(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(CONPTY_HEADER) tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) tests/win32/opacity_unavailable.c $(MINGW_AMD64_EXAMPLE_RESOURCE) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -ladvapi32 -Wl,--wrap=boxrig_win32_transparency_context_create -Wl,--wrap=boxrig_win32_terminal_component_frame -lcomctl32 -o $@

$(MINGW_I686_BUILD_DIR)/boxrig-opacity-unavailable.exe: $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h tests/win32/opacity_unavailable.c $(MINGW_I686_EXAMPLE_RESOURCE) $(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(CONPTY_HEADER) tests/win32/presentation.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) tests/win32/opacity_unavailable.c $(MINGW_I686_EXAMPLE_RESOURCE) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -ladvapi32 -Wl,--wrap=boxrig_win32_transparency_context_create -Wl,--wrap=boxrig_win32_terminal_component_frame -lcomctl32 -o $@
