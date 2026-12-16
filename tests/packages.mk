.PHONY: test-gtk4-package test-gtk3-package test-wayland-package test-opengl-packages \
	test-core-ui-boundary

.PHONY: test-package-licenses
test-package-licenses:
	sh tests/check_package_licenses.sh "$(MAKE)"

GTK4_PACKAGE_TEST_SOURCE := tests/gtk4/test_gtk4_package.c
GTK4_PACKAGE_TEST_BINARY := $(BUILD_DIR)/tests/test_gtk4_package
GTK4_PACKAGE_TEST_ROOT := $(abspath $(BUILD_DIR)/tests/gtk4-package-root)
GTK3_PACKAGE_TEST_SOURCE := tests/gtk3/test_gtk3_package.c
GTK3_PACKAGE_TEST_BINARY := $(BUILD_DIR)/tests/test_gtk3_package
GTK3_PACKAGE_TEST_ROOT := $(abspath $(BUILD_DIR)/tests/gtk3-package-root)

WAYLAND_PACKAGE_TEST_SOURCE := tests/wayland/test_wayland_package.c
WAYLAND_PACKAGE_TEST_BINARY := $(BUILD_DIR)/tests/test_wayland_package
WAYLAND_PACKAGE_TEST_ROOT := $(abspath $(BUILD_DIR)/tests/wayland-package-root)
OPENGL_PACKAGE_TEST_ROOT := $(abspath $(BUILD_DIR)/tests/opengl-package-root)
OPENGL_PACKAGE_TEST_SOURCE := examples/opengl_renderer/main.c
OPENGL_PACKAGE_TEST_BINARY := $(BUILD_DIR)/tests/test_opengl_package
X11_OPENGL_PACKAGE_TEST_SOURCE := tests/x11/test_x11_opengl_package.c
X11_OPENGL_PACKAGE_TEST_BINARY := $(BUILD_DIR)/tests/test_x11_opengl_package
WAYLAND_OPENGL_PACKAGE_TEST_SOURCE := \
	tests/wayland/test_wayland_opengl_package.c
WAYLAND_OPENGL_PACKAGE_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_wayland_opengl_package
CORE_UI_BOUNDARY_TEST_SOURCE := tests/test_custom_ui.c
CORE_UI_BOUNDARY_TEST_BINARY := $(BUILD_DIR)/tests/test_custom_ui
CORE_UI_BOUNDARY_TEST_ROOT := \
	$(abspath $(BUILD_DIR)/tests/core-ui-boundary-root)
DEPENDENCY_BOUNDARY_TEST_SCRIPT := tools/test-dependency-boundary.mjs

