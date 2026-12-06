.PHONY: verify-native-ui-archive verify-amd64-ui-archive verify-i686-ui-archive

UI_SOURCES := $(wildcard src/ui/*.c)
UI_OBJECTS := $(patsubst src/ui/%.c,$(BUILD_DIR)/ui/%.o,$(UI_SOURCES))
UI_HEADERS := include/boxrig/ui.h $(wildcard include/boxrig/ui/*.h)

UI_LIBRARY := $(BUILD_DIR)/libboxrig-ui.a

MINGW_AMD64_UI_OBJECTS := $(patsubst src/ui/%.c,$(MINGW_AMD64_BUILD_DIR)/ui/%.o,$(UI_SOURCES))
MINGW_I686_UI_OBJECTS := $(patsubst src/ui/%.c,$(MINGW_I686_BUILD_DIR)/ui/%.o,$(UI_SOURCES))

MINGW_AMD64_UI_LIBRARY := $(MINGW_AMD64_BUILD_DIR)/libboxrig-ui.a
MINGW_I686_UI_LIBRARY := $(MINGW_I686_BUILD_DIR)/libboxrig-ui.a

verify-native-ui-archive: $(UI_OBJECTS)
	$(call verify_archive_members,$(UI_LIBRARY),$(AR),$(UI_OBJECTS))

verify-amd64-ui-archive: $(MINGW_AMD64_UI_OBJECTS)
	$(call verify_archive_members,$(MINGW_AMD64_UI_LIBRARY),$(MINGW_AMD64_AR),$(MINGW_AMD64_UI_OBJECTS))

verify-i686-ui-archive: $(MINGW_I686_UI_OBJECTS)
	$(call verify_archive_members,$(MINGW_I686_UI_LIBRARY),$(MINGW_I686_AR),$(MINGW_I686_UI_OBJECTS))

$(UI_LIBRARY): $(UI_OBJECTS) | $(BUILD_DIR) verify-native-ui-archive
	$(RM) $@
	$(AR) rcs $@ $^

$(BUILD_DIR)/ui/%.o: src/ui/%.c src/ui/rules.mk src/build-config.mk | $(BUILD_DIR)/ui
	$(CC) $(CPPFLAGS) $(UI_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/ui/word_break.o: src/ui/word_break_data.inc

$(MINGW_AMD64_UI_LIBRARY): $(MINGW_AMD64_UI_OBJECTS) | $(MINGW_AMD64_BUILD_DIR) verify-amd64-ui-archive
	$(RM) $@
	$(MINGW_AMD64_AR) rcs $@ $^

$(MINGW_I686_UI_LIBRARY): $(MINGW_I686_UI_OBJECTS) | $(MINGW_I686_BUILD_DIR) verify-i686-ui-archive
	$(RM) $@
	$(MINGW_I686_AR) rcs $@ $^

$(MINGW_AMD64_BUILD_DIR)/ui/%.o: src/ui/%.c src/ui/rules.mk src/build-config.mk | $(MINGW_AMD64_BUILD_DIR)/ui
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(UI_CPPFLAGS) $(MINGW_AMD64_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(MINGW_I686_BUILD_DIR)/ui/%.o: src/ui/%.c src/ui/rules.mk src/build-config.mk | $(MINGW_I686_BUILD_DIR)/ui
	$(MINGW_I686_CC) $(CPPFLAGS) $(UI_CPPFLAGS) $(MINGW_I686_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(MINGW_AMD64_BUILD_DIR)/ui/word_break.o: src/ui/word_break_data.inc

$(MINGW_I686_BUILD_DIR)/ui/word_break.o: src/ui/word_break_data.inc

$(UI_OBJECTS) $(MINGW_AMD64_UI_OBJECTS) $(MINGW_I686_UI_OBJECTS): \
	include/boxrig/ui.h include/boxrig/ui/view.h include/boxrig/ui/color.h \
	include/boxrig/ui/composition.h include/boxrig/ui/image.h \
	include/boxrig/ui/input.h include/boxrig/ui/input_text.h \
	include/boxrig/ui/lifecycle.h include/boxrig/ui/notification.h \
	include/boxrig/ui/scrollbar.h include/boxrig/ui/text_layout.h \
	src/ui/color_private.h src/ui/renderer_lifecycle.h src/ui/utf8.h \
	src/ui/view_private.h src/ui/blink_private.h $(UI_HEADERS) src/ui/rules.mk

$(UI_OBJECTS) $(MINGW_AMD64_UI_OBJECTS) $(MINGW_I686_UI_OBJECTS): src/ui/accessible.h src/ui/glyph_fit.h

$(UI_OBJECTS) $(MINGW_AMD64_UI_OBJECTS) $(MINGW_I686_UI_OBJECTS): src/ui/candidates_private.h
