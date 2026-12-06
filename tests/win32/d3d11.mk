# Step 20-11 is a private experiment; no installed library acquires DirectX imports.
D3D11_PROTOTYPE_SOURCES := tests/win32/test_d3d11_prototype.c tests/win32/d3d11_prototype.c
D3D11_PROTOTYPE_HEADERS := tests/win32/d3d11_prototype.h src/win32/text_private.h
D3D11_PROTOTYPE_AMD64 := $(MINGW_AMD64_BUILD_DIR)/tests/test_d3d11_prototype.exe
D3D11_PROTOTYPE_I686 := $(MINGW_I686_BUILD_DIR)/tests/test_d3d11_prototype.exe

$(D3D11_PROTOTYPE_AMD64): $(D3D11_PROTOTYPE_SOURCES) $(D3D11_PROTOTYPE_HEADERS) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_PROBE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(D3D11_PROTOTYPE_SOURCES) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -ld3d11 -ld2d1 -ldxguid -o $@

$(D3D11_PROTOTYPE_I686): $(D3D11_PROTOTYPE_SOURCES) $(D3D11_PROTOTYPE_HEADERS) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_PROBE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(D3D11_PROTOTYPE_SOURCES) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -ld3d11 -ld2d1 -ldxguid -o $@

.PHONY: test-d3d11-prototype
test: test-d3d11-prototype
test-d3d11-prototype: $(D3D11_PROTOTYPE_AMD64) $(D3D11_PROTOTYPE_I686)
	$(WINE_RUN) $(abspath $(D3D11_PROTOTYPE_AMD64))
	$(WINE_RUN) $(abspath $(D3D11_PROTOTYPE_I686))

test-p2-win32: $(D3D11_PROTOTYPE_AMD64) $(D3D11_PROTOTYPE_I686)

D3D11_FIXTURE_SOURCES := tests/win32/test_d3d11_renderer.c tests/test_ui_platform_fixture.c tests/color_renderer_fixture.c tests/blink_renderer_fixture.c tests/selection_renderer_fixture.c tests/decoration_integration_fixture.c

D3D11_RENDERER_AMD64 := $(MINGW_AMD64_BUILD_DIR)/tests/test_d3d11_renderer.exe
D3D11_RENDERER_I686 := $(MINGW_I686_BUILD_DIR)/tests/test_d3d11_renderer.exe

