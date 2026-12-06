# Optional renderer-only Direct3D 11 backend; software archives stay independent.

D3D11_RENDERER_SOURCES := $(wildcard src/d3d11/*.c)
D3D11_RENDERER_HEADERS := $(wildcard include/boxrig/render/d3d11.h src/d3d11/*.h)
D3D11_AMD64_OBJECTS := $(patsubst src/d3d11/%.c,$(MINGW_AMD64_BUILD_DIR)/d3d11/%.o,$(D3D11_RENDERER_SOURCES))
D3D11_I686_OBJECTS := $(patsubst src/d3d11/%.c,$(MINGW_I686_BUILD_DIR)/d3d11/%.o,$(D3D11_RENDERER_SOURCES))
D3D11_AMD64_OBJECTS += $(MINGW_AMD64_BUILD_DIR)/d3d11/background.o
D3D11_I686_OBJECTS += $(MINGW_I686_BUILD_DIR)/d3d11/background.o
D3D11_AMD64_LIBRARY := $(MINGW_AMD64_BUILD_DIR)/libboxrig-render-d3d11.a
D3D11_I686_LIBRARY := $(MINGW_I686_BUILD_DIR)/libboxrig-render-d3d11.a

$(MINGW_AMD64_BUILD_DIR)/d3d11/%.o: src/d3d11/%.c $(D3D11_RENDERER_HEADERS) src/win32/text_private.h src/d3d11/rules.mk src/build-config.mk
	mkdir -p $(@D)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@
$(MINGW_I686_BUILD_DIR)/d3d11/%.o: src/d3d11/%.c $(D3D11_RENDERER_HEADERS) src/win32/text_private.h src/d3d11/rules.mk src/build-config.mk
	mkdir -p $(@D)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@
$(D3D11_AMD64_LIBRARY): $(D3D11_AMD64_OBJECTS)
	$(MINGW_AMD64_AR) rcs $@ $^
$(D3D11_I686_LIBRARY): $(D3D11_I686_OBJECTS)
	$(MINGW_I686_AR) rcs $@ $^
$(MINGW_AMD64_BUILD_DIR)/d3d11/background.o: src/d3d11/background.cpp src/d3d11/background.h src/d3d11/rules.mk src/build-config.mk
	mkdir -p $(@D)
	$(MINGW_AMD64_CXX) $(CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) -std=c++20 $(WARNINGS) -fno-exceptions -fno-rtti -c $< -o $@
$(MINGW_I686_BUILD_DIR)/d3d11/background.o: src/d3d11/background.cpp src/d3d11/background.h src/d3d11/rules.mk src/build-config.mk
	mkdir -p $(@D)
	$(MINGW_I686_CXX) $(CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) -std=c++20 $(WARNINGS) -fno-exceptions -fno-rtti -c $< -o $@
.PHONY: render-d3d11-amd64 render-d3d11-i686
render-d3d11-amd64: $(D3D11_AMD64_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY)
render-d3d11-i686: $(D3D11_I686_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY)

$(D3D11_AMD64_OBJECTS) $(D3D11_I686_OBJECTS): src/win32/text_state.h
