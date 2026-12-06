.PHONY: install-core install-gtk4 install-gtk3 install-wayland install-render-ogl \
	install-x11-opengl install-wayland-opengl install-notification

install-gtk4: $(LIBRARY) $(UI_LIBRARY) $(GTK4_LIBRARY) \
		$(GTK4_HEADERS) $(UI_HEADERS) $(GTK4_PKG_CONFIG)
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/gtk4 \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/gtk \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/ui \
		$(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -m 644 $(LIBRARY) $(UI_LIBRARY) $(GTK4_LIBRARY) \
		$(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) include/boxrig/ui.h \
		include/boxrig/gtk4.h include/boxrig/ime.h $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 include/boxrig/ui/*.h \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/ui
	$(INSTALL) -m 644 include/boxrig/gtk4/*.h \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/gtk4
	$(INSTALL) -m 644 include/boxrig/gtk/*.h $(DESTDIR)$(INCLUDEDIR)/boxrig/gtk
	$(INSTALL) -m 644 $(GTK4_PKG_CONFIG) \
		$(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -d $(DESTDIR)$(PREFIX)/share/boxrig/examples/gtk4
	$(INSTALL) -m 644 examples/gtk4/external_scrollbar.h $(DESTDIR)$(PREFIX)/share/boxrig/examples/gtk4

install-gtk3: $(LIBRARY) $(UI_LIBRARY) $(GTK3_LIBRARY) \
		$(GTK3_HEADERS) $(UI_HEADERS) $(GTK3_PKG_CONFIG)
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/gtk3 \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/gtk \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/ui \
		$(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -m 644 $(LIBRARY) $(UI_LIBRARY) $(GTK3_LIBRARY) \
		$(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) include/boxrig/ui.h \
		include/boxrig/gtk3.h include/boxrig/ime.h $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 include/boxrig/ui/*.h \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/ui
	$(INSTALL) -m 644 include/boxrig/gtk3/*.h \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/gtk3
	$(INSTALL) -m 644 include/boxrig/gtk/*.h $(DESTDIR)$(INCLUDEDIR)/boxrig/gtk
	$(INSTALL) -m 644 $(GTK3_PKG_CONFIG) \
		$(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -d $(DESTDIR)$(PREFIX)/share/boxrig/examples/gtk3
	$(INSTALL) -m 644 examples/gtk3/external_scrollbar.h $(DESTDIR)$(PREFIX)/share/boxrig/examples/gtk3

install-wayland: $(LIBRARY) $(UI_LIBRARY) $(WAYLAND_LIBRARY) \
		$(WAYLAND_HEADERS) $(UI_HEADERS) $(WAYLAND_PKG_CONFIG)
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/ui \
		$(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -m 644 $(LIBRARY) $(UI_LIBRARY) $(WAYLAND_LIBRARY) \
		$(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) include/boxrig/ui.h \
		include/boxrig/wayland.h include/boxrig/ime.h $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 include/boxrig/ui/*.h \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/ui
	$(INSTALL) -m 644 $(WAYLAND_PKG_CONFIG) \
		$(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -d $(DESTDIR)$(INCLUDEDIR)/boxrig/wayland
	$(INSTALL) -m 644 include/boxrig/wayland/background_effect.h $(DESTDIR)$(INCLUDEDIR)/boxrig/wayland
	$(INSTALL) -d $(DESTDIR)$(PREFIX)/share/boxrig/examples/wayland
	$(INSTALL) -m 644 examples/wayland/external_scrollbar.h $(DESTDIR)$(PREFIX)/share/boxrig/examples/wayland

install-render-ogl: $(LIBRARY) $(UI_LIBRARY) $(OPENGL_RENDERER_LIBRARY) \
		$(OPENGL_RENDERER_HEADERS) $(UI_HEADERS) $(OPENGL_RENDERER_PKG_CONFIG)
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/render \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/ui \
		$(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -m 644 $(LIBRARY) $(UI_LIBRARY) $(OPENGL_RENDERER_LIBRARY) \
		$(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) include/boxrig/ui.h \
		$(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 include/boxrig/ui/*.h \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/ui
	$(INSTALL) -m 644 $(OPENGL_RENDERER_HEADERS) \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/render
	$(INSTALL) -m 644 $(OPENGL_RENDERER_PKG_CONFIG) \
		$(DESTDIR)$(PKGCONFIGDIR)

install-x11-opengl: $(LIBRARY) $(UI_LIBRARY) $(X11_LIBRARY) \
		$(OPENGL_RENDERER_LIBRARY) $(X11_OPENGL_LIBRARY) $(X11_HEADERS) \
		$(OPENGL_RENDERER_HEADERS) $(UI_HEADERS) \
		$(OPENGL_RENDERER_PKG_CONFIG) $(X11_OPENGL_PKG_CONFIG)
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/render \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/ui \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/x11 \
		$(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -m 644 $(LIBRARY) $(UI_LIBRARY) $(X11_LIBRARY) \
		$(OPENGL_RENDERER_LIBRARY) $(X11_OPENGL_LIBRARY) \
		$(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) include/boxrig/ui.h \
		include/boxrig/x11.h $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 include/boxrig/ui/*.h \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/ui
	$(INSTALL) -m 644 include/boxrig/x11/*.h \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/x11
	$(INSTALL) -m 644 $(OPENGL_RENDERER_HEADERS) \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/render
	$(INSTALL) -m 644 $(OPENGL_RENDERER_PKG_CONFIG) \
		$(X11_OPENGL_PKG_CONFIG) $(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -d $(DESTDIR)$(PREFIX)/share/boxrig/examples/x11
	$(INSTALL) -m 644 examples/x11/external_scrollbar.h $(DESTDIR)$(PREFIX)/share/boxrig/examples/x11

install-wayland-opengl: $(LIBRARY) $(UI_LIBRARY) $(WAYLAND_LIBRARY) \
		$(OPENGL_RENDERER_LIBRARY) $(WAYLAND_OPENGL_LIBRARY) \
		$(WAYLAND_HEADERS) $(WAYLAND_OPENGL_HEADERS) \
		$(OPENGL_RENDERER_HEADERS) $(UI_HEADERS) $(WAYLAND_PKG_CONFIG) \
		$(OPENGL_RENDERER_PKG_CONFIG) $(WAYLAND_OPENGL_PKG_CONFIG)
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/render \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/ui \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/wayland \
		$(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -m 644 $(LIBRARY) $(UI_LIBRARY) $(WAYLAND_LIBRARY) \
		$(OPENGL_RENDERER_LIBRARY) $(WAYLAND_OPENGL_LIBRARY) \
		$(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) include/boxrig/ui.h \
		include/boxrig/wayland.h include/boxrig/ime.h $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 include/boxrig/ui/*.h \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/ui
	$(INSTALL) -m 644 $(WAYLAND_OPENGL_HEADERS) \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/wayland
	$(INSTALL) -m 644 include/boxrig/wayland/background_effect.h $(DESTDIR)$(INCLUDEDIR)/boxrig/wayland
	$(INSTALL) -m 644 $(OPENGL_RENDERER_HEADERS) \
		$(DESTDIR)$(INCLUDEDIR)/boxrig/render
	$(INSTALL) -m 644 $(WAYLAND_PKG_CONFIG) \
		$(OPENGL_RENDERER_PKG_CONFIG) $(WAYLAND_OPENGL_PKG_CONFIG) \
		$(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -d $(DESTDIR)$(PREFIX)/share/boxrig/examples/wayland
	$(INSTALL) -m 644 examples/wayland/external_scrollbar.h $(DESTDIR)$(PREFIX)/share/boxrig/examples/wayland

install-notification: $(NOTIFICATION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(NOTIFICATION_HEADERS) pkgconfig/boxrig-notification.pc install-common-licenses
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) $(DESTDIR)$(INCLUDEDIR)/boxrig/notification $(DESTDIR)$(INCLUDEDIR)/boxrig/ui $(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -m 644 $(NOTIFICATION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) include/boxrig/ui.h $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 $(NOTIFICATION_HEADERS) $(DESTDIR)$(INCLUDEDIR)/boxrig/notification
	$(INSTALL) -m 644 include/boxrig/ui/*.h $(DESTDIR)$(INCLUDEDIR)/boxrig/ui
	$(INSTALL) -m 644 pkgconfig/boxrig-notification.pc $(DESTDIR)$(PKGCONFIGDIR)

.PHONY: install-background-wayland install-background-gtk3 install-background-gtk4
install-background-wayland: $(BACKGROUND_WAYLAND_LIBRARY) pkgconfig/boxrig-background-wayland.pc
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) $(DESTDIR)$(INCLUDEDIR)/boxrig/wayland $(DESTDIR)$(INCLUDEDIR)/boxrig/ui $(DESTDIR)$(PKGCONFIGDIR)
	$(INSTALL) -m 644 $(BACKGROUND_WAYLAND_LIBRARY) $(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) include/boxrig/ui.h $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 include/boxrig/ui/*.h $(DESTDIR)$(INCLUDEDIR)/boxrig/ui
	$(INSTALL) -m 644 include/boxrig/wayland/background_effect.h $(DESTDIR)$(INCLUDEDIR)/boxrig/wayland
	$(INSTALL) -m 644 pkgconfig/boxrig-background-wayland.pc $(DESTDIR)$(PKGCONFIGDIR)
install-background-gtk3: install-background-wayland $(BACKGROUND_GTK3_LIBRARY) pkgconfig/boxrig-background-gtk3.pc
	$(INSTALL) -d $(DESTDIR)$(INCLUDEDIR)/boxrig/gtk3
	$(INSTALL) -m 644 $(BACKGROUND_GTK3_LIBRARY) $(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 include/boxrig/gtk3/background_effect.h $(DESTDIR)$(INCLUDEDIR)/boxrig/gtk3
	$(INSTALL) -m 644 pkgconfig/boxrig-background-gtk3.pc $(DESTDIR)$(PKGCONFIGDIR)
install-background-gtk4: install-background-wayland $(BACKGROUND_GTK4_LIBRARY) $(BACKGROUND_GTK4_PKG_CONFIG)
	$(INSTALL) -d $(DESTDIR)$(INCLUDEDIR)/boxrig/gtk4
	$(INSTALL) -m 644 $(BACKGROUND_GTK4_LIBRARY) $(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 include/boxrig/gtk4/background_effect.h $(DESTDIR)$(INCLUDEDIR)/boxrig/gtk4
	$(INSTALL) -m 644 $(BACKGROUND_GTK4_PKG_CONFIG) $(DESTDIR)$(PKGCONFIGDIR)

install-core: $(LIBRARY) $(SDK_CONFIG) install-common-licenses
	$(INSTALL) -d $(DESTDIR)$(LIBDIR) $(DESTDIR)$(INCLUDEDIR)/boxrig
	$(INSTALL) -m 644 $(LIBRARY) $(DESTDIR)$(LIBDIR)
	$(INSTALL) -m 644 $(CORE_SDK_HEADERS) $(DESTDIR)$(INCLUDEDIR)/boxrig