test-core-ui-boundary: $(SDK_CONFIG) $(CORE_UI_BOUNDARY_TEST_SOURCE) \
		$(DEPENDENCY_BOUNDARY_TEST_SCRIPT) $(LIBRARY) $(UI_LIBRARY) \
		$(X11_LIBRARY) $(GTK4_LIBRARY) $(GTK3_LIBRARY) $(WAYLAND_LIBRARY) \
		$(MINGW_AMD64_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) \
		$(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_I686_LIBRARY) \
		$(MINGW_I686_UI_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) \
		| $(BUILD_DIR)/tests
	$(RM) -r $(CORE_UI_BOUNDARY_TEST_ROOT)
	$(INSTALL) -d $(CORE_UI_BOUNDARY_TEST_ROOT)/usr/lib \
		$(CORE_UI_BOUNDARY_TEST_ROOT)/usr/include/boxrig/ui
	$(INSTALL) -m 644 $(LIBRARY) $(UI_LIBRARY) \
		$(CORE_UI_BOUNDARY_TEST_ROOT)/usr/lib
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) include/boxrig/ui.h \
		$(CORE_UI_BOUNDARY_TEST_ROOT)/usr/include/boxrig
	$(INSTALL) -m 644 include/boxrig/ui/*.h \
		$(CORE_UI_BOUNDARY_TEST_ROOT)/usr/include/boxrig/ui
	$(CC) $(CFLAGS) $(PROJECT_CFLAGS) \
		-I$(CORE_UI_BOUNDARY_TEST_ROOT)/usr/include \
		$(CORE_UI_BOUNDARY_TEST_SOURCE) \
		$(CORE_UI_BOUNDARY_TEST_ROOT)/usr/lib/libboxrig-ui.a \
		$(CORE_UI_BOUNDARY_TEST_ROOT)/usr/lib/libboxrig.a \
		-o $(CORE_UI_BOUNDARY_TEST_BINARY)
	$(CORE_UI_BOUNDARY_TEST_BINARY)
	node $(DEPENDENCY_BOUNDARY_TEST_SCRIPT) \
		$(CORE_UI_BOUNDARY_TEST_ROOT)/usr/include/boxrig/terminal.h \
		native $(NM) $(LIBRARY) $(UI_LIBRARY) $(X11_LIBRARY) \
		$(GTK4_LIBRARY) $(GTK3_LIBRARY) $(WAYLAND_LIBRARY) :: \
		mingw-amd64 $(MINGW_AMD64_NM) $(MINGW_AMD64_LIBRARY) \
		$(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) :: \
		mingw-i686 $(MINGW_I686_NM) $(MINGW_I686_LIBRARY) \
		$(MINGW_I686_UI_LIBRARY) $(MINGW_I686_WIN32_LIBRARY)
	@if nm -u $(X11_LIBRARY) | awk '$$1 == "U" { print $$2 }' | \
		rg -q '^(egl|gl[A-Z])'; then \
		echo "FAIL software X11 archive has EGL or OpenGL symbols"; \
		exit 1; \
	fi

test-gtk4-package: $(GTK4_PACKAGE_TEST_SOURCE) $(GTK4_LIBRARY) \
		$(UI_LIBRARY) $(LIBRARY) $(GTK4_EXAMPLE_BINARY)
	$(RM) -r $(GTK4_PACKAGE_TEST_ROOT)
	$(MAKE) install-gtk4 PREFIX=$(GTK4_PACKAGE_TEST_ROOT)/usr
	test "$$(PKG_CONFIG_PATH=$(GTK4_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --modversion boxrig-gtk4)" = "0.0.0"
	test "$$(PKG_CONFIG_PATH=$(GTK4_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --print-requires boxrig-gtk4)" = "gtk4 >= 4.14"
	test "$$(PKG_CONFIG_PATH=$(GTK4_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --print-requires-private boxrig-gtk4 | \
		sed -n '/^pango /p')" = "pango >= 1.50"
	@for dependency in pangocairo pangoft2 'cairo >= 1.18' fontconfig; do \
		PKG_CONFIG_PATH=$(GTK4_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --print-requires-private boxrig-gtk4 | \
		rg -qx "$$dependency" || { \
			echo "FAIL missing private dependency: $$dependency"; \
			exit 1; \
		}; \
	done
	$(CC) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) \
		$$(PKG_CONFIG_PATH=$(GTK4_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --cflags boxrig-gtk4) \
		$(GTK4_PACKAGE_TEST_SOURCE) -o $(GTK4_PACKAGE_TEST_BINARY) \
		$$(PKG_CONFIG_PATH=$(GTK4_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --libs boxrig-gtk4 \
		$$(PKG_CONFIG_PATH=$(GTK4_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --print-requires-private boxrig-gtk4 | \
		sed 's/[[:space:]].*//'))
	$(GTK4_PACKAGE_TEST_BINARY)
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_DEBUG=gl-prefer-gl GSK_RENDERER=gl $(GTK4_TEST_IM_ENV) bash tests/gtk/check_installed_rendering.sh $(GTK4_PACKAGE_TEST_ROOT) 4 $(GTK_OPENGL) "$(CC)" tests/gtk/test_installed_rendering.c
	@if nm -u $(LIBRARY) $(UI_LIBRARY) | \
		awk '$$1 == "U" { print $$2 }' | \
		rg -q '^(gtk_|gdk_|pango_|cairo_|Fc[A-Z])'; then \
		echo "FAIL portable archives have GTK or PangoCairo symbols"; \
		exit 1; \
	fi
	@if nm -u $(GTK4_LIBRARY) | awk '$$1 == "U" { print $$2 }' | \
		rg -v '^(gdk_wayland_display_(get_type|get_wl_display)|wl_(proxy_(marshal_flags|get_version|add_listener|destroy)|registry_interface|callback_interface))(@.*)?$$' | \
		rg -q '^(X[A-Z]|wl_|gdk_x11_|gdk_wayland_|vk)'; then \
		echo "FAIL GTK 4 archive has window-system-specific symbols"; \
		exit 1; \
	fi
	@if nm -D --undefined-only $(GTK4_EXAMPLE_BINARY) | \
		awk '$$1 == "U" { print $$2 }' | \
		rg -v '^(gdk_wayland_display_(get_type|get_wl_display)|wl_(proxy_(marshal_flags|get_version|add_listener|destroy)|registry_interface|callback_interface))(@.*)?$$' | \
		rg -q '^(X[A-Z]|wl_|gdk_x11_|gdk_wayland_)'; then \
		echo "FAIL GTK 4 sample has window-system-specific symbols"; \
		exit 1; \
	fi
	@nm -D --undefined-only $(GTK4_EXAMPLE_BINARY) | \
		awk '$$1 == "U" { print $$2 }' | rg -q '^gtk_' || { \
		echo "FAIL GTK 4 sample does not link GTK directly"; \
		exit 1; \
	}

