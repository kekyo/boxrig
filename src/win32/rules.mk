.PHONY: verify-amd64-win32-archive verify-i686-win32-archive

WIN32_SOURCES := $(wildcard src/win32/*.c)
WIN32_HEADERS := include/boxrig/win32.h $(wildcard include/boxrig/win32/*.h)
MINGW_AMD64_WIN32_OBJECTS := $(patsubst src/win32/%.c,$(MINGW_AMD64_BUILD_DIR)/win32/%.o,$(WIN32_SOURCES))
MINGW_I686_WIN32_OBJECTS := $(patsubst src/win32/%.c,$(MINGW_I686_BUILD_DIR)/win32/%.o,$(WIN32_SOURCES))

MINGW_AMD64_WIN32_LIBRARY := $(MINGW_AMD64_BUILD_DIR)/libboxrig-win32.a
MINGW_I686_WIN32_LIBRARY := $(MINGW_I686_BUILD_DIR)/libboxrig-win32.a

verify-amd64-win32-archive: $(MINGW_AMD64_WIN32_OBJECTS)
	$(call verify_archive_members,$(MINGW_AMD64_WIN32_LIBRARY),$(MINGW_AMD64_AR),$(MINGW_AMD64_WIN32_OBJECTS))

verify-i686-win32-archive: $(MINGW_I686_WIN32_OBJECTS)
	$(call verify_archive_members,$(MINGW_I686_WIN32_LIBRARY),$(MINGW_I686_AR),$(MINGW_I686_WIN32_OBJECTS))

$(MINGW_AMD64_WIN32_LIBRARY): $(MINGW_AMD64_WIN32_OBJECTS) | $(MINGW_AMD64_BUILD_DIR) verify-amd64-win32-archive
	$(RM) $@
	$(MINGW_AMD64_AR) rcs $@ $^

$(MINGW_I686_WIN32_LIBRARY): $(MINGW_I686_WIN32_OBJECTS) | $(MINGW_I686_BUILD_DIR) verify-i686-win32-archive
	$(RM) $@
	$(MINGW_I686_AR) rcs $@ $^

$(MINGW_AMD64_BUILD_DIR)/win32/session.o \
$(MINGW_I686_BUILD_DIR)/win32/session.o: \
	private MINGW_UI_CPPFLAGS := $(MINGW_TERM_CPPFLAGS)

$(MINGW_AMD64_BUILD_DIR)/win32/%.o: src/win32/%.c src/win32/rules.mk src/build-config.mk | $(MINGW_AMD64_BUILD_DIR)/win32
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_UI_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(MINGW_I686_BUILD_DIR)/win32/%.o: src/win32/%.c src/win32/rules.mk src/build-config.mk | $(MINGW_I686_BUILD_DIR)/win32
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_UI_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(MINGW_AMD64_WIN32_OBJECTS) $(MINGW_I686_WIN32_OBJECTS): \
	$(WIN32_HEADERS) $(UI_HEADERS) include/boxrig/terminal.h \
	src/ui/view_private.h src/ui/color_private.h \
	src/win32/host_private.h src/win32/renderer_private.h src/win32/system_library.h src/win32/dpi.h src/win32/transparency_private.h $(CONPTY_HEADER) src/win32/rules.mk

$(MINGW_AMD64_BUILD_DIR)/win32/renderer.o $(MINGW_I686_BUILD_DIR)/win32/renderer.o: src/win32/text_private.h src/win32/text_state.h src/opengl/text_provider.h

$(MINGW_AMD64_BUILD_DIR)/win32/component.o $(MINGW_I686_BUILD_DIR)/win32/component.o: src/win32/component_private.h

$(MINGW_AMD64_BUILD_DIR)/win32/text.o $(MINGW_I686_BUILD_DIR)/win32/text.o: src/win32/text_private.h src/win32/text_state.h src/opengl/text_provider.h

$(MINGW_AMD64_BUILD_DIR)/win32/component.o $(MINGW_I686_BUILD_DIR)/win32/component.o: src/win32/animation.h src/win32/input_private.h
$(MINGW_AMD64_BUILD_DIR)/win32/input.o $(MINGW_I686_BUILD_DIR)/win32/input.o: src/win32/input_private.h
$(MINGW_AMD64_BUILD_DIR)/win32/animation.o $(MINGW_I686_BUILD_DIR)/win32/animation.o: src/win32/animation.h
