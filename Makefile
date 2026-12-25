.DEFAULT_GOAL := all

include tests/cppcheck.mk

# Standalone static analysis needs only Make and Cppcheck.
ifneq ($(MAKECMDGOALS),test-cppcheck)

include src/build-config.mk
include tools/codegen/rules.mk

include src/core/rules.mk
include src/ui/rules.mk
include src/session/rules.mk
include src/posix/rules.mk
ifeq ($(BOXRIG_PLATFORM),Darwin)
include src/header-dependencies.mk
include src/directories.mk
include src/simd.mk
include examples/boxrig_emitter/rules.mk
include src/coregraphics/rules.mk
include src/macos/rules.mk
include packaging/licenses/licenses.mk
include examples/boxrig_term/macos/rules.mk
include packaging/macos/rules.mk
include tests/macos/rules.mk

.PHONY: all native core test
all: native
native: $(LIBRARY) $(UI_LIBRARY) $(SESSION_LIBRARY) $(POSIX_LIBRARY) $(POSIX_EMITTER_BINARY)
core: $(LIBRARY)
test: test-macos-common test-macos-posix
else
include src/notification/rules.mk
include src/ime/rules.mk
include src/pangocairo/rules.mk
include src/opengl/rules.mk
include src/x11/rules.mk
include src/x11_opengl/rules.mk
include src/gtk/rules.mk
include src/wayland/rules.mk
include src/wayland_opengl/rules.mk
include src/background_effect/rules.mk
include src/win32/conpty.mk
include src/win32/rules.mk
include src/win32_opengl/rules.mk
include src/d3d11/rules.mk
include src/win32_d3d11/rules.mk
include src/header-dependencies.mk
include src/directories.mk

include examples/boxrig_emitter/rules.mk
include examples/boxrig_term/rules.mk
include examples/boxrig_term/win32/rules.mk
include examples/rules.mk

include packaging/linux/install.mk
include packaging/win32/install.mk
include packaging/licenses/licenses.mk
include packaging/linux/rules.mk

include tests/rules.mk
# SIMD also configures instrumented test objects declared by the suite.
include src/simd.mk

.PHONY: all native core win32 win32-amd64 win32-i686 clean

core: $(LIBRARY)

ifneq ($(filter BOXRIG_FEATURE_COMPACT_CELLS=1,$(BOXRIG_FEATURE_SETTINGS)),)
all: core
else
all: native win32
endif

native: $(LIBRARY) $(UI_LIBRARY) $(SESSION_LIBRARY) $(POSIX_LIBRARY) \
	$(X11_LIBRARY) $(GTK4_LIBRARY) $(GTK3_LIBRARY) $(WAYLAND_LIBRARY) \
	$(OPENGL_RENDERER_LIBRARY) $(X11_OPENGL_LIBRARY) \
	$(WAYLAND_OPENGL_LIBRARY) $(EXAMPLE_BINARY) \
	$(GTK4_EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) \
	$(POSIX_EMITTER_BINARY)

win32: win32-amd64 win32-i686

win32-amd64: $(MINGW_AMD64_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) \
	$(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) \
	$(MINGW_AMD64_EXAMPLE) $(MINGW_AMD64_LAUNCHER) $(MINGW_AMD64_EMITTER)

win32-i686: $(MINGW_I686_LIBRARY) $(MINGW_I686_UI_LIBRARY) \
	$(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) \
	$(MINGW_I686_EXAMPLE) $(MINGW_I686_LAUNCHER) $(MINGW_I686_EMITTER)

endif # platform

.PHONY: clean
clean:
	rm -rf $(BUILD_DIR)

endif # native build and runtime test rules