$(D3D11_RENDERER_AMD64): $(MINGW_AMD64_BUILD_DIR)/tests/decoration_gdi.o $(D3D11_FIXTURE_SOURCES) tests/color_renderer_fixture.h tests/blink_renderer_fixture.h tests/selection_renderer_fixture.h $(D3D11_AMD64_LIBRARY) $(D3D11_RENDERER_HEADERS) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) -DBOXRIG_TEST_FRONTEND_D3D11 $(MINGW_PROBE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(D3D11_FIXTURE_SOURCES) $(MINGW_AMD64_BUILD_DIR)/tests/decoration_gdi.o $(D3D11_AMD64_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -ld3d11 -ld2d1 -ldxguid -o $@

$(D3D11_RENDERER_I686): $(MINGW_I686_BUILD_DIR)/tests/decoration_gdi.o $(D3D11_FIXTURE_SOURCES) tests/color_renderer_fixture.h tests/blink_renderer_fixture.h tests/selection_renderer_fixture.h $(D3D11_I686_LIBRARY) $(D3D11_RENDERER_HEADERS) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) -DBOXRIG_TEST_FRONTEND_D3D11 $(MINGW_PROBE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(D3D11_FIXTURE_SOURCES) $(MINGW_I686_BUILD_DIR)/tests/decoration_gdi.o $(D3D11_I686_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -ld3d11 -ld2d1 -ldxguid -o $@

.PHONY: test-d3d11-renderer
test: test-d3d11-renderer
test-d3d11-renderer: $(D3D11_RENDERER_AMD64) $(D3D11_RENDERER_I686)
	$(WINE_RUN) $(abspath $(D3D11_RENDERER_AMD64))
	$(WINE_RUN) $(abspath $(D3D11_RENDERER_I686))
test-p2-win32: $(D3D11_RENDERER_AMD64) $(D3D11_RENDERER_I686)

# DirectComposition managed adapter, separate from the borrowed renderer archive.
D3D11_COMPONENT_AMD64 := $(MINGW_AMD64_BUILD_DIR)/tests/test_d3d11_component.exe
D3D11_COMPONENT_I686 := $(MINGW_I686_BUILD_DIR)/tests/test_d3d11_component.exe
$(D3D11_COMPONENT_AMD64): tests/win32/test_d3d11_component.c $(D3D11_MANAGED_AMD64_LIBRARY) $(D3D11_AMD64_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(MINGW_AMD64_BUILD_DIR)/tests/d3d11_completion.o tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_PROBE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_BUILD_DIR)/tests/d3d11_completion.o $(D3D11_MANAGED_AMD64_LIBRARY) $(D3D11_AMD64_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -ld3d11 -ld2d1 -ldxguid -ldcomp -ldwmapi -lcomctl32 -Wl,--wrap=boxrig_dcomp_chain_activity -Wl,--wrap=boxrig_dcomp_chain_buffer -Wl,--wrap=boxrig_dcomp_chain_present -o $@
$(D3D11_COMPONENT_I686): tests/win32/test_d3d11_component.c $(D3D11_MANAGED_I686_LIBRARY) $(D3D11_I686_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(MINGW_I686_BUILD_DIR)/tests/d3d11_completion.o tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_PROBE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_BUILD_DIR)/tests/d3d11_completion.o $(D3D11_MANAGED_I686_LIBRARY) $(D3D11_I686_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -ld3d11 -ld2d1 -ldxguid -ldcomp -ldwmapi -lcomctl32 -Wl,--wrap=boxrig_dcomp_chain_activity -Wl,--wrap=boxrig_dcomp_chain_buffer -Wl,--wrap=boxrig_dcomp_chain_present -o $@
.PHONY: test-d3d11-component
test: test-d3d11-component
test-d3d11-component: $(D3D11_COMPONENT_AMD64) $(D3D11_COMPONENT_I686)
	$(WINE_RUN) $(abspath $(D3D11_COMPONENT_AMD64))
	$(WINE_RUN) $(abspath $(D3D11_COMPONENT_I686))
test-p2-win32: $(D3D11_COMPONENT_AMD64) $(D3D11_COMPONENT_I686)

$(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_d3d11.exe: $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h tests/win32/opengl_sample.c $(MINGW_AMD64_EXAMPLE_RESOURCE) $(D3D11_MANAGED_AMD64_LIBRARY) $(D3D11_AMD64_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(CONPTY_HEADER) tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TEST_D3D11_COMPONENT -DBOXRIG_TERM_ENABLE_D3D11 $(WIN32_EXAMPLE_SOURCES) tests/win32/opengl_sample.c $(MINGW_AMD64_EXAMPLE_RESOURCE) $(D3D11_MANAGED_AMD64_LIBRARY) $(D3D11_AMD64_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -lcomctl32 -ld3d11 -ld2d1 -ldxguid -ldcomp -Wl,--wrap=boxrig_term_win32_run -Wl,--wrap=boxrig_win32_d3d11_terminal_component_create_child -lcomctl32 -o $@
test-p2-win32: $(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_d3d11.exe

$(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_d3d11_ime_probe.exe: $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h tests/win32/opengl_sample.c tests/p2/win32_ime_placement_probe.c $(MINGW_AMD64_EXAMPLE_RESOURCE) $(D3D11_MANAGED_AMD64_LIBRARY) $(D3D11_AMD64_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(CONPTY_HEADER) tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TEST_D3D11_COMPONENT -DBOXRIG_TERM_ENABLE_D3D11 $(WIN32_EXAMPLE_SOURCES) tests/win32/opengl_sample.c tests/p2/win32_ime_placement_probe.c $(MINGW_AMD64_EXAMPLE_RESOURCE) $(D3D11_MANAGED_AMD64_LIBRARY) $(D3D11_AMD64_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -lcomctl32 -ld3d11 -ld2d1 -ldxguid -ldcomp -Wl,--wrap=boxrig_term_win32_run -Wl,--wrap=boxrig_win32_d3d11_terminal_component_create_child -Wl,--wrap=boxrig_win32_input_adapter_create -Wl,--wrap=boxrig_win32_input_adapter_synchronize_candidate -Wl,--wrap=boxrig_win32_input_adapter_resynchronize_candidate -lcomctl32 -o $@
test-p2-win32: $(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_d3d11_ime_probe.exe

$(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_d3d11.exe: $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h tests/win32/opengl_sample.c $(MINGW_I686_EXAMPLE_RESOURCE) $(D3D11_MANAGED_I686_LIBRARY) $(D3D11_I686_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(CONPTY_HEADER) tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TEST_D3D11_COMPONENT -DBOXRIG_TERM_ENABLE_D3D11 $(WIN32_EXAMPLE_SOURCES) tests/win32/opengl_sample.c $(MINGW_I686_EXAMPLE_RESOURCE) $(D3D11_MANAGED_I686_LIBRARY) $(D3D11_I686_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -lcomctl32 -ld3d11 -ld2d1 -ldxguid -ldcomp -Wl,--wrap=boxrig_term_win32_run -Wl,--wrap=boxrig_win32_d3d11_terminal_component_create_child -lcomctl32 -o $@
test-p2-win32: $(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_d3d11.exe

$(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_d3d11_ime_probe.exe: $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h tests/win32/opengl_sample.c tests/p2/win32_ime_placement_probe.c $(MINGW_I686_EXAMPLE_RESOURCE) $(D3D11_MANAGED_I686_LIBRARY) $(D3D11_I686_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(CONPTY_HEADER) tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TEST_D3D11_COMPONENT -DBOXRIG_TERM_ENABLE_D3D11 $(WIN32_EXAMPLE_SOURCES) tests/win32/opengl_sample.c tests/p2/win32_ime_placement_probe.c $(MINGW_I686_EXAMPLE_RESOURCE) $(D3D11_MANAGED_I686_LIBRARY) $(D3D11_I686_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) -lcomctl32 -ld3d11 -ld2d1 -ldxguid -ldcomp -Wl,--wrap=boxrig_term_win32_run -Wl,--wrap=boxrig_win32_d3d11_terminal_component_create_child -Wl,--wrap=boxrig_win32_input_adapter_create -Wl,--wrap=boxrig_win32_input_adapter_synchronize_candidate -Wl,--wrap=boxrig_win32_input_adapter_resynchronize_candidate -lcomctl32 -o $@
test-p2-win32: $(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_d3d11_ime_probe.exe

$(D3D11_COMPONENT_AMD64) $(D3D11_COMPONENT_I686): $(D3D11_MANAGED_HEADERS)

# Win32 renderer publication and real GUI startup conformance.

$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_startup.exe: tests/win32/test_win32_startup.c tests/win32/d3d11.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CFLAGS) $(PROJECT_CFLAGS) -municode $< -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_win32_d3d11_component_fixture.exe: tests/win32/test_win32_component_fixture.c tests/win32/d3d11_component_capture.h $(FRONTEND_COMPONENT_FIXTURE_SOURCES) $(FRONTEND_COMPONENT_FIXTURE_HEADER) $(D3D11_MANAGED_AMD64_LIBRARY) $(D3D11_AMD64_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_PROBE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TEST_D3D11_COMPONENT tests/win32/test_win32_component_fixture.c $(FRONTEND_COMPONENT_FIXTURE_SOURCES) $(D3D11_MANAGED_AMD64_LIBRARY) $(D3D11_AMD64_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -ld3d11 -ld2d1 -ldxguid -ldcomp -lcomctl32 -Wl,--wrap=boxrig_dcomp_chain_present -Wl,--wrap=boxrig_dcomp_chain_destroy -o $@

test: $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_d3d11_component_fixture.exe
test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_startup.exe $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_d3d11_component_fixture.exe

$(MINGW_I686_BUILD_DIR)/tests/test_win32_startup.exe: tests/win32/test_win32_startup.c tests/win32/d3d11.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CFLAGS) $(PROJECT_CFLAGS) -municode $< -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_win32_d3d11_component_fixture.exe: tests/win32/test_win32_component_fixture.c tests/win32/d3d11_component_capture.h $(FRONTEND_COMPONENT_FIXTURE_SOURCES) $(FRONTEND_COMPONENT_FIXTURE_HEADER) $(D3D11_MANAGED_I686_LIBRARY) $(D3D11_I686_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_PROBE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TEST_D3D11_COMPONENT tests/win32/test_win32_component_fixture.c $(FRONTEND_COMPONENT_FIXTURE_SOURCES) $(D3D11_MANAGED_I686_LIBRARY) $(D3D11_I686_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -ld3d11 -ld2d1 -ldxguid -ldcomp -lcomctl32 -Wl,--wrap=boxrig_dcomp_chain_present -Wl,--wrap=boxrig_dcomp_chain_destroy -o $@

test: $(MINGW_I686_BUILD_DIR)/tests/test_win32_d3d11_component_fixture.exe
test-p2-win32: $(MINGW_I686_BUILD_DIR)/tests/test_win32_startup.exe $(MINGW_I686_BUILD_DIR)/tests/test_win32_d3d11_component_fixture.exe

# Optional GPU APIs must fail locally without disabling the basic UI.
D3D11_OPTIONAL_AMD64 := $(MINGW_AMD64_BUILD_DIR)/tests/test_d3d11_optional.exe
$(D3D11_OPTIONAL_AMD64): tests/win32/test_d3d11_optional.c src/win32/system_library.h src/win32_d3d11/native.h $(D3D11_MANAGED_AMD64_LIBRARY) $(D3D11_AMD64_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_PROBE_CPPFLAGS) -Isrc/win32 -Isrc/win32_d3d11 $(CFLAGS) $(PROJECT_CFLAGS) $< $(D3D11_MANAGED_AMD64_LIBRARY) $(D3D11_AMD64_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -ld3d11 -ld2d1 -ldxguid -ldcomp -lcomctl32 -Wl,--wrap=boxrig_win32_library_system_default -o $@
D3D11_OPTIONAL_I686 := $(MINGW_I686_BUILD_DIR)/tests/test_d3d11_optional.exe
$(D3D11_OPTIONAL_I686): tests/win32/test_d3d11_optional.c src/win32/system_library.h src/win32_d3d11/native.h $(D3D11_MANAGED_I686_LIBRARY) $(D3D11_I686_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_PROBE_CPPFLAGS) -Isrc/win32 -Isrc/win32_d3d11 $(CFLAGS) $(PROJECT_CFLAGS) $< $(D3D11_MANAGED_I686_LIBRARY) $(D3D11_I686_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -ld3d11 -ld2d1 -ldxguid -ldcomp -lcomctl32 -Wl,--wrap=boxrig_win32_library_system_default -o $@
.PHONY: test-d3d11-optional
test: test-d3d11-optional
test-d3d11-optional: $(D3D11_OPTIONAL_AMD64) $(D3D11_OPTIONAL_I686)
	$(WINE_RUN) $(abspath $(D3D11_OPTIONAL_AMD64))
	$(WINE_RUN) $(abspath $(D3D11_OPTIONAL_I686))
test-p2-win32: $(D3D11_OPTIONAL_AMD64) $(D3D11_OPTIONAL_I686)

# Modal sizing must consume a presentation notification on its owning thread.
$(MINGW_AMD64_BUILD_DIR)/tests/test_presentation_wait.exe: tests/win32/test_presentation_wait.c examples/boxrig_term/win32/presentation_wait.c examples/boxrig_term/win32/application_internal.h tests/win32/d3d11.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Iexamples/boxrig_term/win32 $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_presentation_wait.c examples/boxrig_term/win32/presentation_wait.c -o $@
$(MINGW_I686_BUILD_DIR)/tests/test_presentation_wait.exe: tests/win32/test_presentation_wait.c examples/boxrig_term/win32/presentation_wait.c examples/boxrig_term/win32/application_internal.h tests/win32/d3d11.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Iexamples/boxrig_term/win32 $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_presentation_wait.c examples/boxrig_term/win32/presentation_wait.c -o $@
.PHONY: test-presentation-wait
test: test-presentation-wait
test-presentation-wait: $(MINGW_AMD64_BUILD_DIR)/tests/test_presentation_wait.exe $(MINGW_I686_BUILD_DIR)/tests/test_presentation_wait.exe
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_presentation_wait.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_presentation_wait.exe)

$(MINGW_AMD64_BUILD_DIR)/tests/d3d11_completion.o: tests/win32/d3d11_completion.cpp $(D3D11_MANAGED_HEADERS) tests/win32/d3d11.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CXX) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Isrc/win32_d3d11 $(CFLAGS) -std=c++20 $(WARNINGS) -fno-exceptions -fno-rtti -c $< -o $@

$(MINGW_I686_BUILD_DIR)/tests/d3d11_completion.o: tests/win32/d3d11_completion.cpp $(D3D11_MANAGED_HEADERS) tests/win32/d3d11.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CXX) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Isrc/win32_d3d11 $(CFLAGS) -std=c++20 $(WARNINGS) -fno-exceptions -fno-rtti -c $< -o $@

# Retain opaque D3D11 when composition alone is unavailable.
D3D11_FALLBACK_AMD64 := $(MINGW_AMD64_BUILD_DIR)/tests/test_d3d11_fallback.exe
$(D3D11_FALLBACK_AMD64): tests/win32/test_d3d11_fallback.c src/win32/system_library.h src/win32_d3d11/native.h $(D3D11_MANAGED_AMD64_LIBRARY) $(D3D11_AMD64_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_PROBE_CPPFLAGS) -Isrc/win32 -Isrc/win32_d3d11 $(CFLAGS) $(PROJECT_CFLAGS) $< $(D3D11_MANAGED_AMD64_LIBRARY) $(D3D11_AMD64_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -ld3d11 -ld2d1 -ldxguid -ldcomp -ldwmapi -lcomctl32 -Wl,--wrap=boxrig_win32_library_system_default -o $@
D3D11_FALLBACK_I686 := $(MINGW_I686_BUILD_DIR)/tests/test_d3d11_fallback.exe
$(D3D11_FALLBACK_I686): tests/win32/test_d3d11_fallback.c src/win32/system_library.h src/win32_d3d11/native.h $(D3D11_MANAGED_I686_LIBRARY) $(D3D11_I686_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) tests/win32/d3d11.mk $(TEST_CONFIG_FILES)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_PROBE_CPPFLAGS) -Isrc/win32 -Isrc/win32_d3d11 $(CFLAGS) $(PROJECT_CFLAGS) $< $(D3D11_MANAGED_I686_LIBRARY) $(D3D11_I686_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -ld3d11 -ld2d1 -ldxguid -ldcomp -ldwmapi -lcomctl32 -Wl,--wrap=boxrig_win32_library_system_default -o $@
.PHONY: test-d3d11-fallback
test: test-d3d11-fallback
test-d3d11-fallback: $(D3D11_FALLBACK_AMD64) $(D3D11_FALLBACK_I686)
	$(WINE_RUN) $(abspath $(D3D11_FALLBACK_AMD64))
	$(WINE_RUN) $(abspath $(D3D11_FALLBACK_I686))
test-p2-win32: $(D3D11_FALLBACK_AMD64) $(D3D11_FALLBACK_I686)

# The same distributable CLI exercises application-owned fallback with optional DComp absent.
$(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_no_dcomp.exe: tests/win32/dcomp_unavailable.c $(WIN32_TERM_AMD64_RENDERER_LIBRARIES) $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h $(MINGW_AMD64_EXAMPLE_RESOURCE) $(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(CONPTY_HEADER) tests/win32/d3d11.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/boxrig_term/win32/amd64
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(WIN32_TERM_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) tests/win32/dcomp_unavailable.c $(MINGW_AMD64_EXAMPLE_RESOURCE) $(WIN32_TERM_AMD64_RENDERER_LIBRARIES) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) $(WIN32_TERM_RENDERER_LIBS) -ladvapi32 -Wl,--wrap=boxrig_win32_library_system_default -lcomctl32 -o $@

test-p2-win32: $(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_no_dcomp.exe
$(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_no_dcomp.exe: tests/win32/dcomp_unavailable.c $(WIN32_TERM_I686_RENDERER_LIBRARIES) $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h $(MINGW_I686_EXAMPLE_RESOURCE) $(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(CONPTY_HEADER) tests/win32/d3d11.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/boxrig_term/win32/i686
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(WIN32_TERM_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) tests/win32/dcomp_unavailable.c $(MINGW_I686_EXAMPLE_RESOURCE) $(WIN32_TERM_I686_RENDERER_LIBRARIES) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) $(WIN32_TERM_RENDERER_LIBS) -ladvapi32 -Wl,--wrap=boxrig_win32_library_system_default -lcomctl32 -o $@

test-p2-win32: $(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_no_dcomp.exe

# The same distributable CLI exercises application-owned fallback with owner mode exchanges and frame rollback.
$(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_opacity_probe.exe: tests/win32/opacity_mode_probe.c $(WIN32_TERM_AMD64_RENDERER_LIBRARIES) $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h $(MINGW_AMD64_EXAMPLE_RESOURCE) $(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(CONPTY_HEADER) tests/win32/d3d11.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/boxrig_term/win32/amd64
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(WIN32_TERM_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) tests/win32/opacity_mode_probe.c $(MINGW_AMD64_EXAMPLE_RESOURCE) $(WIN32_TERM_AMD64_RENDERER_LIBRARIES) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) $(WIN32_TERM_RENDERER_LIBS) -ladvapi32 -Wl,--wrap=boxrig_term_win32_run -Wl,--wrap=boxrig_win32_terminal_component_set_key_router -Wl,--wrap=boxrig_win32_terminal_component_frame -lcomctl32 -o $@

test-p2-win32: $(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_opacity_probe.exe
$(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_opacity_probe.exe: tests/win32/opacity_mode_probe.c $(WIN32_TERM_I686_RENDERER_LIBRARIES) $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h $(MINGW_I686_EXAMPLE_RESOURCE) $(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(CONPTY_HEADER) tests/win32/d3d11.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/boxrig_term/win32/i686
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(WIN32_TERM_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) tests/win32/opacity_mode_probe.c $(MINGW_I686_EXAMPLE_RESOURCE) $(WIN32_TERM_I686_RENDERER_LIBRARIES) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) $(WIN32_TERM_RENDERER_LIBS) -ladvapi32 -Wl,--wrap=boxrig_term_win32_run -Wl,--wrap=boxrig_win32_terminal_component_set_key_router -Wl,--wrap=boxrig_win32_terminal_component_frame -lcomctl32 -o $@

test-p2-win32: $(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_opacity_probe.exe
