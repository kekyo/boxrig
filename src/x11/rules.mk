.PHONY: verify-native-x11-archive

X11_SOURCES := $(wildcard src/x11/*.c)
X11_OBJECTS := $(patsubst src/x11/%.c,$(BUILD_DIR)/x11/%.o,$(X11_SOURCES)) \
	$(BUILD_DIR)/posix/graphics_transport.o

X11_OBJECTS += $(BUILD_DIR)/notification/freedesktop.o
X11_HEADERS := include/boxrig/x11.h $(wildcard include/boxrig/x11/*.h)

X11_LIBRARY := $(BUILD_DIR)/libboxrig-x11.a

verify-native-x11-archive: $(X11_OBJECTS)
	$(call verify_archive_members,$(X11_LIBRARY),$(AR),$(X11_OBJECTS))

$(X11_LIBRARY): $(X11_OBJECTS) | $(BUILD_DIR) verify-native-x11-archive
	$(RM) $@
	$(AR) rcs $@ $^

$(BUILD_DIR)/x11/%.o: src/x11/%.c src/x11/rules.mk src/build-config.mk | $(BUILD_DIR)/x11
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(X11_CPPFLAGS) $(DBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(X11_OBJECTS): $(X11_HEADERS) $(UI_HEADERS) include/boxrig/terminal.h \
	src/ui/view_private.h src/ui/color_private.h \
	include/boxrig/posix.h src/ui/renderer_lifecycle.h src/ui/utf8.h \
	src/x11/component_private.h src/x11/input_private.h src/x11/renderer_private.h src/pangocairo/glyph_fit.h src/ui/glyph_fit.h src/x11/rules.mk
