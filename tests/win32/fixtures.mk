MINGW_AMD64_CORE_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_terminal.exe
MINGW_I686_CORE_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_terminal.exe
MINGW_AMD64_GRAPHICS_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_graphics.exe
MINGW_I686_GRAPHICS_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_graphics.exe
MINGW_AMD64_UI_PLATFORM_FIXTURE_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_ui_platform_fixture.exe
MINGW_I686_UI_PLATFORM_FIXTURE_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_ui_platform_fixture.exe
MINGW_AMD64_COMPONENT_FIXTURE_TEST := \
	$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_component_fixture.exe
MINGW_I686_COMPONENT_FIXTURE_TEST := \
	$(MINGW_I686_BUILD_DIR)/tests/test_win32_component_fixture.exe

MINGW_AMD64_RENDERER_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_renderer.exe
MINGW_I686_RENDERER_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_win32_renderer.exe
MINGW_AMD64_OPACITY_NATIVE_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_opacity_native.exe
MINGW_I686_OPACITY_NATIVE_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_win32_opacity_native.exe
MINGW_AMD64_HOST_TRANSPARENCY_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_host_transparency.exe
MINGW_I686_HOST_TRANSPARENCY_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_win32_host_transparency.exe
MINGW_AMD64_TRANSPARENCY_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_transparency.exe
MINGW_I686_TRANSPARENCY_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_win32_transparency.exe
MINGW_AMD64_EVENT_LOOP_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_event_loop.exe
MINGW_I686_EVENT_LOOP_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_win32_event_loop.exe
MINGW_AMD64_HOST_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_host_adapter.exe
MINGW_I686_HOST_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_win32_host_adapter.exe
MINGW_AMD64_INPUT_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_input_adapter.exe
MINGW_I686_INPUT_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_win32_input_adapter.exe
MINGW_AMD64_COMPONENT_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_component.exe
MINGW_I686_COMPONENT_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_win32_component.exe

MINGW_AMD64_SHUTDOWN_PROBE_EXAMPLE := $(MINGW_AMD64_BUILD_DIR)/boxrig-win32-shutdown-probe.exe
MINGW_I686_SHUTDOWN_PROBE_EXAMPLE := $(MINGW_I686_BUILD_DIR)/boxrig-win32-shutdown-probe.exe
MINGW_AMD64_IME_MOVEMENT_PROBE_EXAMPLE := $(MINGW_AMD64_BUILD_DIR)/boxrig-win32-ime-movement-probe.exe
MINGW_I686_IME_MOVEMENT_PROBE_EXAMPLE := $(MINGW_I686_BUILD_DIR)/boxrig-win32-ime-movement-probe.exe

MINGW_AMD64_TEST_LAUNCHER := $(MINGW_AMD64_BUILD_DIR)/boxrig_term_launcher.exe
MINGW_I686_TEST_LAUNCHER := $(MINGW_I686_BUILD_DIR)/boxrig_term_launcher.exe
MINGW_AMD64_SAMPLE_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_sample.exe
MINGW_I686_SAMPLE_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_win32_sample.exe
MINGW_AMD64_NOTIFICATION_EXAMPLE := $(MINGW_AMD64_BUILD_DIR)/boxrig-win32-notification-test.exe
MINGW_I686_NOTIFICATION_EXAMPLE := $(MINGW_I686_BUILD_DIR)/boxrig-win32-notification-test.exe

$(MINGW_AMD64_EXAMPLE) $(MINGW_I686_EXAMPLE) \
	$(MINGW_AMD64_SHUTDOWN_PROBE_EXAMPLE) $(MINGW_I686_SHUTDOWN_PROBE_EXAMPLE) \
	$(MINGW_AMD64_NOTIFICATION_EXAMPLE) $(MINGW_I686_NOTIFICATION_EXAMPLE): \
	include/boxrig/ui/scrollbar.h \
	include/boxrig/win32/event.h

$(MINGW_AMD64_INPUT_TEST) $(MINGW_I686_INPUT_TEST): src/ui/input_control.h

$(MINGW_AMD64_CORE_TEST): tests/test_terminal.c tests/win32/fixtures.mk $(MINGW_AMD64_LIBRARY) tests/win32/core_target.h $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_AMD64_CORE_CPPFLAGS) -include tests/win32/core_target.h $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_LIBRARY) $(MINGW_AMD64_CORE_LDFLAGS) -o $@

