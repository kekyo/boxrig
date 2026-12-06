.PHONY: boxrig-term-gtk4 boxrig-term-gtk3 boxrig-term-wayland force-wayland-example-config

WAYLAND_EXAMPLE_CONFIG_STAMP := \
	$(BUILD_DIR)/generated/wayland/boxrig-term-libdecor.config
WAYLAND_EXAMPLE_PREVIOUS_CONFIG := \
	$(shell sed -n '1p' $(WAYLAND_EXAMPLE_CONFIG_STAMP) 2>/dev/null)
ifneq ($(WAYLAND_EXAMPLE_PREVIOUS_CONFIG),$(WAYLAND_LIBDECOR_ENABLED))
WAYLAND_EXAMPLE_CONFIG_PREREQUISITE := force-wayland-example-config
else
WAYLAND_EXAMPLE_CONFIG_PREREQUISITE :=
endif

# The XDG opener is sample-owned; installed C libraries have no cardio/GIO dependency.
POSIX_URI_CPPFLAGS := $(shell pkg-config --cflags gio-2.0)
POSIX_URI_LIBS := $(shell pkg-config --libs gio-2.0) -lstdc++ -pthread
POSIX_URI_SOURCE := examples/boxrig_term/posix/uri_launcher.cpp
POSIX_URI_HEADERS := examples/boxrig_term/posix/uri_launcher.h examples/boxrig_term/posix/uri_launcher_glib.h
POSIX_URI_OBJECT := $(BUILD_DIR)/boxrig_term/uri_launcher.o

EXAMPLE_BINARY := $(BUILD_DIR)/boxrig_term/x11/boxrig_term
GTK4_EXAMPLE_BINARY := $(BUILD_DIR)/boxrig_term/gtk4/boxrig_term
GTK3_EXAMPLE_BINARY := $(BUILD_DIR)/boxrig_term/gtk3/boxrig_term
WAYLAND_EXAMPLE_BINARY := $(BUILD_DIR)/boxrig_term/wayland/boxrig_term

EXAMPLE_SOURCES := examples/boxrig_term/x11/main.c \
	examples/boxrig_term/x11/application.c \
	examples/boxrig_term/x11/native_host.c \
	examples/boxrig_term/x11/event_loop.c \
	examples/boxrig_term/x11/wm_sync.c \
	examples/boxrig_term/common/runtime_info.c \
	examples/boxrig_term/common/posix_application.c \
	examples/boxrig_term/common/mouse_policy.c \
	examples/boxrig_term/common/text_policy.c \
	examples/boxrig_term/common/color_demo.c \
	examples/boxrig_term/common/font_demo.c \
	examples/boxrig_term/common/decoration_demo.c \
	examples/boxrig_term/common/background_demo.c \
	examples/boxrig_term/common/scrollbar_demo.c \
	examples/boxrig_term/common/link_gesture.c \
	$(POSIX_URI_OBJECT)
GTK4_EXAMPLE_SOURCES := examples/boxrig_term/gtk4/main.c \
	examples/boxrig_term/gtk4/application.c \
	examples/boxrig_term/gtk4/event_source.c \
	examples/boxrig_term/gtk4/event_source_policy.c \
	examples/boxrig_term/gtk4/native_host.c \
	examples/boxrig_term/common/runtime_info.c \
	examples/boxrig_term/common/posix_application.c \
	examples/boxrig_term/common/mouse_policy.c \
	examples/boxrig_term/common/text_policy.c \
	examples/boxrig_term/common/color_demo.c \
	examples/boxrig_term/common/font_demo.c \
	examples/boxrig_term/common/decoration_demo.c \
	examples/boxrig_term/common/background_demo.c \
	examples/boxrig_term/common/scrollbar_demo.c \
	examples/boxrig_term/common/link_gesture.c \
	$(POSIX_URI_OBJECT)
