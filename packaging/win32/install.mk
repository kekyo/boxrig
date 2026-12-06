# Basic Win32 SDK installation has no optional renderer dependencies.
WIN32_SOFTWARE_HEADERS := $(filter-out include/boxrig/win32/d3d11_component.h include/boxrig/win32/opengl.h include/boxrig/win32/opengl_component.h include/boxrig/win32/wgl.h,$(wildcard include/boxrig/win32/*.h))

.PHONY: install-win32-amd64
install-win32-amd64: $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) examples/win32/component.c examples/win32/host_opacity.c examples/win32/pty.c packaging/win32/boxrig-win32.pc
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) $(DESTDIR)$(PKGCONFIGDIR) $(DESTDIR)$(INCLUDEDIR)/boxrig/ui $(DESTDIR)$(INCLUDEDIR)/boxrig/win32 $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32
	$(INSTALL) -m 644 $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) $(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) include/boxrig/ui.h include/boxrig/session.h include/boxrig/win32.h $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 $(wildcard include/boxrig/ui/*.h) $(DESTDIR)$(INCLUDEDIR)/boxrig/ui
	$(INSTALL) -m 644 $(WIN32_SOFTWARE_HEADERS) $(DESTDIR)$(INCLUDEDIR)/boxrig/win32
	$(INSTALL) -m 644 packaging/win32/boxrig-win32.pc $(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -m 644 examples/win32/component.c examples/win32/host_opacity.c examples/win32/pty.c $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32
	$(INSTALL) -m 644 examples/win32/external_scrollbar.h $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32

install-win32-opengl-amd64: install-win32-amd64

.PHONY: install-win32-i686
install-win32-i686: $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) examples/win32/component.c examples/win32/host_opacity.c examples/win32/pty.c packaging/win32/boxrig-win32.pc
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) $(DESTDIR)$(PKGCONFIGDIR) $(DESTDIR)$(INCLUDEDIR)/boxrig/ui $(DESTDIR)$(INCLUDEDIR)/boxrig/win32 $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32
	$(INSTALL) -m 644 $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) $(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) include/boxrig/ui.h include/boxrig/session.h include/boxrig/win32.h $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 $(wildcard include/boxrig/ui/*.h) $(DESTDIR)$(INCLUDEDIR)/boxrig/ui
	$(INSTALL) -m 644 $(WIN32_SOFTWARE_HEADERS) $(DESTDIR)$(INCLUDEDIR)/boxrig/win32
	$(INSTALL) -m 644 packaging/win32/boxrig-win32.pc $(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -m 644 examples/win32/component.c examples/win32/host_opacity.c examples/win32/pty.c $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32
	$(INSTALL) -m 644 examples/win32/external_scrollbar.h $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32

install-win32-opengl-i686: install-win32-i686

install-win32-opengl-amd64: win32-opengl-amd64 $(MINGW_AMD64_BUILD_DIR)/libboxrig-render-ogl.dll.a $(MINGW_AMD64_BUILD_DIR)/libboxrig-win32-ogl.dll.a
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) $(DESTDIR)$(PREFIX)/bin $(DESTDIR)$(PKGCONFIGDIR) $(DESTDIR)$(INCLUDEDIR)/boxrig/ui $(DESTDIR)$(INCLUDEDIR)/boxrig/render $(DESTDIR)$(INCLUDEDIR)/boxrig/win32
	$(INSTALL) -m 644 $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(MINGW_AMD64_OGL_LIBRARY) $(MINGW_AMD64_WGL_LIBRARY) $(MINGW_AMD64_BUILD_DIR)/libboxrig-render-ogl.dll.a $(MINGW_AMD64_BUILD_DIR)/libboxrig-win32-ogl.dll.a $(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 755 $(MINGW_AMD64_OGL_DLL) $(MINGW_AMD64_WGL_DLL) $(DESTDIR)$(PREFIX)/bin
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) include/boxrig/ui.h $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 $(wildcard include/boxrig/ui/*.h) $(DESTDIR)$(INCLUDEDIR)/boxrig/ui
	$(INSTALL) -m 644 $(OPENGL_RENDERER_HEADERS) $(DESTDIR)$(INCLUDEDIR)/boxrig/render
	$(INSTALL) -m 644 $(filter-out include/boxrig/win32/d3d11_component.h,$(wildcard include/boxrig/win32/*.h)) $(DESTDIR)$(INCLUDEDIR)/boxrig/win32
	$(INSTALL) -m 644 packaging/win32/boxrig-render-ogl.pc packaging/win32/boxrig-win32-ogl.pc $(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -m 644 examples/win32/renderer.c $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32

install-win32-opengl-i686: win32-opengl-i686 $(MINGW_I686_BUILD_DIR)/libboxrig-render-ogl.dll.a $(MINGW_I686_BUILD_DIR)/libboxrig-win32-ogl.dll.a
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) $(DESTDIR)$(PREFIX)/bin $(DESTDIR)$(PKGCONFIGDIR) $(DESTDIR)$(INCLUDEDIR)/boxrig/ui $(DESTDIR)$(INCLUDEDIR)/boxrig/render $(DESTDIR)$(INCLUDEDIR)/boxrig/win32
	$(INSTALL) -m 644 $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(MINGW_I686_OGL_LIBRARY) $(MINGW_I686_WGL_LIBRARY) $(MINGW_I686_BUILD_DIR)/libboxrig-render-ogl.dll.a $(MINGW_I686_BUILD_DIR)/libboxrig-win32-ogl.dll.a $(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 755 $(MINGW_I686_OGL_DLL) $(MINGW_I686_WGL_DLL) $(DESTDIR)$(PREFIX)/bin
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) include/boxrig/ui.h $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 $(wildcard include/boxrig/ui/*.h) $(DESTDIR)$(INCLUDEDIR)/boxrig/ui
	$(INSTALL) -m 644 $(OPENGL_RENDERER_HEADERS) $(DESTDIR)$(INCLUDEDIR)/boxrig/render
	$(INSTALL) -m 644 $(filter-out include/boxrig/win32/d3d11_component.h,$(wildcard include/boxrig/win32/*.h)) $(DESTDIR)$(INCLUDEDIR)/boxrig/win32
	$(INSTALL) -m 644 packaging/win32/boxrig-render-ogl.pc packaging/win32/boxrig-win32-ogl.pc $(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -m 644 examples/win32/renderer.c $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32

# Relocatable optional Direct3D SDKs, independently removable.

.PHONY: install-render-d3d11-amd64 install-win32-d3d11-amd64 uninstall-render-d3d11-amd64 uninstall-win32-d3d11-amd64
install-render-d3d11-amd64: render-d3d11-amd64 packaging/win32/boxrig-render-d3d11.pc examples/win32/d3d11_renderer.c
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) $(DESTDIR)$(PKGCONFIGDIR) $(DESTDIR)$(INCLUDEDIR)/boxrig/ui $(DESTDIR)$(INCLUDEDIR)/boxrig/render
	$(INSTALL) -m 644 $(D3D11_AMD64_LIBRARY) $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) include/boxrig/ui.h $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 $(wildcard include/boxrig/ui/*.h) $(DESTDIR)$(INCLUDEDIR)/boxrig/ui
	$(INSTALL) -m 644 include/boxrig/render/d3d11.h $(DESTDIR)$(INCLUDEDIR)/boxrig/render
	$(INSTALL) -m 644 packaging/win32/boxrig-render-d3d11.pc $(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -d $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32
	$(INSTALL) -m 644 examples/win32/d3d11_renderer.c $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32

install-win32-d3d11-amd64: install-render-d3d11-amd64 install-win32-amd64 win32-d3d11-amd64 packaging/win32/boxrig-win32-d3d11.pc examples/win32/d3d11_component.c
	$(INSTALL) -m 644 $(D3D11_MANAGED_AMD64_LIBRARY) $(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 include/boxrig/win32/d3d11_component.h $(DESTDIR)$(INCLUDEDIR)/boxrig/win32
	$(INSTALL) -m 644 packaging/win32/boxrig-win32-d3d11.pc $(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -m 644 examples/win32/d3d11_component.c $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32

uninstall-render-d3d11-amd64:
	rm -f $(DESTDIR)$(LIBDIR)/libboxrig-render-d3d11.a $(DESTDIR)$(PKGCONFIGDIR)/boxrig-render-d3d11.pc $(DESTDIR)$(INCLUDEDIR)/boxrig/render/d3d11.h $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32/d3d11_renderer.c

uninstall-win32-d3d11-amd64:
	rm -f $(DESTDIR)$(LIBDIR)/libboxrig-win32-d3d11.a $(DESTDIR)$(PKGCONFIGDIR)/boxrig-win32-d3d11.pc $(DESTDIR)$(INCLUDEDIR)/boxrig/win32/d3d11_component.h $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32/d3d11_component.c

.PHONY: install-render-d3d11-i686 install-win32-d3d11-i686 uninstall-render-d3d11-i686 uninstall-win32-d3d11-i686
install-render-d3d11-i686: render-d3d11-i686 packaging/win32/boxrig-render-d3d11.pc examples/win32/d3d11_renderer.c
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) $(DESTDIR)$(PKGCONFIGDIR) $(DESTDIR)$(INCLUDEDIR)/boxrig/ui $(DESTDIR)$(INCLUDEDIR)/boxrig/render
	$(INSTALL) -m 644 $(D3D11_I686_LIBRARY) $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_UI_LIBRARY) $(MINGW_I686_LIBRARY) $(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) include/boxrig/ui.h $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 $(wildcard include/boxrig/ui/*.h) $(DESTDIR)$(INCLUDEDIR)/boxrig/ui
	$(INSTALL) -m 644 include/boxrig/render/d3d11.h $(DESTDIR)$(INCLUDEDIR)/boxrig/render
	$(INSTALL) -m 644 packaging/win32/boxrig-render-d3d11.pc $(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -d $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32
	$(INSTALL) -m 644 examples/win32/d3d11_renderer.c $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32

install-win32-d3d11-i686: install-render-d3d11-i686 install-win32-i686 win32-d3d11-i686 packaging/win32/boxrig-win32-d3d11.pc examples/win32/d3d11_component.c
	$(INSTALL) -m 644 $(D3D11_MANAGED_I686_LIBRARY) $(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 include/boxrig/win32/d3d11_component.h $(DESTDIR)$(INCLUDEDIR)/boxrig/win32
	$(INSTALL) -m 644 packaging/win32/boxrig-win32-d3d11.pc $(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -m 644 examples/win32/d3d11_component.c $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32

uninstall-render-d3d11-i686:
	rm -f $(DESTDIR)$(LIBDIR)/libboxrig-render-d3d11.a $(DESTDIR)$(PKGCONFIGDIR)/boxrig-render-d3d11.pc $(DESTDIR)$(INCLUDEDIR)/boxrig/render/d3d11.h $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32/d3d11_renderer.c

uninstall-win32-d3d11-i686:
	rm -f $(DESTDIR)$(LIBDIR)/libboxrig-win32-d3d11.a $(DESTDIR)$(PKGCONFIGDIR)/boxrig-win32-d3d11.pc $(DESTDIR)$(INCLUDEDIR)/boxrig/win32/d3d11_component.h $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32/d3d11_component.c

.PHONY: install-core-win32-amd64 uninstall-core-win32-amd64 uninstall-win32-amd64 uninstall-win32-opengl-amd64
install-core-win32-amd64: $(MINGW_AMD64_LIBRARY) packaging/win32/boxrig.pc
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) $(DESTDIR)$(PKGCONFIGDIR) $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 $(MINGW_AMD64_LIBRARY) $(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 packaging/win32/boxrig.pc $(DESTDIR)$(PKGCONFIGDIR)

uninstall-core-win32-amd64:
	# Other installed modules may still contain core codec code and its notices.
	rm -f $(DESTDIR)$(LIBDIR)/libboxrig.a $(DESTDIR)$(PKGCONFIGDIR)/boxrig.pc $(addprefix $(DESTDIR)$(INCLUDEDIR)/boxrig/,$(notdir $(CORE_PUBLIC_HEADERS)))

# Shared core/UI files remain available for separately installed backends.
uninstall-win32-amd64:
	rm -f $(DESTDIR)$(LIBDIR)/libboxrig-win32.a $(DESTDIR)$(LIBDIR)/libboxrig-session.a $(DESTDIR)$(PKGCONFIGDIR)/boxrig-win32.pc
	rm -f $(DESTDIR)$(INCLUDEDIR)/boxrig/win32.h $(DESTDIR)$(INCLUDEDIR)/boxrig/session.h $(addprefix $(DESTDIR)$(INCLUDEDIR)/boxrig/win32/,$(notdir $(WIN32_SOFTWARE_HEADERS)))
	rm -f $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32/component.c $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32/pty.c $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32/external_scrollbar.h

uninstall-win32-opengl-amd64:
	rm -f $(DESTDIR)$(LIBDIR)/libboxrig-render-ogl.a $(DESTDIR)$(LIBDIR)/libboxrig-win32-ogl.a $(DESTDIR)$(LIBDIR)/libboxrig-render-ogl.dll.a $(DESTDIR)$(LIBDIR)/libboxrig-win32-ogl.dll.a
	rm -f $(DESTDIR)$(PREFIX)/bin/boxrig-render-ogl.dll $(DESTDIR)$(PREFIX)/bin/boxrig-win32-ogl.dll $(DESTDIR)$(PKGCONFIGDIR)/boxrig-render-ogl.pc $(DESTDIR)$(PKGCONFIGDIR)/boxrig-win32-ogl.pc
	rm -f $(DESTDIR)$(INCLUDEDIR)/boxrig/win32/opengl.h $(DESTDIR)$(INCLUDEDIR)/boxrig/win32/opengl_component.h $(DESTDIR)$(INCLUDEDIR)/boxrig/win32/wgl.h $(addprefix $(DESTDIR)$(INCLUDEDIR)/boxrig/render/,$(notdir $(OPENGL_RENDERER_HEADERS)))
	rm -f $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32/renderer.c

.PHONY: install-core-win32-i686 uninstall-core-win32-i686 uninstall-win32-i686 uninstall-win32-opengl-i686
install-core-win32-i686: $(MINGW_I686_LIBRARY) packaging/win32/boxrig.pc
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) $(DESTDIR)$(PKGCONFIGDIR) $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 $(MINGW_I686_LIBRARY) $(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 packaging/win32/boxrig.pc $(DESTDIR)$(PKGCONFIGDIR)

uninstall-core-win32-i686:
	# Other installed modules may still contain core codec code and its notices.
	rm -f $(DESTDIR)$(LIBDIR)/libboxrig.a $(DESTDIR)$(PKGCONFIGDIR)/boxrig.pc $(addprefix $(DESTDIR)$(INCLUDEDIR)/boxrig/,$(notdir $(CORE_PUBLIC_HEADERS)))

# Shared core/UI files remain available for separately installed backends.
uninstall-win32-i686:
	rm -f $(DESTDIR)$(LIBDIR)/libboxrig-win32.a $(DESTDIR)$(LIBDIR)/libboxrig-session.a $(DESTDIR)$(PKGCONFIGDIR)/boxrig-win32.pc
	rm -f $(DESTDIR)$(INCLUDEDIR)/boxrig/win32.h $(DESTDIR)$(INCLUDEDIR)/boxrig/session.h $(addprefix $(DESTDIR)$(INCLUDEDIR)/boxrig/win32/,$(notdir $(WIN32_SOFTWARE_HEADERS)))
	rm -f $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32/component.c $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32/pty.c $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32/external_scrollbar.h

uninstall-win32-opengl-i686:
	rm -f $(DESTDIR)$(LIBDIR)/libboxrig-render-ogl.a $(DESTDIR)$(LIBDIR)/libboxrig-win32-ogl.a $(DESTDIR)$(LIBDIR)/libboxrig-render-ogl.dll.a $(DESTDIR)$(LIBDIR)/libboxrig-win32-ogl.dll.a
	rm -f $(DESTDIR)$(PREFIX)/bin/boxrig-render-ogl.dll $(DESTDIR)$(PREFIX)/bin/boxrig-win32-ogl.dll $(DESTDIR)$(PKGCONFIGDIR)/boxrig-render-ogl.pc $(DESTDIR)$(PKGCONFIGDIR)/boxrig-win32-ogl.pc
	rm -f $(DESTDIR)$(INCLUDEDIR)/boxrig/win32/opengl.h $(DESTDIR)$(INCLUDEDIR)/boxrig/win32/opengl_component.h $(DESTDIR)$(INCLUDEDIR)/boxrig/win32/wgl.h $(addprefix $(DESTDIR)$(INCLUDEDIR)/boxrig/render/,$(notdir $(OPENGL_RENDERER_HEADERS)))
	rm -f $(DESTDIR)$(PREFIX)/share/boxrig/examples/win32/renderer.c