$(MINGW_I686_CORE_TEST): tests/test_terminal.c tests/win32/fixtures.mk $(MINGW_I686_LIBRARY) tests/win32/core_target.h $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_I686_CORE_CPPFLAGS) -include tests/win32/core_target.h $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_LIBRARY) $(MINGW_I686_CORE_LDFLAGS) -o $@

$(MINGW_AMD64_GRAPHICS_TEST): tests/test_graphics.c tests/win32/fixtures.mk $(MINGW_AMD64_LIBRARY) tests/win32/core_target.h $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_AMD64_CORE_CPPFLAGS) -include tests/win32/core_target.h $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_LIBRARY) $(MINGW_AMD64_CORE_LDFLAGS) -o $@

$(MINGW_I686_GRAPHICS_TEST): tests/test_graphics.c tests/win32/fixtures.mk $(MINGW_I686_LIBRARY) tests/win32/core_target.h $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_I686_CORE_CPPFLAGS) -include tests/win32/core_target.h $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_LIBRARY) $(MINGW_I686_CORE_LDFLAGS) -o $@

$(MINGW_AMD64_UI_PLATFORM_FIXTURE_TEST): \
		tests/test_ui_platform_fixture.c $(MINGW_AMD64_WIN32_LIBRARY) \
		$(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) \
		$(MINGW_AMD64_LIBRARY) \
		tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TEST_FRONTEND_WIN32 $< \
		$(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) \
		$(MINGW_AMD64_UI_LIBRARY) \
		$(MINGW_AMD64_LIBRARY) \
		$(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) \
		$(WIN32_TRANSPARENCY_LIBS) -ladvapi32 -o $@

$(MINGW_I686_UI_PLATFORM_FIXTURE_TEST): \
		tests/test_ui_platform_fixture.c $(MINGW_I686_WIN32_LIBRARY) \
		$(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) \
		$(MINGW_I686_LIBRARY) \
		tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TEST_FRONTEND_WIN32 $< \
		$(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) \
		$(MINGW_I686_UI_LIBRARY) \
		$(MINGW_I686_LIBRARY) \
		$(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) \
		$(WIN32_TRANSPARENCY_LIBS) -ladvapi32 -o $@

$(MINGW_AMD64_COMPONENT_FIXTURE_TEST): \
		tests/win32/test_win32_component_fixture.c \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(FRONTEND_COMPONENT_FIXTURE_HEADER) $(MINGW_AMD64_WIN32_LIBRARY) \
		$(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) \
		tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) \
		tests/win32/test_win32_component_fixture.c \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) \
		$(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -o $@

$(MINGW_I686_COMPONENT_FIXTURE_TEST): \
		tests/win32/test_win32_component_fixture.c \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(FRONTEND_COMPONENT_FIXTURE_HEADER) $(MINGW_I686_WIN32_LIBRARY) \
		$(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) \
		tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) \
		tests/win32/test_win32_component_fixture.c \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) \
		$(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -o $@

$(MINGW_AMD64_RENDERER_TEST): tests/win32/test_win32_renderer.c src/win32/renderer_private.h $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Isrc/win32 $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_win32_renderer.c $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -Wl,--wrap=boxrig_win32_renderer_create -o $@

$(MINGW_I686_RENDERER_TEST): tests/win32/test_win32_renderer.c src/win32/renderer_private.h $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Isrc/win32 $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_win32_renderer.c $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -Wl,--wrap=boxrig_win32_renderer_create -o $@

$(MINGW_AMD64_HOST_TRANSPARENCY_TEST): tests/win32/test_win32_host_transparency.c include/boxrig/win32/host_transparency.h $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_TRANSPARENCY_LIBS) -o $@

$(MINGW_I686_HOST_TRANSPARENCY_TEST): tests/win32/test_win32_host_transparency.c include/boxrig/win32/host_transparency.h $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_TRANSPARENCY_LIBS) -o $@

# Layered child windows require the Windows 8 compatibility manifest on Windows.
$(MINGW_AMD64_TRANSPARENCY_TEST): tests/win32/test_win32_transparency.c src/win32/transparency_private.h $(MINGW_AMD64_BUILD_DIR)/tests/basic_ui_manifest.o tests/win32/fixtures.mk $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Isrc/win32 $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_win32_transparency.c $(MINGW_AMD64_BUILD_DIR)/tests/basic_ui_manifest.o $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_TRANSPARENCY_LIBS) -o $@

