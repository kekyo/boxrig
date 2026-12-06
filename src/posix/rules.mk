.PHONY: verify-native-posix-archive

POSIX_SOURCES := $(wildcard src/posix/*.c)
POSIX_OBJECTS := $(patsubst src/posix/%.c,$(BUILD_DIR)/posix/%.o,$(POSIX_SOURCES))

POSIX_LIBRARY := $(BUILD_DIR)/libboxrig-posix.a

verify-native-posix-archive: $(POSIX_OBJECTS)
	$(call verify_archive_members,$(POSIX_LIBRARY),$(AR),$(POSIX_OBJECTS))

$(POSIX_LIBRARY): $(POSIX_OBJECTS) | $(BUILD_DIR) verify-native-posix-archive
	$(RM) $@
	$(AR) rcs $@ $^

$(BUILD_DIR)/posix/%.o: src/posix/%.c src/posix/rules.mk src/build-config.mk | $(BUILD_DIR)/posix
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(POSIX_OBJECTS): include/boxrig/posix.h src/posix/rules.mk
