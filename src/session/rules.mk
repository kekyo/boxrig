.PHONY: verify-native-session-archive verify-amd64-session-archive verify-i686-session-archive

SESSION_SOURCES := $(wildcard src/session/*.c)
SESSION_OBJECTS := $(patsubst src/session/%.c,$(BUILD_DIR)/session/%.o,$(SESSION_SOURCES))

SESSION_LIBRARY := $(BUILD_DIR)/libboxrig-session.a

MINGW_AMD64_SESSION_OBJECTS := $(patsubst src/session/%.c,$(MINGW_AMD64_BUILD_DIR)/session/%.o,$(SESSION_SOURCES))
MINGW_I686_SESSION_OBJECTS := $(patsubst src/session/%.c,$(MINGW_I686_BUILD_DIR)/session/%.o,$(SESSION_SOURCES))

MINGW_AMD64_SESSION_LIBRARY := $(MINGW_AMD64_BUILD_DIR)/libboxrig-session.a
MINGW_I686_SESSION_LIBRARY := $(MINGW_I686_BUILD_DIR)/libboxrig-session.a

verify-native-session-archive: $(SESSION_OBJECTS)
	$(call verify_archive_members,$(SESSION_LIBRARY),$(AR),$(SESSION_OBJECTS))

verify-amd64-session-archive: $(MINGW_AMD64_SESSION_OBJECTS)
	$(call verify_archive_members,$(MINGW_AMD64_SESSION_LIBRARY),$(MINGW_AMD64_AR),$(MINGW_AMD64_SESSION_OBJECTS))

verify-i686-session-archive: $(MINGW_I686_SESSION_OBJECTS)
	$(call verify_archive_members,$(MINGW_I686_SESSION_LIBRARY),$(MINGW_I686_AR),$(MINGW_I686_SESSION_OBJECTS))

$(SESSION_LIBRARY): $(SESSION_OBJECTS) | $(BUILD_DIR) verify-native-session-archive
	$(RM) $@
	$(AR) rcs $@ $^

$(BUILD_DIR)/session/%.o: src/session/%.c src/session/rules.mk src/build-config.mk | $(BUILD_DIR)/session
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(MINGW_AMD64_SESSION_LIBRARY): $(MINGW_AMD64_SESSION_OBJECTS) | $(MINGW_AMD64_BUILD_DIR) verify-amd64-session-archive
	$(RM) $@
	$(MINGW_AMD64_AR) rcs $@ $^

$(MINGW_I686_SESSION_LIBRARY): $(MINGW_I686_SESSION_OBJECTS) | $(MINGW_I686_BUILD_DIR) verify-i686-session-archive
	$(RM) $@
	$(MINGW_I686_AR) rcs $@ $^

$(MINGW_AMD64_BUILD_DIR)/session/%.o: src/session/%.c src/session/rules.mk src/build-config.mk | $(MINGW_AMD64_BUILD_DIR)/session
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_AMD64_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(MINGW_I686_BUILD_DIR)/session/%.o: src/session/%.c src/session/rules.mk src/build-config.mk | $(MINGW_I686_BUILD_DIR)/session
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_I686_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(SESSION_OBJECTS) $(MINGW_AMD64_SESSION_OBJECTS) \
$(MINGW_I686_SESSION_OBJECTS): include/boxrig/session.h \
	$(CORE_PUBLIC_HEADERS) src/session/rules.mk