$(MINGW_I686_TRANSPARENCY_TEST): tests/win32/test_win32_transparency.c src/win32/transparency_private.h $(MINGW_I686_BUILD_DIR)/tests/basic_ui_manifest.o tests/win32/fixtures.mk $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Isrc/win32 $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_win32_transparency.c $(MINGW_I686_BUILD_DIR)/tests/basic_ui_manifest.o $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_TRANSPARENCY_LIBS) -o $@

$(MINGW_AMD64_EVENT_LOOP_TEST): tests/win32/test_win32_event_loop.c $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_win32_event_loop.c $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -ladvapi32 -o $@

$(MINGW_I686_EVENT_LOOP_TEST): tests/win32/test_win32_event_loop.c $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_win32_event_loop.c $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -ladvapi32 -o $@

$(MINGW_AMD64_HOST_TEST): tests/win32/test_win32_host_adapter.c src/win32/host_private.h $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Isrc/win32 $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_win32_host_adapter.c $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_HOST_LIBS) -o $@

$(MINGW_I686_HOST_TEST): tests/win32/test_win32_host_adapter.c src/win32/host_private.h $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Isrc/win32 $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_win32_host_adapter.c $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_HOST_LIBS) -o $@

$(MINGW_AMD64_INPUT_TEST): tests/win32/test_win32_input_adapter.c tests/editable_fixture.h tests/composition_fixture.h src/win32/input.c include/boxrig/win32/input.h $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(MINGW_IMM_TEST_CPPFLAGS) $(MINGW_CLIPBOARD_TEST_CPPFLAGS) $(MINGW_KEYMAP_TEST_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_win32_input_adapter.c src/win32/input.c $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -limm32 -luser32 -o $@

$(MINGW_I686_INPUT_TEST): tests/win32/test_win32_input_adapter.c tests/editable_fixture.h tests/composition_fixture.h src/win32/input.c include/boxrig/win32/input.h $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(MINGW_IMM_TEST_CPPFLAGS) $(MINGW_CLIPBOARD_TEST_CPPFLAGS) $(MINGW_KEYMAP_TEST_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_win32_input_adapter.c src/win32/input.c $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode -limm32 -luser32 -o $@

$(MINGW_AMD64_COMPONENT_TEST): tests/win32/test_win32_component.c src/win32/renderer_private.h $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -DBOXRIG_TEST_OMIT_OPTIONAL_INTERFACES -Wl,--wrap=boxrig_win32_input_adapter_resynchronize_candidate -Wl,--wrap=boxrig_win32_renderer_create -o $@

$(MINGW_I686_COMPONENT_TEST): tests/win32/test_win32_component.c src/win32/renderer_private.h $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -DBOXRIG_TEST_OMIT_OPTIONAL_INTERFACES -Wl,--wrap=boxrig_win32_input_adapter_resynchronize_candidate -Wl,--wrap=boxrig_win32_renderer_create -o $@

$(MINGW_AMD64_SHUTDOWN_PROBE_EXAMPLE): $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h tests/win32/shutdown_probe.c $(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(CONPTY_HEADER) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) tests/win32/shutdown_probe.c $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -ladvapi32 -Wl,--wrap=boxrig_win32_input_adapter_process_message -Wl,--wrap=boxrig_win32_input_adapter_destroy -lcomctl32 -o $@

$(MINGW_I686_SHUTDOWN_PROBE_EXAMPLE): $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h tests/win32/shutdown_probe.c $(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(CONPTY_HEADER) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) tests/win32/shutdown_probe.c $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -ladvapi32 -Wl,--wrap=boxrig_win32_input_adapter_process_message -Wl,--wrap=boxrig_win32_input_adapter_destroy -lcomctl32 -o $@

$(MINGW_AMD64_IME_MOVEMENT_PROBE_EXAMPLE): $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h tests/win32/ime_movement_probe.c $(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(CONPTY_HEADER) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) tests/win32/ime_movement_probe.c $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -ladvapi32 -Wl,--wrap=boxrig_win32_terminal_component_resynchronize_ime_placement -lcomctl32 -o $@

$(MINGW_I686_IME_MOVEMENT_PROBE_EXAMPLE): $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h tests/win32/ime_movement_probe.c $(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(CONPTY_HEADER) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) tests/win32/ime_movement_probe.c $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -ladvapi32 -Wl,--wrap=boxrig_win32_terminal_component_resynchronize_ime_placement -lcomctl32 -o $@

$(MINGW_AMD64_NOTIFICATION_EXAMPLE): $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h src/win32/host.c src/win32/host_private.h tests/win32/fake_shell_notify_icon.c $(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(CONPTY_HEADER) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) -DBOXRIG_WIN32_SHELL_NOTIFY_ICON=boxrig_test_Shell_NotifyIconW -Isrc/win32 $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) src/win32/host.c tests/win32/fake_shell_notify_icon.c $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -ladvapi32 -lcomctl32 -o $@

$(MINGW_I686_NOTIFICATION_EXAMPLE): $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h src/win32/host.c src/win32/host_private.h tests/win32/fake_shell_notify_icon.c $(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(CONPTY_HEADER) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) -DBOXRIG_WIN32_SHELL_NOTIFY_ICON=boxrig_test_Shell_NotifyIconW -Isrc/win32 $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) src/win32/host.c tests/win32/fake_shell_notify_icon.c $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -ladvapi32 -lcomctl32 -o $@

