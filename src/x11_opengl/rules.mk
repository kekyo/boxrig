.PHONY: verify-native-x11-opengl-archive

X11_OPENGL_SOURCES := $(wildcard src/x11_opengl/*.c)
X11_OPENGL_OBJECTS := $(patsubst src/x11_opengl/%.c,$(BUILD_DIR)/x11_opengl/%.o,$(X11_OPENGL_SOURCES))
X11_OPENGL_LIBRARY := $(BUILD_DIR)/libboxrig-x11-ogl.a

X11_OPENGL_PKG_CONFIG := pkgconfig/boxrig-x11-ogl.pc

verify-native-x11-opengl-archive: $(X11_OPENGL_OBJECTS)
	$(call verify_archive_members,$(X11_OPENGL_LIBRARY),$(AR),$(X11_OPENGL_OBJECTS))

$(X11_OPENGL_LIBRARY): $(X11_OPENGL_OBJECTS) | $(BUILD_DIR) \
		verify-native-x11-opengl-archive
	$(RM) $@
	$(AR) rcs $@ $^

$(BUILD_DIR)/x11_opengl/%.o: src/x11_opengl/%.c src/x11_opengl/rules.mk src/build-config.mk | $(BUILD_DIR)/x11_opengl
	$(CC) $(CPPFLAGS) -Isrc $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(X11_CPPFLAGS) $(OPENGL_RENDERER_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) -c $< -o $@

$(X11_OPENGL_OBJECTS): $(X11_HEADERS) $(UI_HEADERS) $(OPENGL_RENDERER_HEADERS) \
	src/x11/component_private.h src/opengl/renderer.h src/opengl/runtime.h \
	src/opengl/text_provider.h \
	src/ui/renderer_lifecycle.h src/x11_opengl/rules.mk
