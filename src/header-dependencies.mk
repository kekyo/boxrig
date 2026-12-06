$(BUILD_DIR)/ui/input.o $(MINGW_AMD64_BUILD_DIR)/ui/input.o \
$(MINGW_I686_BUILD_DIR)/ui/input.o $(BUILD_DIR)/gtk3/input.o \
$(BUILD_DIR)/gtk4/input.o $(BUILD_DIR)/x11/input.o $(WAYLAND_OBJECTS) \
$(MINGW_AMD64_BUILD_DIR)/win32/input.o $(MINGW_I686_BUILD_DIR)/win32/input.o: src/ui/input_control.h src/header-dependencies.mk

$(GTK3_OBJECTS) $(GTK4_OBJECTS) $(WAYLAND_OBJECTS): $(IME_HEADERS) src/header-dependencies.mk

$(CORE_OBJECTS) $(UI_OBJECTS) $(SESSION_OBJECTS) $(POSIX_OBJECTS) $(X11_OBJECTS) $(GTK3_OBJECTS) $(GTK4_OBJECTS) $(WAYLAND_OBJECTS): $(CORE_PUBLIC_HEADERS) src/header-dependencies.mk
$(MINGW_AMD64_CORE_OBJECTS) $(MINGW_I686_CORE_OBJECTS) $(MINGW_AMD64_UI_OBJECTS) $(MINGW_I686_UI_OBJECTS) $(MINGW_AMD64_SESSION_OBJECTS) $(MINGW_I686_SESSION_OBJECTS) $(MINGW_AMD64_WIN32_OBJECTS) $(MINGW_I686_WIN32_OBJECTS): $(CORE_PUBLIC_HEADERS) src/header-dependencies.mk

$(BUILD_DIR)/gtk3/gl_surface.o $(BUILD_DIR)/gtk4/gl_surface.o \
    $(BUILD_DIR)/gtk3/pangocairo_renderer.o $(BUILD_DIR)/gtk4/pangocairo_renderer.o \
    $(BUILD_DIR)/wayland/pangocairo_renderer.o: src/ui/grid_preview.h src/header-dependencies.mk

$(CORE_OBJECTS) $(MINGW_AMD64_CORE_OBJECTS) $(MINGW_I686_CORE_OBJECTS) $(UI_OBJECTS) $(SESSION_OBJECTS): $(BOXRIG_CONFIG_STAMP) src/header-dependencies.mk
