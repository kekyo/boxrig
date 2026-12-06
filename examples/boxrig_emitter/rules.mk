POSIX_EMITTER_BINARY := $(BUILD_DIR)/boxrig_emitter/posix/boxrig_emitter

MINGW_AMD64_EMITTER := $(BUILD_DIR)/boxrig_emitter/win32/amd64/boxrig_emitter.exe
MINGW_I686_EMITTER := $(BUILD_DIR)/boxrig_emitter/win32/i686/boxrig_emitter.exe

$(POSIX_EMITTER_BINARY): examples/boxrig_emitter/posix/main.c examples/boxrig_emitter/common/emitter.c examples/boxrig_emitter/common/emitter.h examples/boxrig_emitter/rules.mk src/build-config.mk | $(BUILD_DIR)/boxrig_emitter/posix
	$(CC) $(CPPFLAGS) $(POSIX_CPPFLAGS) -Iexamples/boxrig_emitter/common $(CFLAGS) $(PROJECT_CFLAGS) examples/boxrig_emitter/posix/main.c examples/boxrig_emitter/common/emitter.c -o $@

$(MINGW_AMD64_EMITTER): examples/boxrig_emitter/win32/main.c examples/boxrig_emitter/common/emitter.c examples/boxrig_emitter/common/emitter.h examples/boxrig_emitter/rules.mk src/build-config.mk | $(BUILD_DIR)/boxrig_emitter/win32/amd64
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Iexamples/boxrig_emitter/common $(CFLAGS) $(PROJECT_CFLAGS) examples/boxrig_emitter/win32/main.c examples/boxrig_emitter/common/emitter.c -o $@

$(MINGW_I686_EMITTER): examples/boxrig_emitter/win32/main.c examples/boxrig_emitter/common/emitter.c examples/boxrig_emitter/common/emitter.h examples/boxrig_emitter/rules.mk src/build-config.mk | $(BUILD_DIR)/boxrig_emitter/win32/i686
	$(MINGW_I686_CC) $(CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Iexamples/boxrig_emitter/common $(CFLAGS) $(PROJECT_CFLAGS) examples/boxrig_emitter/win32/main.c examples/boxrig_emitter/common/emitter.c -o $@