$(MINGW_AMD64_TEST_LAUNCHER): examples/boxrig_term/win32/console_launcher.c tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< -municode -o $@

$(MINGW_I686_TEST_LAUNCHER): examples/boxrig_term/win32/console_launcher.c tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)
	$(MINGW_I686_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< -municode -o $@

$(MINGW_AMD64_SAMPLE_TEST): tests/win32/test_win32_sample.c \
		$(FRONTEND_SAMPLE_SCENARIO_HEADER) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< -municode -lgdi32 -luser32 -o $@

$(MINGW_I686_SAMPLE_TEST): tests/win32/test_win32_sample.c \
		$(FRONTEND_SAMPLE_SCENARIO_HEADER) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< -municode -lgdi32 -luser32 -o $@

.PHONY: win32-core-drivers test-win32-core-artifacts
win32-core-drivers: $(MINGW_AMD64_CORE_TEST) $(MINGW_I686_CORE_TEST) \
	$(MINGW_AMD64_GRAPHICS_TEST) $(MINGW_I686_GRAPHICS_TEST) \
	$(MINGW_AMD64_BUILD_DIR)/tests/test_custom_ui.exe \
	$(MINGW_I686_BUILD_DIR)/tests/test_custom_ui.exe

$(MINGW_AMD64_BUILD_DIR)/tests/test_custom_ui.exe: \
		tests/test_custom_ui.c tests/win32/core_target.h tests/win32/fixtures.mk \
		$(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) \
		src/build-config.mk | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) \
		$(MINGW_AMD64_CORE_CPPFLAGS) -include tests/win32/core_target.h \
		$(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_UI_LIBRARY) \
		$(MINGW_AMD64_LIBRARY) $(MINGW_AMD64_CORE_LDFLAGS) -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_custom_ui.exe: \
		tests/test_custom_ui.c tests/win32/core_target.h tests/win32/fixtures.mk \
		$(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) \
		src/build-config.mk | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) \
		$(MINGW_I686_CORE_CPPFLAGS) -include tests/win32/core_target.h \
		$(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_UI_LIBRARY) \
		$(MINGW_I686_LIBRARY) $(MINGW_I686_CORE_LDFLAGS) -o $@

test-win32-core-artifacts: win32-core-drivers
	sh tests/win32/check_core_pe.sh x86_64-w64-mingw32-objdump amd64 \
		$(BUILD_DIR)/test-results/win32-core/amd64 \
		$(MINGW_AMD64_CORE_TEST) $(MINGW_AMD64_GRAPHICS_TEST) \
		$(MINGW_AMD64_BUILD_DIR)/tests/test_custom_ui.exe
	sh tests/win32/check_core_pe.sh i686-w64-mingw32-objdump i686 \
		$(BUILD_DIR)/test-results/win32-core/i686 \
		$(MINGW_I686_CORE_TEST) $(MINGW_I686_GRAPHICS_TEST) \
		$(MINGW_I686_BUILD_DIR)/tests/test_custom_ui.exe