GTK3_EXAMPLE_SOURCES := examples/boxrig_term/gtk3/main.c \
	examples/boxrig_term/gtk3/application.c \
	examples/boxrig_term/gtk3/event_source.c \
	examples/boxrig_term/gtk3/event_source_policy.c \
	examples/boxrig_term/gtk3/geometry_trace.c \
	examples/boxrig_term/gtk3/native_host.c \
	examples/boxrig_term/gtk3/resize_frame.c \
	examples/boxrig_term/common/runtime_info.c \
	examples/boxrig_term/common/posix_application.c \
	examples/boxrig_term/common/mouse_policy.c \
	examples/boxrig_term/common/text_policy.c \
	examples/boxrig_term/common/color_demo.c \
	examples/boxrig_term/common/font_demo.c \
	examples/boxrig_term/common/decoration_demo.c \
	examples/boxrig_term/common/background_demo.c \
	examples/boxrig_term/common/scrollbar_demo.c \
	examples/boxrig_term/common/link_gesture.c \
	$(POSIX_URI_OBJECT)
WAYLAND_EXAMPLE_SOURCES := examples/boxrig_term/wayland/main.c \
	examples/boxrig_term/wayland/application.c \
	examples/boxrig_term/wayland/native_host.c \
	examples/boxrig_term/wayland/pointer.c \
	examples/boxrig_term/wayland/event_loop.c \
	examples/boxrig_term/wayland/decoration_policy.c \
	examples/boxrig_term/wayland/root_backing_policy.c \
	examples/boxrig_term/wayland/shortcut_policy.c \
	examples/boxrig_term/common/runtime_info.c \
	examples/boxrig_term/common/posix_application.c \
	examples/boxrig_term/common/mouse_policy.c \
	examples/boxrig_term/common/text_policy.c \
	examples/boxrig_term/common/color_demo.c \
	examples/boxrig_term/common/font_demo.c \
	examples/boxrig_term/common/decoration_demo.c \
	examples/boxrig_term/common/background_demo.c \
	examples/boxrig_term/common/scrollbar_demo.c \
	examples/boxrig_term/common/link_gesture.c \
	$(POSIX_URI_OBJECT)

boxrig-term-gtk4: $(GTK4_EXAMPLE_BINARY)

boxrig-term-gtk3: $(GTK3_EXAMPLE_BINARY)

boxrig-term-wayland: $(WAYLAND_EXAMPLE_BINARY)

$(EXAMPLE_BINARY) $(BUILD_DIR)/boxrig_term/x11/boxrig_term_work $(BUILD_DIR)/boxrig_term/x11/boxrig_term_image_work: $(EXAMPLE_SOURCES) \
		examples/boxrig_term/x11/output_frame.h \
	$(UI_HEADERS) $(X11_HEADERS) include/boxrig/posix.h \
	$(X11_OPENGL_LIBRARY) $(X11_LIBRARY) $(OPENGL_RENDERER_LIBRARY) \
	$(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) \
	examples/boxrig_term/rules.mk src/build-config.mk | $(BUILD_DIR)/boxrig_term/x11
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(X11_CPPFLAGS) $(XEXT_CPPFLAGS) $(DBUS_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) $(EXAMPLE_SOURCES) $(UPDATE_PROBE_SOURCE) $(UPDATE_PROBE_FLAGS) \
		$(X11_OPENGL_LIBRARY) $(X11_LIBRARY) $(OPENGL_RENDERER_LIBRARY) \
		$(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) \
		$(X11_LIBS) $(XEXT_LIBS) $(DBUS_LIBS) $(OPENGL_RENDERER_LIBS) \
		-lutil $(POSIX_URI_LIBS) -o $@

$(GTK4_EXAMPLE_BINARY): $(GTK4_EXAMPLE_SOURCES) \
	$(UI_HEADERS) $(GTK4_HEADERS) include/boxrig/posix.h \
	$(GTK4_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) \
	$(LIBRARY) \
	examples/boxrig_term/rules.mk src/build-config.mk | $(BUILD_DIR)/boxrig_term/gtk4
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) \
		$(GTK4_EXAMPLE_SOURCES) \
		$(GTK4_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) \
		$(LIBRARY) $(GTK4_LIBS) -lutil $(POSIX_URI_LIBS) -o $@

GTK3_GRAYSCALE_SAMPLE := $(BUILD_DIR)/boxrig_term/gtk3/boxrig_term_grayscale

