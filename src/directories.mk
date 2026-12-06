$(BUILD_DIR) $(BUILD_DIR)/core $(BUILD_DIR)/ui $(BUILD_DIR)/opengl $(BUILD_DIR)/x11_opengl $(BUILD_DIR)/wayland_opengl $(BUILD_DIR)/session \
$(BUILD_DIR)/posix $(BUILD_DIR)/x11 $(BUILD_DIR)/gtk4 $(BUILD_DIR)/gtk3 $(BUILD_DIR)/wayland $(BUILD_DIR)/deps/zlib \
$(BUILD_DIR)/deps/libpng $(BUILD_DIR)/tests $(BUILD_DIR)/tests/p2 \
$(PNG_CONFIG_DIR) $(WAYLAND_PROTOCOL_DIR) $(CONPTY_BUILD_DIR) $(CONPTY_BUILD_DIR)/amd64 \
$(CONPTY_BUILD_DIR)/i686 $(CONPTY_BUILD_DIR)/hosts/x86 \
$(CONPTY_BUILD_DIR)/hosts/x64 $(CONPTY_BUILD_DIR)/hosts/arm64 \
$(MINGW_AMD64_BUILD_DIR) $(MINGW_AMD64_BUILD_DIR)/core $(MINGW_AMD64_BUILD_DIR)/ui $(MINGW_AMD64_BUILD_DIR)/session $(MINGW_AMD64_BUILD_DIR)/win32 $(MINGW_AMD64_BUILD_DIR)/tests \
$(MINGW_AMD64_BUILD_DIR)/tests/p2 $(MINGW_AMD64_BUILD_DIR)/deps/zlib \
$(MINGW_AMD64_BUILD_DIR)/deps/libpng $(MINGW_AMD64_BUILD_DIR)/x64 \
$(MINGW_AMD64_BUILD_DIR)/arm64 $(MINGW_AMD64_BUILD_DIR)/tests/x64 \
$(MINGW_AMD64_BUILD_DIR)/tests/arm64 \
$(MINGW_I686_BUILD_DIR) $(MINGW_I686_BUILD_DIR)/core $(MINGW_I686_BUILD_DIR)/ui $(MINGW_I686_BUILD_DIR)/session $(MINGW_I686_BUILD_DIR)/win32 $(MINGW_I686_BUILD_DIR)/tests \
$(MINGW_I686_BUILD_DIR)/tests/p2 $(MINGW_I686_BUILD_DIR)/deps/zlib \
$(MINGW_I686_BUILD_DIR)/deps/libpng \
$(MINGW_I686_BUILD_DIR)/x86 $(MINGW_I686_BUILD_DIR)/x64 \
$(MINGW_I686_BUILD_DIR)/arm64 $(MINGW_I686_BUILD_DIR)/tests/x86 \
$(MINGW_I686_BUILD_DIR)/tests/x64 $(MINGW_I686_BUILD_DIR)/tests/arm64 \
$(BUILD_DIR)/boxrig_term/x11 $(BUILD_DIR)/boxrig_term/gtk4 \
$(BUILD_DIR)/boxrig_term/gtk3 $(BUILD_DIR)/boxrig_term/wayland \
$(BUILD_DIR)/boxrig_term/win32/amd64 \
$(BUILD_DIR)/boxrig_term/win32/amd64/x64 $(BUILD_DIR)/boxrig_term/win32/amd64/arm64 \
$(BUILD_DIR)/boxrig_term/win32/i686 $(BUILD_DIR)/boxrig_term/win32/i686/x86 \
$(BUILD_DIR)/boxrig_term/win32/i686/x64 $(BUILD_DIR)/boxrig_term/win32/i686/arm64 \
$(BUILD_DIR)/boxrig_emitter/posix \
$(BUILD_DIR)/boxrig_emitter/win32/amd64 $(BUILD_DIR)/boxrig_emitter/win32/i686:
	mkdir -p $@