$(MINGW_AMD64_BUILD_DIR)/tests/basic_ui_manifest.o: \
		tests/win32/basic_ui.rc tests/win32/basic_ui.manifest \
		tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_WINDRES) -Itests/win32 $< -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_basic_ui.exe: \
		tests/win32/test_win32_component_fixture.c tests/win32/base_directwrite.c \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) $(FRONTEND_COMPONENT_FIXTURE_HEADER) \
		$(MINGW_AMD64_BUILD_DIR)/tests/basic_ui_manifest.o \
		src/win32/renderer_private.h tests/win32/fixtures.mk $(MINGW_AMD64_WIN32_LIBRARY) \
		$(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) -Isrc/win32 \
		$(MINGW_CPPFLAGS) -DWINVER=0x0600 -D_WIN32_WINNT=0x0600 \
		-DNTDDI_VERSION=0x06000200 $(CFLAGS) $(PROJECT_CFLAGS) \
		tests/win32/test_win32_component_fixture.c tests/win32/base_directwrite.c \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(MINGW_AMD64_BUILD_DIR)/tests/basic_ui_manifest.o \
		$(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) \
		$(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) \
		-Wl,--major-os-version,6,--minor-os-version,0 \
		-Wl,--major-subsystem-version,6,--minor-subsystem-version,0 \
		-Wl,--wrap=boxrig_win32_renderer_create -o $@

