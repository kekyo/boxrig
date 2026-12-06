OPENGL_RENDERER_HEADERS := include/boxrig/render/opengl.h include/boxrig/render/runtime.h

OPENGL_RENDERER_SOURCES := $(wildcard src/opengl/*.c)
OPENGL_RENDERER_OBJECTS := $(patsubst src/opengl/%.c,$(BUILD_DIR)/opengl/%.o,$(OPENGL_RENDERER_SOURCES))
OPENGL_RENDERER_OBJECTS += $(PANGO_CANDIDATE_OBJECT)
OPENGL_RENDERER_LIBRARY := $(BUILD_DIR)/libboxrig-render-ogl.a

OPENGL_RENDERER_PKG_CONFIG := pkgconfig/boxrig-render-ogl.pc

$(OPENGL_RENDERER_LIBRARY): $(OPENGL_RENDERER_OBJECTS) | $(BUILD_DIR)
	$(RM) $@
	$(AR) rcs $@ $^

$(BUILD_DIR)/opengl/%.o: src/opengl/%.c src/opengl/rules.mk src/build-config.mk | $(BUILD_DIR)/opengl
	$(CC) $(CPPFLAGS) -Isrc $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(OPENGL_RENDERER_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(OPENGL_RENDERER_OBJECTS): $(OPENGL_RENDERER_HEADERS) $(UI_HEADERS) \
	src/ui/view_private.h src/ui/color_private.h src/ui/glyph_fit.h src/pangocairo/glyph_fit.h src/opengl/renderer.h src/opengl/runtime.h src/opengl/text_provider.h src/opengl/rules.mk

$(BUILD_DIR)/opengl/text_provider.o: src/pangocairo/candidates.h src/ui/candidates_private.h