test-gtk3-package: $(GTK3_PACKAGE_TEST_SOURCE) $(GTK3_PKG_CONFIG) \
		$(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_EXAMPLE_BINARY)
	$(RM) -r $(GTK3_PACKAGE_TEST_ROOT)
	$(MAKE) install-gtk3 PREFIX=$(GTK3_PACKAGE_TEST_ROOT)/usr
	test "$$(PKG_CONFIG_PATH=$(GTK3_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --modversion boxrig-gtk3)" = "0.0.0"
	test "$$(PKG_CONFIG_PATH=$(GTK3_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --print-requires boxrig-gtk3)" = "gtk+-3.0 >= 3.24"
	@for dependency in pangocairo 'cairo >= 1.18' fontconfig; do \
		PKG_CONFIG_PATH=$(GTK3_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --print-requires-private boxrig-gtk3 | \
		rg -qx "$$dependency" || { \
			echo "FAIL missing private dependency: $$dependency"; \
			exit 1; \
		}; \
	done
	$(CC) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) \
		$$(PKG_CONFIG_PATH=$(GTK3_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --cflags boxrig-gtk3) \
		$(GTK3_PACKAGE_TEST_SOURCE) -o $(GTK3_PACKAGE_TEST_BINARY) \
		$$(PKG_CONFIG_PATH=$(GTK3_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --libs boxrig-gtk3 \
		$$(PKG_CONFIG_PATH=$(GTK3_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --print-requires-private boxrig-gtk3 | \
		sed 's/[[:space:]].*//'))
	$(GTK3_PACKAGE_TEST_BINARY)
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GDK_DEBUG=gl-prefer-gl GSK_RENDERER=gl $(GTK4_TEST_IM_ENV) bash tests/gtk/check_installed_rendering.sh $(GTK3_PACKAGE_TEST_ROOT) 3 $(GTK_OPENGL) "$(CC)" tests/gtk/test_installed_rendering.c
	@if rg -n 'gtk4|Gtk4|GtkSnapshot|Gsk' $(GTK3_HEADERS); then \
		echo "FAIL GTK 3 public headers reference GTK 4"; \
		exit 1; \
	fi
	@if nm -u $(GTK3_LIBRARY) | awk '$$1 == "U" { print $$2 }' | \
		rg -v '^(gdk_wayland_display_(get_type|get_wl_display)|wl_(proxy_(marshal_flags|get_version|add_listener|destroy)|registry_interface|callback_interface))(@.*)?$$' | \
		rg -q '^(X[A-Z]|wl_|gdk_x11_|gdk_wayland_|gsk_|vk)'; then \
		echo "FAIL GTK 3 archive has GTK 4 or window-system-specific symbols"; \
		exit 1; \
	fi
	@if nm -g --defined-only $(GTK3_LIBRARY) | \
		awk '{ print $$3 }' | rg -q '^boxrig_gtk4_'; then \
		echo "FAIL GTK 3 archive exports GTK 4 boxrig symbols"; \
		exit 1; \
	fi
	@if nm -D --undefined-only $(GTK3_EXAMPLE_BINARY) | \
		awk '$$1 == "U" { print $$2 }' | \
		rg -v '^(gdk_wayland_display_(get_type|get_wl_display)|wl_(proxy_(marshal_flags|get_version|add_listener|destroy)|registry_interface|callback_interface))(@.*)?$$' | \
		rg -q '^(X[A-Z]|wl_|gdk_x11_|gdk_wayland_|gsk_|vk)'; then \
		echo "FAIL GTK 3 sample has GTK 4 or window-system-specific symbols"; \
		exit 1; \
	fi
	@nm -D --undefined-only $(GTK3_EXAMPLE_BINARY) | \
		awk '$$1 == "U" { print $$2 }' | rg -q '^gtk_' || { \
		echo "FAIL GTK 3 sample does not link GTK directly"; \
		exit 1; \
	}
	@if readelf -d $(GTK3_EXAMPLE_BINARY) | \
		rg -q 'Shared library: \[(libgtk-4|libX11)'; then \
		echo "FAIL GTK 3 sample directly needs GTK 4 or X11"; \
		exit 1; \
	fi

test-wayland-package: $(WAYLAND_PACKAGE_TEST_SOURCE) $(WAYLAND_PKG_CONFIG) \
		$(WAYLAND_LIBRARY) $(UI_LIBRARY) $(LIBRARY)
	$(RM) -r $(WAYLAND_PACKAGE_TEST_ROOT)
	$(MAKE) install-wayland PREFIX=$(WAYLAND_PACKAGE_TEST_ROOT)/usr
	test "$$(PKG_CONFIG_PATH=$(WAYLAND_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --modversion boxrig-wayland)" = "0.0.0"
	test "$$(PKG_CONFIG_PATH=$(WAYLAND_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --print-requires boxrig-wayland)" = \
		"$$(printf 'wayland-client >= 1.22\nxkbcommon >= 1.6')"
	test "$$(PKG_CONFIG_PATH=$(WAYLAND_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --print-requires-private boxrig-wayland | \
		sed -n '/^pango /p')" = "pango >= 1.50"
	@for dependency in pangocairo pangoft2 'cairo >= 1.18' fontconfig; do \
		PKG_CONFIG_PATH=$(WAYLAND_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --print-requires-private boxrig-wayland | \
		rg -qx "$$dependency" || { \
			echo "FAIL missing private dependency: $$dependency"; \
			exit 1; \
		}; \
	done
	$(CC) $(CFLAGS) $(PROJECT_CFLAGS) \
		$$(PKG_CONFIG_PATH=$(WAYLAND_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --cflags --static boxrig-wayland) \
		$(WAYLAND_PACKAGE_TEST_SOURCE) -o $(WAYLAND_PACKAGE_TEST_BINARY) \
		$$(PKG_CONFIG_PATH=$(WAYLAND_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --libs --static boxrig-wayland)
	$(WAYLAND_PACKAGE_TEST_BINARY)
	@test ! -e \
		$(WAYLAND_PACKAGE_TEST_ROOT)/usr/include/viewporter-client-protocol.h
	@test ! -e \
		$(WAYLAND_PACKAGE_TEST_ROOT)/usr/include/fractional-scale-v1-client-protocol.h
	@test ! -e \
		$(WAYLAND_PACKAGE_TEST_ROOT)/usr/include/text-input-v3-client-protocol.h
	@if nm -u $(LIBRARY) $(UI_LIBRARY) | \
		awk '$$1 == "U" { print $$2 }' | \
		rg -q '^(wl_|pango_|cairo_|Fc[A-Z])'; then \
		echo "FAIL portable archives have Wayland or PangoCairo symbols"; \
		exit 1; \
	fi
	@if nm -u $(WAYLAND_LIBRARY) | awk '$$1 == "U" { print $$2 }' | \
		rg -q '^(gtk_|gdk_|X[A-Z]|vk|egl|gl[A-Z])'; then \
		echo "FAIL Wayland archive has toolkit or other window-system symbols"; \
		exit 1; \
	fi

test-opengl-packages: $(OPENGL_PACKAGE_TEST_SOURCE) \
		$(X11_OPENGL_PACKAGE_TEST_SOURCE) $(WAYLAND_OPENGL_PACKAGE_TEST_SOURCE) \
		$(OPENGL_RENDERER_PKG_CONFIG) $(X11_OPENGL_PKG_CONFIG) \
		$(WAYLAND_OPENGL_PKG_CONFIG) $(OPENGL_RENDERER_LIBRARY) \
		$(X11_OPENGL_LIBRARY) $(WAYLAND_OPENGL_LIBRARY) $(X11_LIBRARY) \
		$(WAYLAND_LIBRARY) $(UI_LIBRARY) $(LIBRARY)
	$(RM) -r $(OPENGL_PACKAGE_TEST_ROOT)
	$(MAKE) install-x11-opengl PREFIX=$(OPENGL_PACKAGE_TEST_ROOT)/usr
	$(MAKE) install-wayland-opengl PREFIX=$(OPENGL_PACKAGE_TEST_ROOT)/usr
	test "$$(PKG_CONFIG_PATH=$(OPENGL_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --modversion boxrig-render-ogl)" = "0.0.0"
	test "$$(PKG_CONFIG_PATH=$(OPENGL_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --modversion boxrig-x11-ogl)" = "0.0.0"
	test "$$(PKG_CONFIG_PATH=$(OPENGL_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --modversion boxrig-wayland-ogl)" = "0.0.0"
	$(CC) $(CFLAGS) $(PROJECT_CFLAGS) \
		$$(PKG_CONFIG_PATH=$(OPENGL_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --cflags --static boxrig-render-ogl) \
		$(OPENGL_PACKAGE_TEST_SOURCE) -o $(OPENGL_PACKAGE_TEST_BINARY) \
		$$(PKG_CONFIG_PATH=$(OPENGL_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --libs --static boxrig-render-ogl) \
		$$(pkg-config --libs egl)
	$(XVFB_RUN) -a env LIBGL_ALWAYS_SOFTWARE=1 \
		$(OPENGL_PACKAGE_TEST_BINARY)
	$(CC) $(CFLAGS) $(PROJECT_CFLAGS) \
		$$(PKG_CONFIG_PATH=$(OPENGL_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --cflags --static boxrig-x11-ogl) \
		$(X11_OPENGL_PACKAGE_TEST_SOURCE) \
		-o $(X11_OPENGL_PACKAGE_TEST_BINARY) \
		$$(PKG_CONFIG_PATH=$(OPENGL_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --libs --static boxrig-x11-ogl)
	$(X11_OPENGL_PACKAGE_TEST_BINARY)
	$(CC) $(CFLAGS) $(PROJECT_CFLAGS) \
		$$(PKG_CONFIG_PATH=$(OPENGL_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --cflags --static boxrig-wayland-ogl) \
		$(WAYLAND_OPENGL_PACKAGE_TEST_SOURCE) \
		-o $(WAYLAND_OPENGL_PACKAGE_TEST_BINARY) \
		$$(PKG_CONFIG_PATH=$(OPENGL_PACKAGE_TEST_ROOT)/usr/lib/pkgconfig \
		pkg-config --libs --static boxrig-wayland-ogl)
	$(WAYLAND_OPENGL_PACKAGE_TEST_BINARY)
	@if rg -n '\b(EGLDisplay|EGLContext|EGLSurface|GLXContext|Display|Window|wl_display|wl_surface)\b' \
		$(OPENGL_RENDERER_HEADERS); then \
		echo "FAIL public OpenGL renderer headers expose window-system types"; \
		exit 1; \
	fi
	@if nm -u $(X11_LIBRARY) $(WAYLAND_LIBRARY) | \
		awk '$$1 == "U" { print $$2 }' | rg -q '^(egl|gl[A-Z])'; then \
		echo "FAIL software frontend archives have EGL or OpenGL symbols"; \
		exit 1; \
	fi

# Installed public ABI and binary dependency checks run in the complete suite.

.PHONY: test-wgl-package-amd64
test: test-wgl-package-amd64
test-wgl-package-amd64: tests/win32/test_wgl_package.c tools/check-wgl-package.mjs win32-opengl-amd64
	$(MAKE) install-win32-opengl-amd64 PREFIX=$(abspath $(BUILD_DIR)/tests/wgl-package-amd64)/usr
	$(MINGW_AMD64_CC) $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_wgl_package.c $$(PKG_CONFIG_LIBDIR=$(abspath $(BUILD_DIR)/tests/wgl-package-amd64)/usr/lib/pkgconfig pkg-config --cflags boxrig-win32-ogl) -Wl,-Bstatic $$(PKG_CONFIG_LIBDIR=$(abspath $(BUILD_DIR)/tests/wgl-package-amd64)/usr/lib/pkgconfig pkg-config --libs --static boxrig-win32-ogl) -Wl,-Bdynamic -o $(abspath $(BUILD_DIR)/tests/wgl-package-amd64)/test_wgl_package-static.exe
	$(MINGW_AMD64_CC) $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_wgl_package.c $$(PKG_CONFIG_LIBDIR=$(abspath $(BUILD_DIR)/tests/wgl-package-amd64)/usr/lib/pkgconfig pkg-config --cflags --libs boxrig-win32-ogl) -o $(abspath $(BUILD_DIR)/tests/wgl-package-amd64)/test_wgl_package-shared.exe
	cp $(abspath $(BUILD_DIR)/tests/wgl-package-amd64)/usr/bin/*.dll $(abspath $(BUILD_DIR)/tests/wgl-package-amd64)/usr/lib/*.a $(abspath $(BUILD_DIR)/tests/wgl-package-amd64)
	node tools/check-wgl-package.mjs x86_64-w64-mingw32-objdump $(MINGW_AMD64_NM) $(abspath $(BUILD_DIR)/tests/wgl-package-amd64) $(BUILD_DIR)/test-results/step20-8/package-amd64

.PHONY: test-wgl-package-i686
test: test-wgl-package-i686
test-wgl-package-i686: tests/win32/test_wgl_package.c tools/check-wgl-package.mjs win32-opengl-i686
	$(MAKE) install-win32-opengl-i686 PREFIX=$(abspath $(BUILD_DIR)/tests/wgl-package-i686)/usr
	$(MINGW_I686_CC) $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_wgl_package.c $$(PKG_CONFIG_LIBDIR=$(abspath $(BUILD_DIR)/tests/wgl-package-i686)/usr/lib/pkgconfig pkg-config --cflags boxrig-win32-ogl) -Wl,-Bstatic $$(PKG_CONFIG_LIBDIR=$(abspath $(BUILD_DIR)/tests/wgl-package-i686)/usr/lib/pkgconfig pkg-config --libs --static boxrig-win32-ogl) -Wl,-Bdynamic -o $(abspath $(BUILD_DIR)/tests/wgl-package-i686)/test_wgl_package-static.exe
	$(MINGW_I686_CC) $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_wgl_package.c $$(PKG_CONFIG_LIBDIR=$(abspath $(BUILD_DIR)/tests/wgl-package-i686)/usr/lib/pkgconfig pkg-config --cflags --libs boxrig-win32-ogl) -o $(abspath $(BUILD_DIR)/tests/wgl-package-i686)/test_wgl_package-shared.exe
	cp $(abspath $(BUILD_DIR)/tests/wgl-package-i686)/usr/bin/*.dll $(abspath $(BUILD_DIR)/tests/wgl-package-i686)/usr/lib/*.a $(abspath $(BUILD_DIR)/tests/wgl-package-i686)
	node tools/check-wgl-package.mjs i686-w64-mingw32-objdump $(MINGW_I686_NM) $(abspath $(BUILD_DIR)/tests/wgl-package-i686) $(BUILD_DIR)/test-results/step20-8/package-i686

.PHONY: test-win32-sdk
test: test-win32-sdk
test-win32-sdk: win32-opengl
	sh tests/win32/check_sdk.sh amd64 $(MINGW_AMD64_CC) x86_64-w64-mingw32-objdump
	sh tests/win32/check_sdk.sh i686 $(MINGW_I686_CC) i686-w64-mingw32-objdump

.PHONY: test-background-effect-packages
test: test-background-effect-packages
test-background-effect-packages:
	sh tests/gtk/check_background_packages.sh $(abspath $(BUILD_DIR)/tests/background-effect-package-root) "$(CC)"

.PHONY: test-notification-package
test: test-notification-package
test-notification-package:
	sh tests/notification/check_package.sh $(abspath $(BUILD_DIR)/tests/notification-package-root) "$(CC)"

.PHONY: test-packages test-arduino-package test-arduino-consumers
test: test-arduino-package
test-arduino-package:
	bash tests/check_arduino_package.sh

# Optional toolchain test. No attached board or upload permission is required.
test-arduino-consumers: test-arduino-package
	bash tests/check_arduino_consumers.sh "artifacts/boxrig-$$(npx --yes screw-up format -f -e '{version}')-arduino.zip"

test: test-package-scripts
.PHONY: test-package-scripts
test-package-scripts:
	bash tests/check_package_scripts.sh

.PHONY: test-release
test: test-release
test-release:
	bash tests/check_release.sh

test: test-packages
test-packages:
	bash tests/check_packages.sh "$(CC)" "$(MINGW_AMD64_CC)" "$(MINGW_I686_CC)"
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/package-consumers/amd64.exe)
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/package-consumers/i686.exe)
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/package-consumers/amd64-selection_history.exe)
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/package-consumers/amd64-selection_layout_provider.exe)
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/package-consumers/i686-selection_history.exe)
	$(WINE_RUN) $(abspath $(BUILD_DIR)/tests/package-consumers/i686-selection_layout_provider.exe)
