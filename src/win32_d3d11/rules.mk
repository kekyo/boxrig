D3D11_MANAGED_HEADERS := include/boxrig/win32/d3d11_component.h src/win32_d3d11/native.h src/win32/component_private.h src/d3d11/renderer_private.h
D3D11_MANAGED_AMD64_LIBRARY := $(MINGW_AMD64_BUILD_DIR)/libboxrig-win32-d3d11.a
D3D11_MANAGED_I686_LIBRARY := $(MINGW_I686_BUILD_DIR)/libboxrig-win32-d3d11.a

$(MINGW_AMD64_BUILD_DIR)/dcomp/component.o: src/win32_d3d11/component.c $(D3D11_MANAGED_HEADERS) src/win32_d3d11/rules.mk src/build-config.mk
	mkdir -p $(@D)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@
$(MINGW_AMD64_BUILD_DIR)/dcomp/native.o: src/win32_d3d11/native.cpp $(D3D11_MANAGED_HEADERS) src/win32_d3d11/rules.mk src/build-config.mk
	mkdir -p $(@D)
	$(MINGW_AMD64_CXX) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) -std=c++20 $(WARNINGS) -fno-exceptions -fno-rtti -c $< -o $@
$(D3D11_MANAGED_AMD64_LIBRARY): $(MINGW_AMD64_BUILD_DIR)/dcomp/component.o $(MINGW_AMD64_BUILD_DIR)/dcomp/native.o
	$(MINGW_AMD64_AR) rcs $@ $^
.PHONY: win32-d3d11-amd64
win32-d3d11-amd64: $(D3D11_MANAGED_AMD64_LIBRARY) render-d3d11-amd64

$(MINGW_I686_BUILD_DIR)/dcomp/component.o: src/win32_d3d11/component.c $(D3D11_MANAGED_HEADERS) src/win32_d3d11/rules.mk src/build-config.mk
	mkdir -p $(@D)
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@
$(MINGW_I686_BUILD_DIR)/dcomp/native.o: src/win32_d3d11/native.cpp $(D3D11_MANAGED_HEADERS) src/win32_d3d11/rules.mk src/build-config.mk
	mkdir -p $(@D)
	$(MINGW_I686_CXX) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) $(CFLAGS) -std=c++20 $(WARNINGS) -fno-exceptions -fno-rtti -c $< -o $@
$(D3D11_MANAGED_I686_LIBRARY): $(MINGW_I686_BUILD_DIR)/dcomp/component.o $(MINGW_I686_BUILD_DIR)/dcomp/native.o
	$(MINGW_I686_AR) rcs $@ $^
.PHONY: win32-d3d11-i686
win32-d3d11-i686: $(D3D11_MANAGED_I686_LIBRARY) render-d3d11-i686

$(MINGW_AMD64_BUILD_DIR)/d3d11/renderer.o $(MINGW_I686_BUILD_DIR)/d3d11/renderer.o $(MINGW_AMD64_BUILD_DIR)/dcomp/native.o $(MINGW_I686_BUILD_DIR)/dcomp/native.o: src/win32/system_library.h

$(MINGW_AMD64_BUILD_DIR)/dcomp/component.o $(MINGW_I686_BUILD_DIR)/dcomp/component.o: $(WIN32_HEADERS) $(UI_HEADERS)
