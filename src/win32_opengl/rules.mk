# Optional Win32 OpenGL packages; software-only targets keep their imports.
.PHONY: win32-opengl install-win32-opengl-amd64 install-win32-opengl-i686
win32-opengl: win32-opengl-amd64 win32-opengl-i686

MINGW_AMD64_OGL_OBJECTS := $(MINGW_AMD64_BUILD_DIR)/opengl/runtime.o $(MINGW_AMD64_BUILD_DIR)/opengl/renderer.o $(MINGW_AMD64_BUILD_DIR)/opengl/text_provider.o
MINGW_AMD64_WGL_OBJECTS := $(MINGW_AMD64_BUILD_DIR)/wgl/binding.o $(MINGW_AMD64_BUILD_DIR)/wgl/surface.o $(MINGW_AMD64_BUILD_DIR)/wgl/component.o
MINGW_AMD64_OGL_LIBRARY := $(MINGW_AMD64_BUILD_DIR)/libboxrig-render-ogl.a
MINGW_AMD64_WGL_LIBRARY := $(MINGW_AMD64_BUILD_DIR)/libboxrig-win32-ogl.a
MINGW_AMD64_OGL_DLL := $(MINGW_AMD64_BUILD_DIR)/boxrig-render-ogl.dll
MINGW_AMD64_WGL_DLL := $(MINGW_AMD64_BUILD_DIR)/boxrig-win32-ogl.dll
.PHONY: win32-opengl-amd64
win32-opengl-amd64: $(MINGW_AMD64_OGL_LIBRARY) $(MINGW_AMD64_WGL_LIBRARY) $(MINGW_AMD64_OGL_DLL) $(MINGW_AMD64_WGL_DLL)

$(MINGW_AMD64_BUILD_DIR)/opengl/%.o: src/opengl/%.c src/opengl/runtime.h src/opengl/renderer.h src/opengl/text_provider.h $(OPENGL_RENDERER_HEADERS) src/win32_opengl/rules.mk src/build-config.mk
	mkdir -p $(@D)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_UI_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(MINGW_AMD64_BUILD_DIR)/opengl/text_provider.o: src/win32_opengl/text_provider.c src/win32/text_private.h src/win32/renderer_private.h src/opengl/text_provider.h $(OPENGL_RENDERER_HEADERS) src/win32_opengl/rules.mk src/build-config.mk
	mkdir -p $(@D)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_UI_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(MINGW_AMD64_BUILD_DIR)/wgl/%.o: src/win32_opengl/%.c src/win32_opengl/surface_private.h include/boxrig/win32/wgl.h include/boxrig/win32/opengl.h $(OPENGL_RENDERER_HEADERS) src/win32_opengl/rules.mk src/build-config.mk
	mkdir -p $(@D)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_UI_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(MINGW_AMD64_OGL_LIBRARY): $(MINGW_AMD64_OGL_OBJECTS)
	rm -f $@
	$(MINGW_AMD64_AR) rcs $@ $^

$(MINGW_AMD64_WGL_LIBRARY): $(MINGW_AMD64_WGL_OBJECTS)
	rm -f $@
	$(MINGW_AMD64_AR) rcs $@ $^

$(MINGW_AMD64_OGL_DLL): $(MINGW_AMD64_OGL_OBJECTS) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) packaging/win32/boxrig-render-ogl.def src/win32_opengl/rules.mk src/build-config.mk
	$(MINGW_AMD64_CC) -shared -static-libgcc $(MINGW_AMD64_OGL_OBJECTS) packaging/win32/boxrig-render-ogl.def $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -lm -Wl,--out-implib,$(MINGW_AMD64_BUILD_DIR)/libboxrig-render-ogl.dll.a -o $@

$(MINGW_AMD64_BUILD_DIR)/libboxrig-render-ogl.dll.a: $(MINGW_AMD64_OGL_DLL)
	@test -f $@ || { rm -f $<; $(MAKE) $<; }

$(MINGW_AMD64_WGL_DLL): $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(MINGW_AMD64_WGL_OBJECTS) $(MINGW_AMD64_BUILD_DIR)/libboxrig-render-ogl.dll.a packaging/win32/boxrig-win32-ogl.def src/win32_opengl/rules.mk src/build-config.mk
	$(MINGW_AMD64_CC) -shared -static-libgcc $(MINGW_AMD64_WGL_OBJECTS) packaging/win32/boxrig-win32-ogl.def $(MINGW_AMD64_BUILD_DIR)/libboxrig-render-ogl.dll.a $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(WIN32_RENDERER_LIBS) -lcomctl32 -lopengl32 -lgdi32 -luser32 -Wl,--out-implib,$(MINGW_AMD64_BUILD_DIR)/libboxrig-win32-ogl.dll.a -o $@

$(MINGW_AMD64_BUILD_DIR)/libboxrig-win32-ogl.dll.a: $(MINGW_AMD64_WGL_DLL)
	@test -f $@ || { rm -f $<; $(MAKE) $<; }

