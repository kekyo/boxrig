MAC_PORTABLE_HEADERS = $(CORE_PUBLIC_HEADERS) $(UI_HEADERS) include/boxrig/session.h include/boxrig/posix.h
MAC_HEADERS = $(MAC_PORTABLE_HEADERS) include/boxrig/coregraphics.h include/boxrig/macos.h
MAC_LIBRARY := $(BUILD_DIR)/libboxrig-macos.a
MAC_FRAMEWORKS := -framework AppKit -framework Foundation $(CG_FRAMEWORKS)
MAC_OBJC_FLAGS = $(CPPFLAGS) $(PUBLIC_CPPFLAGS) -Isrc $(CFLAGS) -std=c99 -Wall -Wextra -Werror -fobjc-arc -fblocks
MAC_LIBS := $(MAC_LIBRARY) $(CG_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY)
$(BUILD_DIR)/macos/view.o: src/macos/view.m include/boxrig/macos.h include/boxrig/coregraphics.h \
		$(CORE_PUBLIC_HEADERS) $(UI_HEADERS) include/boxrig/session.h src/macos/rules.mk \
		$(SIMD_CPU_STAMP) $(BOXRIG_CONFIG_STAMP)
	@mkdir -p $(@D)
	$(CC) $(MAC_OBJC_FLAGS) -c $< -o $@
$(MAC_LIBRARY): $(BUILD_DIR)/macos/view.o
	$(RM) $@
	$(AR) rcs $@ $^
native: $(MAC_LIBRARY)