$(GTK3_EXAMPLE_BINARY) $(BUILD_DIR)/boxrig_term/gtk3/boxrig_term_work $(BUILD_DIR)/boxrig_term/gtk3/boxrig_term_image_work $(GTK3_GRAYSCALE_SAMPLE): $(GTK3_EXAMPLE_SOURCES) \
	examples/boxrig_term/gtk3/geometry_trace.h \
	examples/boxrig_term/gtk3/resize_frame.h \
	$(UI_HEADERS) $(GTK3_HEADERS) include/boxrig/posix.h \
	$(GTK3_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) \
	$(LIBRARY) \
	examples/boxrig_term/rules.mk src/build-config.mk | $(BUILD_DIR)/boxrig_term/gtk3
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) \
		$(GTK3_EXAMPLE_SOURCES) $(UPDATE_PROBE_SOURCE) $(UPDATE_PROBE_FLAGS) \
		$(GTK3_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) \
		$(LIBRARY) $(GTK3_LIBS) -lutil $(POSIX_URI_LIBS) -o $@

$(WAYLAND_EXAMPLE_BINARY): $(WAYLAND_EXAMPLE_SOURCES) \
		examples/boxrig_term/rules.mk \
		$(WAYLAND_EXAMPLE_CONFIG_PREREQUISITE) \
		examples/boxrig_term/wayland/application.h \
		examples/boxrig_term/wayland/application_internal.h \
		examples/boxrig_term/wayland/decoration_policy.h \
		examples/boxrig_term/wayland/root_backing_policy.h \
		examples/boxrig_term/wayland/shortcut_policy.h \
		$(UI_HEADERS) $(WAYLAND_HEADERS) include/boxrig/posix.h \
		include/boxrig/session.h $(WAYLAND_XDG_SHELL_HEADER) \
		$(WAYLAND_XDG_SHELL_SOURCE) $(WAYLAND_XDG_DECORATION_HEADER) \
		$(WAYLAND_XDG_DECORATION_SOURCE) $(WAYLAND_OPENGL_LIBRARY) \
		$(WAYLAND_LIBRARY) $(NOTIFICATION_LIBRARY) $(OPENGL_RENDERER_LIBRARY) \
		$(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) \
		src/build-config.mk | $(BUILD_DIR)/boxrig_term/wayland
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) \
		-I$(WAYLAND_PROTOCOL_DIR) $(WAYLAND_CLIENT_CPPFLAGS) $(WAYLAND_EXAMPLE_CURSOR_CPPFLAGS) \
		$(WAYLAND_EXAMPLE_LIBDECOR_CPPFLAGS) \
		$(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(WAYLAND_EXAMPLE_SOURCES) $(WAYLAND_XDG_SHELL_SOURCE) \
		$(WAYLAND_XDG_DECORATION_SOURCE) $(WAYLAND_OPENGL_LIBRARY) \
		$(WAYLAND_LIBRARY) $(NOTIFICATION_LIBRARY) $(OPENGL_RENDERER_LIBRARY) \
		$(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) \
		$(WAYLAND_EXAMPLE_PRIVATE_ARCHIVE_LDFLAGS) \
		$(WAYLAND_CLIENT_LIBS) $(WAYLAND_EXAMPLE_CURSOR_LIBS) $(WAYLAND_OPENGL_LIBS) $(PANGO_CAIRO_LIBS) \
		$(WAYLAND_EXAMPLE_LIBDECOR_LIBS) -lutil $(POSIX_URI_LIBS) -o $@
	@printf 'native Wayland sample libdecor: %s (%s)\n' \
		"$(WAYLAND_LIBDECOR_ENABLED)" "$(WAYLAND_LIBDECOR_VERSION)"
	@printf '%s\n' "$(WAYLAND_LIBDECOR_ENABLED)" \
		>"$(WAYLAND_EXAMPLE_CONFIG_STAMP)"

force-wayland-example-config:

$(POSIX_URI_OBJECT): $(POSIX_URI_SOURCE) $(POSIX_URI_HEADERS) deps/cardio/include/cardio.h examples/boxrig_term/rules.mk src/build-config.mk
	@mkdir -p $(@D)
	$(CXX) $(CPPFLAGS) $(POSIX_URI_CPPFLAGS) -Ideps/cardio/include -DCARDIO_WITH_GLIB=1 -DCARDIO_WITH_GIO=1 $(CFLAGS) -std=c++20 $(WARNINGS) -c $< -o $@

$(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY): examples/boxrig_term/common/color_demo.h

$(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY): examples/boxrig_term/common/font_demo.h
