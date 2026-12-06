WAYLAND_OPENGL_HEADERS := $(wildcard include/boxrig/wayland/*.h)

WAYLAND_OPENGL_SOURCES := $(wildcard src/wayland_opengl/*.c)
WAYLAND_OPENGL_OBJECTS := $(patsubst src/wayland_opengl/%.c,$(BUILD_DIR)/wayland_opengl/%.o,$(WAYLAND_OPENGL_SOURCES))
WAYLAND_OPENGL_LIBRARY := $(BUILD_DIR)/libboxrig-wayland-ogl.a

WAYLAND_OPENGL_PKG_CONFIG := pkgconfig/boxrig-wayland-ogl.pc

verify-native-wayland-opengl-archive: $(WAYLAND_OPENGL_OBJECTS)
	$(call verify_archive_members,$(WAYLAND_OPENGL_LIBRARY),$(AR),$(WAYLAND_OPENGL_OBJECTS))

$(WAYLAND_OPENGL_LIBRARY): $(WAYLAND_OPENGL_OBJECTS) | $(BUILD_DIR) \
		verify-native-wayland-opengl-archive
	$(RM) $@
	$(AR) rcs $@ $^

$(BUILD_DIR)/wayland_opengl/%.o: src/wayland_opengl/%.c \
		$(WAYLAND_PRIVATE_HEADERS) $(WAYLAND_GENERATED_HEADERS) src/wayland_opengl/rules.mk src/build-config.mk | \
		$(BUILD_DIR)/wayland_opengl
	$(CC) $(CPPFLAGS) -Isrc $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) \
		-I$(WAYLAND_PROTOCOL_DIR) $(WAYLAND_CPPFLAGS) \
		$(WAYLAND_OPENGL_CPPFLAGS) $(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) -c $< -o $@

$(WAYLAND_OPENGL_OBJECTS): $(WAYLAND_HEADERS) $(WAYLAND_OPENGL_HEADERS) \
	$(UI_HEADERS) $(OPENGL_RENDERER_HEADERS) $(CORE_PUBLIC_HEADERS) src/wayland_opengl/rules.mk
