MINGW_AMD64_EXAMPLE := $(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term.exe
MINGW_I686_EXAMPLE := $(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term.exe
MINGW_AMD64_EXAMPLE_RESOURCE := $(MINGW_AMD64_BUILD_DIR)/boxrig_term_manifest.o
MINGW_I686_EXAMPLE_RESOURCE := $(MINGW_I686_BUILD_DIR)/boxrig_term_manifest.o

MINGW_AMD64_LAUNCHER := $(BUILD_DIR)/boxrig_term/win32/amd64/boxrig_term_launcher.exe
MINGW_I686_LAUNCHER := $(BUILD_DIR)/boxrig_term/win32/i686/boxrig_term_launcher.exe

WIN32_EXAMPLE_SOURCES := examples/boxrig_term/win32/main.c \
	examples/boxrig_term/win32/arguments.c \
	examples/boxrig_term/win32/application.c \
	examples/boxrig_term/win32/first_frame_fence.c \
	examples/boxrig_term/win32/native_host.c \
	examples/boxrig_term/win32/opacity.c \
	examples/boxrig_term/win32/message_loop.c \
	examples/boxrig_term/win32/phase_trace.c \
	examples/boxrig_term/win32/renderer_trace.c \
	examples/boxrig_term/win32/presentation_wait.c \
	examples/boxrig_term/win32/process.c \
	examples/boxrig_term/common/runtime_info.c \
	examples/boxrig_term/common/mouse_policy.c \
	examples/boxrig_term/common/text_policy.c \
	examples/boxrig_term/common/color_demo.c \
	examples/boxrig_term/common/decoration_demo.c \
	examples/boxrig_term/common/background_demo.c \
	examples/boxrig_term/common/scrollbar_demo.c \
	examples/boxrig_term/common/link_gesture.c \
	examples/boxrig_term/win32/uri_launcher.c

$(MINGW_AMD64_EXAMPLE): $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h $(MINGW_AMD64_EXAMPLE_RESOURCE) $(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(CONPTY_HEADER) examples/boxrig_term/win32/rules.mk src/build-config.mk | $(BUILD_DIR)/boxrig_term/win32/amd64
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(WIN32_TERM_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) $(MINGW_AMD64_EXAMPLE_RESOURCE) $(WIN32_TERM_AMD64_RENDERER_LIBRARIES) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) $(WIN32_TERM_RENDERER_LIBS) -ladvapi32 -lcomctl32 -o $@

$(MINGW_I686_EXAMPLE): $(WIN32_EXAMPLE_SOURCES) examples/boxrig_term/win32/application_internal.h examples/boxrig_term/common/color_demo.h examples/boxrig_term/common/scrollbar_demo.h $(MINGW_I686_EXAMPLE_RESOURCE) $(UI_HEADERS) $(WIN32_HEADERS) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(CONPTY_HEADER) examples/boxrig_term/win32/rules.mk src/build-config.mk | $(BUILD_DIR)/boxrig_term/win32/i686
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(WIN32_TERM_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(WIN32_EXAMPLE_SOURCES) $(MINGW_I686_EXAMPLE_RESOURCE) $(WIN32_TERM_I686_RENDERER_LIBRARIES) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) -municode -mwindows $(WIN32_RENDERER_LIBS) $(WIN32_HOST_LIBS) $(WIN32_TRANSPARENCY_LIBS) $(WIN32_TERM_RENDERER_LIBS) -ladvapi32 -lcomctl32 -o $@

$(MINGW_AMD64_EXAMPLE_RESOURCE): examples/boxrig_term/win32/boxrig_term.rc \
	examples/boxrig_term/win32/boxrig_term.manifest examples/boxrig_term/win32/rules.mk src/build-config.mk | $(MINGW_AMD64_BUILD_DIR)
	$(MINGW_AMD64_WINDRES) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $< -o $@

$(MINGW_I686_EXAMPLE_RESOURCE): examples/boxrig_term/win32/boxrig_term.rc \
	examples/boxrig_term/win32/boxrig_term.manifest examples/boxrig_term/win32/rules.mk src/build-config.mk | $(MINGW_I686_BUILD_DIR)
	$(MINGW_I686_WINDRES) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $< -o $@

$(MINGW_AMD64_LAUNCHER): examples/boxrig_term/win32/console_launcher.c examples/boxrig_term/win32/rules.mk src/build-config.mk | $(BUILD_DIR)/boxrig_term/win32/amd64
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< -municode -o $@

$(MINGW_I686_LAUNCHER): examples/boxrig_term/win32/console_launcher.c examples/boxrig_term/win32/rules.mk src/build-config.mk | $(BUILD_DIR)/boxrig_term/win32/i686
	$(MINGW_I686_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< -municode -o $@

# The test application links only its explicitly enabled backends.
WIN32_TERM_RENDERERS ?= win32 opengl d3d11
ifneq ($(filter opengl,$(WIN32_TERM_RENDERERS)),)
WIN32_TERM_RENDERER_CPPFLAGS += -DBOXRIG_TERM_ENABLE_OPENGL
WIN32_TERM_AMD64_RENDERER_LIBRARIES += $(MINGW_AMD64_WGL_LIBRARY) $(MINGW_AMD64_OGL_LIBRARY)
WIN32_TERM_I686_RENDERER_LIBRARIES += $(MINGW_I686_WGL_LIBRARY) $(MINGW_I686_OGL_LIBRARY)
WIN32_TERM_RENDERER_LIBS += -lcomctl32 -lopengl32
endif
ifneq ($(filter d3d11,$(WIN32_TERM_RENDERERS)),)
WIN32_TERM_RENDERER_CPPFLAGS += -DBOXRIG_TERM_ENABLE_D3D11
WIN32_TERM_AMD64_RENDERER_LIBRARIES += $(D3D11_MANAGED_AMD64_LIBRARY) $(D3D11_AMD64_LIBRARY)
WIN32_TERM_I686_RENDERER_LIBRARIES += $(D3D11_MANAGED_I686_LIBRARY) $(D3D11_I686_LIBRARY)
WIN32_TERM_RENDERER_LIBS += -lcomctl32 -ldxguid
endif
$(MINGW_AMD64_EXAMPLE): $(WIN32_TERM_AMD64_RENDERER_LIBRARIES) examples/boxrig_term/win32/arguments.h
$(MINGW_I686_EXAMPLE): $(WIN32_TERM_I686_RENDERER_LIBRARIES) examples/boxrig_term/win32/arguments.h

$(MINGW_AMD64_EXAMPLE) $(MINGW_I686_EXAMPLE): examples/boxrig_term/common/link_gesture.h examples/boxrig_term/win32/uri_launcher.h

$(MINGW_AMD64_EXAMPLE) $(MINGW_I686_EXAMPLE): examples/boxrig_term/common/background_demo.h
