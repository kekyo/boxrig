.PHONY: example-pty-handoff example-newline example-key-mapping example-encoding

example-pty-handoff: $(BUILD_DIR)/examples/pty_handoff

$(BUILD_DIR)/examples/pty_handoff: examples/pty_handoff/main.c $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(LIBRARY) examples/rules.mk src/build-config.mk
	@mkdir -p $(@D)
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(LIBRARY) -lutil -o $@

example-newline: $(BUILD_DIR)/examples/newline
$(BUILD_DIR)/examples/newline: examples/core/newline.c $(LIBRARY) $(CORE_HEADERS) examples/rules.mk src/build-config.mk
	@mkdir -p $(@D)
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(LIBRARY) -lm -o $@

example-key-mapping: $(BUILD_DIR)/examples/key_mapping
$(BUILD_DIR)/examples/key_mapping: examples/core/key_mapping.c $(LIBRARY) $(CORE_HEADERS) examples/rules.mk src/build-config.mk
	@mkdir -p $(@D)
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(LIBRARY) -lm -o $@

example-encoding: $(BUILD_DIR)/examples/encoding
$(BUILD_DIR)/examples/encoding: examples/core/encoding.c $(LIBRARY) $(CORE_HEADERS) examples/rules.mk src/build-config.mk
	@mkdir -p $(@D)
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(LIBRARY) -lm -o $@

.PHONY: example-pty-spawn example-pty-spawn-win32
example-pty-spawn: $(BUILD_DIR)/examples/pty_spawn
example-pty-spawn-win32: $(MINGW_AMD64_BUILD_DIR)/pty_spawn.exe $(MINGW_I686_BUILD_DIR)/pty_spawn.exe

$(BUILD_DIR)/examples/pty_spawn: examples/pty_spawn/main.cpp examples/pty_spawn/operation.cpp examples/pty_spawn/operation.h deps/cardio/include/cardio.h $(POSIX_LIBRARY) $(LIBRARY) examples/rules.mk src/build-config.mk
	mkdir -p $(@D)
	$(CXX) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK3_CPPFLAGS) -Iexamples/pty_spawn -Ideps/cardio/include -DCARDIO_WITH_GLIB=1 $(CFLAGS) -std=c++20 $(WARNINGS) examples/pty_spawn/main.cpp examples/pty_spawn/operation.cpp $(POSIX_LIBRARY) $(LIBRARY) -lutil $(GTK3_LIBS) -pthread -o $@

$(MINGW_AMD64_BUILD_DIR)/pty_spawn.exe: examples/pty_spawn/main.cpp examples/pty_spawn/operation.cpp examples/pty_spawn/operation.h deps/cardio/include/cardio.h $(MINGW_AMD64_WIN32_LIBRARY) examples/rules.mk src/build-config.mk
	$(MINGW_AMD64_CXX) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Iexamples/pty_spawn -Ideps/cardio/include $(CFLAGS) -std=c++20 $(WARNINGS) -static -municode examples/pty_spawn/main.cpp examples/pty_spawn/operation.cpp $(MINGW_AMD64_WIN32_LIBRARY) -lversion -luser32 -o $@

$(MINGW_I686_BUILD_DIR)/pty_spawn.exe: examples/pty_spawn/main.cpp examples/pty_spawn/operation.cpp examples/pty_spawn/operation.h deps/cardio/include/cardio.h $(MINGW_I686_WIN32_LIBRARY) examples/rules.mk src/build-config.mk
	$(MINGW_I686_CXX) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Iexamples/pty_spawn -Ideps/cardio/include $(CFLAGS) -std=c++20 $(WARNINGS) -static -municode examples/pty_spawn/main.cpp examples/pty_spawn/operation.cpp $(MINGW_I686_WIN32_LIBRARY) -lversion -luser32 -o $@

.PHONY: boxrig-regex
native: boxrig-regex
boxrig-regex: $(BUILD_DIR)/boxrig-regex

$(BUILD_DIR)/boxrig-regex: examples/core/regex.c $(LIBRARY) examples/rules.mk src/build-config.mk | $(BUILD_DIR)
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(LIBRARY) -o $@

.PHONY: example-wrover-relay
example-wrover-relay: $(BUILD_DIR)/examples/wrover-relay
$(BUILD_DIR)/examples/wrover-relay: examples/esp_wrover_notcurses/relay.c examples/esp_wrover_notcurses/link.h examples/rules.mk
	@mkdir -p $(@D)
	$(CC) $(CFLAGS) $(PROJECT_CFLAGS) $< -lutil -o $@