$(MINGW_I686_BUILD_DIR)/tests/basic_ui_manifest.o: \
		tests/win32/basic_ui.rc tests/win32/basic_ui.manifest \
		tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_WINDRES) -Itests/win32 $< -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_basic_ui.exe: \
		tests/win32/test_win32_component_fixture.c tests/win32/base_directwrite.c \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) $(FRONTEND_COMPONENT_FIXTURE_HEADER) \
		$(MINGW_I686_BUILD_DIR)/tests/basic_ui_manifest.o \
		src/win32/renderer_private.h tests/win32/fixtures.mk $(MINGW_I686_WIN32_LIBRARY) \
		$(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) -Isrc/win32 \
		$(MINGW_CPPFLAGS) -DWINVER=0x0600 -D_WIN32_WINNT=0x0600 \
		-DNTDDI_VERSION=0x06000200 $(CFLAGS) $(PROJECT_CFLAGS) \
		tests/win32/test_win32_component_fixture.c tests/win32/base_directwrite.c \
		$(FRONTEND_COMPONENT_FIXTURE_SOURCES) \
		$(MINGW_I686_BUILD_DIR)/tests/basic_ui_manifest.o \
		$(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) \
		$(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) \
		-Wl,--major-os-version,6,--minor-os-version,0 \
		-Wl,--major-subsystem-version,6,--minor-subsystem-version,0 \
		-Wl,--wrap=boxrig_win32_renderer_create -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_legacy_host.exe: \
		tests/win32/test_win32_legacy_host.c src/win32/transparency_private.h \
		$(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) \
		$(MINGW_AMD64_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) -Isrc/win32 \
		$(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< \
		$(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) \
		$(MINGW_AMD64_LIBRARY) $(WIN32_TRANSPARENCY_LIBS) -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_legacy_host.exe: \
		tests/win32/test_win32_legacy_host.c src/win32/transparency_private.h \
		$(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) \
		$(MINGW_I686_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) -Isrc/win32 \
		$(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< \
		$(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) \
		$(MINGW_I686_LIBRARY) $(WIN32_TRANSPARENCY_LIBS) -o $@

.PHONY: win32-ui-drivers test-win32-ui-artifacts
win32-ui-drivers: $(MINGW_AMD64_BUILD_DIR)/tests/test_basic_ui.exe \
	$(MINGW_I686_BUILD_DIR)/tests/test_basic_ui.exe \
	$(MINGW_AMD64_BUILD_DIR)/tests/test_legacy_host.exe \
	$(MINGW_I686_BUILD_DIR)/tests/test_legacy_host.exe \
	$(MINGW_AMD64_HOST_TEST) $(MINGW_I686_HOST_TEST)

test-win32-ui-artifacts: win32-ui-drivers
	sh tests/win32/check_ui_pe.sh x86_64-w64-mingw32-objdump amd64 \
		$(BUILD_DIR)/test-results/win32-ui/amd64 \
		$(MINGW_AMD64_BUILD_DIR)/tests/test_basic_ui.exe \
		$(MINGW_AMD64_BUILD_DIR)/tests/test_legacy_host.exe $(MINGW_AMD64_HOST_TEST)
	sh tests/win32/check_ui_pe.sh i686-w64-mingw32-objdump i686 \
		$(BUILD_DIR)/test-results/win32-ui/i686 \
		$(MINGW_I686_BUILD_DIR)/tests/test_basic_ui.exe \
		$(MINGW_I686_BUILD_DIR)/tests/test_legacy_host.exe $(MINGW_I686_HOST_TEST)

$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_opengl_component_fixture.exe: tests/win32/test_win32_component_fixture.c $(FRONTEND_COMPONENT_FIXTURE_SOURCES) $(FRONTEND_COMPONENT_FIXTURE_HEADER) $(MINGW_AMD64_WGL_LIBRARY) $(MINGW_AMD64_OGL_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TEST_OPENGL_COMPONENT tests/win32/test_win32_component_fixture.c $(FRONTEND_COMPONENT_FIXTURE_SOURCES) $(MINGW_AMD64_WGL_LIBRARY) $(MINGW_AMD64_OGL_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -lcomctl32 -lopengl32 -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_win32_opengl_component_fixture.exe: tests/win32/test_win32_component_fixture.c $(FRONTEND_COMPONENT_FIXTURE_SOURCES) $(FRONTEND_COMPONENT_FIXTURE_HEADER) $(MINGW_I686_WGL_LIBRARY) $(MINGW_I686_OGL_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TEST_OPENGL_COMPONENT tests/win32/test_win32_component_fixture.c $(FRONTEND_COMPONENT_FIXTURE_SOURCES) $(MINGW_I686_WGL_LIBRARY) $(MINGW_I686_OGL_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -lcomctl32 -lopengl32 -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_opengl_component.exe: tests/win32/test_win32_opengl_component.c tests/win32/opengl_component_capture.h src/win32_opengl/component_private.h $(MINGW_AMD64_WGL_LIBRARY) $(MINGW_AMD64_OGL_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_WGL_LIBRARY) $(MINGW_AMD64_OGL_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -lcomctl32 -lopengl32 -Wl,--wrap=boxrig_wgl_resolve_procedure -Wl,--wrap=boxrig_wgl_surface_create -Wl,--wrap=boxrig_wgl_surface_make_current -Wl,--wrap=boxrig_wgl_surface_swap -Wl,--wrap=boxrig_win32_input_adapter_create -Wl,--wrap=boxrig_ogl_renderer_lifecycle_create -Wl,--wrap=boxrig_win32_renderer_create -Wl,--wrap=boxrig_wgl_surface_get_info -Wl,--wrap=boxrig_ogl_renderer_create_with_win32_font -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_win32_opengl_component.exe: tests/win32/test_win32_opengl_component.c tests/win32/opengl_component_capture.h src/win32_opengl/component_private.h $(MINGW_I686_WGL_LIBRARY) $(MINGW_I686_OGL_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_WGL_LIBRARY) $(MINGW_I686_OGL_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -lcomctl32 -lopengl32 -Wl,--wrap=boxrig_wgl_resolve_procedure -Wl,--wrap=boxrig_wgl_surface_create -Wl,--wrap=boxrig_wgl_surface_make_current -Wl,--wrap=boxrig_wgl_surface_swap -Wl,--wrap=boxrig_win32_input_adapter_create -Wl,--wrap=boxrig_ogl_renderer_lifecycle_create -Wl,--wrap=boxrig_win32_renderer_create -Wl,--wrap=boxrig_wgl_surface_get_info -Wl,--wrap=boxrig_ogl_renderer_create_with_win32_font -o $@

# Keep the renderer-only example responsive while GPU completion is pending.
$(MINGW_AMD64_BUILD_DIR)/tests/test_renderer_example.exe: tests/win32/test_renderer_example.c examples/win32/renderer.c $(MINGW_AMD64_WGL_LIBRARY) $(MINGW_AMD64_OGL_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_WGL_LIBRARY) $(MINGW_AMD64_OGL_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -lcomctl32 -lopengl32 -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_renderer_example.exe: tests/win32/test_renderer_example.c examples/win32/renderer.c $(MINGW_I686_WGL_LIBRARY) $(MINGW_I686_OGL_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/win32/fixtures.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_WGL_LIBRARY) $(MINGW_I686_OGL_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -lcomctl32 -lopengl32 -o $@

.PHONY: test-win32-renderer-example
test: test-win32-renderer-example
test-win32-renderer-example: $(MINGW_AMD64_BUILD_DIR)/tests/test_renderer_example.exe $(MINGW_I686_BUILD_DIR)/tests/test_renderer_example.exe
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_renderer_example.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_renderer_example.exe)