MINGW_I686_OGL_OBJECTS := $(MINGW_I686_BUILD_DIR)/opengl/runtime.o $(MINGW_I686_BUILD_DIR)/opengl/renderer.o $(MINGW_I686_BUILD_DIR)/opengl/text_provider.o
MINGW_I686_WGL_OBJECTS := $(MINGW_I686_BUILD_DIR)/wgl/binding.o $(MINGW_I686_BUILD_DIR)/wgl/surface.o $(MINGW_I686_BUILD_DIR)/wgl/component.o
MINGW_I686_OGL_LIBRARY := $(MINGW_I686_BUILD_DIR)/libboxrig-render-ogl.a
MINGW_I686_WGL_LIBRARY := $(MINGW_I686_BUILD_DIR)/libboxrig-win32-ogl.a
MINGW_I686_OGL_DLL := $(MINGW_I686_BUILD_DIR)/boxrig-render-ogl.dll
MINGW_I686_WGL_DLL := $(MINGW_I686_BUILD_DIR)/boxrig-win32-ogl.dll
.PHONY: win32-opengl-i686
win32-opengl-i686: $(MINGW_I686_OGL_LIBRARY) $(MINGW_I686_WGL_LIBRARY) $(MINGW_I686_OGL_DLL) $(MINGW_I686_WGL_DLL)

$(MINGW_I686_BUILD_DIR)/opengl/%.o: src/opengl/%.c src/opengl/runtime.h src/opengl/renderer.h src/opengl/text_provider.h $(OPENGL_RENDERER_HEADERS) src/win32_opengl/rules.mk src/build-config.mk
	mkdir -p $(@D)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_UI_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(MINGW_I686_BUILD_DIR)/opengl/text_provider.o: src/win32_opengl/text_provider.c src/win32/text_private.h src/win32/renderer_private.h src/opengl/text_provider.h $(OPENGL_RENDERER_HEADERS) src/win32_opengl/rules.mk src/build-config.mk
	mkdir -p $(@D)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_UI_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(MINGW_I686_BUILD_DIR)/wgl/%.o: src/win32_opengl/%.c src/win32_opengl/surface_private.h include/boxrig/win32/wgl.h include/boxrig/win32/opengl.h $(OPENGL_RENDERER_HEADERS) src/win32_opengl/rules.mk src/build-config.mk
	mkdir -p $(@D)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_UI_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(MINGW_I686_OGL_LIBRARY): $(MINGW_I686_OGL_OBJECTS)
	rm -f $@
	$(MINGW_I686_AR) rcs $@ $^

$(MINGW_I686_WGL_LIBRARY): $(MINGW_I686_WGL_OBJECTS)
	rm -f $@
	$(MINGW_I686_AR) rcs $@ $^

$(MINGW_I686_OGL_DLL): $(MINGW_I686_OGL_OBJECTS) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) packaging/win32/boxrig-render-ogl.def src/win32_opengl/rules.mk src/build-config.mk
	$(MINGW_I686_CC) -shared -static-libgcc $(MINGW_I686_OGL_OBJECTS) packaging/win32/boxrig-render-ogl.def $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -lm -Wl,--out-implib,$(MINGW_I686_BUILD_DIR)/libboxrig-render-ogl.dll.a -o $@

$(MINGW_I686_BUILD_DIR)/libboxrig-render-ogl.dll.a: $(MINGW_I686_OGL_DLL)
	@test -f $@ || { rm -f $<; $(MAKE) $<; }

$(MINGW_I686_WGL_DLL): $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(MINGW_I686_WGL_OBJECTS) $(MINGW_I686_BUILD_DIR)/libboxrig-render-ogl.dll.a packaging/win32/boxrig-win32-ogl.def src/win32_opengl/rules.mk src/build-config.mk
	$(MINGW_I686_CC) -shared -static-libgcc $(MINGW_I686_WGL_OBJECTS) packaging/win32/boxrig-win32-ogl.def $(MINGW_I686_BUILD_DIR)/libboxrig-render-ogl.dll.a $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(WIN32_RENDERER_LIBS) -lcomctl32 -lopengl32 -lgdi32 -luser32 -Wl,--out-implib,$(MINGW_I686_BUILD_DIR)/libboxrig-win32-ogl.dll.a -o $@

$(MINGW_I686_BUILD_DIR)/libboxrig-win32-ogl.dll.a: $(MINGW_I686_WGL_DLL)
	@test -f $@ || { rm -f $<; $(MAKE) $<; }

$(MINGW_AMD64_BUILD_DIR)/wgl/component.o $(MINGW_I686_BUILD_DIR)/wgl/component.o $(MINGW_AMD64_BUILD_DIR)/opengl/text_provider.o $(MINGW_I686_BUILD_DIR)/opengl/text_provider.o: src/win32_opengl/component_private.h src/win32/component_private.h include/boxrig/win32/opengl_component.h

# Adapters embed frontend configuration values whose layout depends on UI headers.
$(MINGW_AMD64_WGL_OBJECTS) $(MINGW_I686_WGL_OBJECTS): $(WIN32_HEADERS) $(UI_HEADERS)
