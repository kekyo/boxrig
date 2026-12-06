.PHONY: verify-native-gtk4-archive verify-native-gtk3-archive

GTK_RENDER_CONFIG := $(BUILD_DIR)/gtk-render.config
ifneq ($(shell cat $(GTK_RENDER_CONFIG) 2>/dev/null),$(GTK_OPENGL))
GTK_RENDER_CONFIG_PREREQUISITE := force-gtk-render-config
endif

GTK4_SOURCES := $(wildcard src/gtk4/*.c)
GTK4_OBJECTS := $(patsubst src/gtk4/%.c,$(BUILD_DIR)/gtk4/%.o,$(GTK4_SOURCES)) \
	$(BUILD_DIR)/gtk4/pangocairo_renderer.o $(BUILD_DIR)/gtk4/accessible_text.o
GTK4_HEADERS := include/boxrig/gtk4.h include/boxrig/ime.h $(wildcard include/boxrig/gtk4/*.h) $(wildcard include/boxrig/gtk/*.h)
GTK3_SOURCES := $(wildcard src/gtk3/*.c)
GTK3_OBJECTS := $(patsubst src/gtk3/%.c,$(BUILD_DIR)/gtk3/%.o,$(GTK3_SOURCES)) \
	$(BUILD_DIR)/gtk3/pangocairo_renderer.o $(BUILD_DIR)/gtk3/accessible_text.o
GTK3_HEADERS := include/boxrig/gtk3.h include/boxrig/ime.h $(wildcard include/boxrig/gtk3/*.h) $(wildcard include/boxrig/gtk/*.h)

GTK3_OBJECTS += $(PANGO_CANDIDATE_OBJECT)
GTK4_OBJECTS += $(PANGO_CANDIDATE_OBJECT)

GTK3_OBJECTS += $(IME_OBJECTS) $(BUILD_DIR)/gtk3/ime_probe.o
GTK4_OBJECTS += $(IME_OBJECTS) $(BUILD_DIR)/gtk4/ime_probe.o

GTK4_LIBRARY := $(BUILD_DIR)/libboxrig-gtk4.a
GTK3_LIBRARY := $(BUILD_DIR)/libboxrig-gtk3.a

ifeq ($(GTK_OPENGL),1)
# The candidate painter is already included for the Cairo backend.
GTK3_OBJECTS += $(BUILD_DIR)/gtk3/gl_area.o $(BUILD_DIR)/gtk3/gl_surface.o $(filter-out $(PANGO_CANDIDATE_OBJECT),$(OPENGL_RENDERER_OBJECTS))
GTK4_OBJECTS += $(BUILD_DIR)/gtk4/gl_area.o $(BUILD_DIR)/gtk4/gl_surface.o $(filter-out $(PANGO_CANDIDATE_OBJECT),$(OPENGL_RENDERER_OBJECTS))
endif

GTK4_PKG_CONFIG := $(if $(filter 0,$(GTK_OPENGL)),pkgconfig/cairo/boxrig-gtk4.pc,pkgconfig/boxrig-gtk4.pc)
GTK3_PKG_CONFIG := $(if $(filter 0,$(GTK_OPENGL)),pkgconfig/cairo/boxrig-gtk3.pc,pkgconfig/boxrig-gtk3.pc)

verify-native-gtk4-archive: $(GTK4_OBJECTS)
	$(call verify_archive_members,$(GTK4_LIBRARY),$(AR),$(GTK4_OBJECTS))

verify-native-gtk3-archive: $(GTK3_OBJECTS)
	$(call verify_archive_members,$(GTK3_LIBRARY),$(AR),$(GTK3_OBJECTS))

$(GTK4_LIBRARY): $(GTK4_OBJECTS) | $(BUILD_DIR) verify-native-gtk4-archive
	$(RM) $@
	$(AR) rcs $@ $^

$(GTK3_LIBRARY): $(GTK3_OBJECTS) | $(BUILD_DIR) verify-native-gtk3-archive
	$(RM) $@
	$(AR) rcs $@ $^

$(BUILD_DIR)/gtk4/%.o: src/gtk4/%.c src/gtk/rules.mk src/build-config.mk | $(BUILD_DIR)/gtk4
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/gtk4/gl_%.o: src/gtk/gl_%.c src/gtk/gl_area.h src/gtk/gl_surface.h src/gtk/rules.mk src/build-config.mk | $(BUILD_DIR)/gtk4
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/gtk4/pangocairo_renderer.o: src/pangocairo/renderer.c $(PANGO_CANDIDATE_OBJECT) \
		src/pangocairo/renderer.h src/pangocairo/renderer_private.h src/pangocairo/glyph_fit.h src/ui/glyph_fit.h \
		src/ui/view_private.h src/ui/color_private.h src/gtk/rules.mk src/build-config.mk | \
		$(BUILD_DIR)/gtk4
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/gtk3/%.o: src/gtk3/%.c src/gtk/rules.mk src/build-config.mk | $(BUILD_DIR)/gtk3
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/gtk3/accessible_text.o: src/gtk/accessible_text.c src/gtk/accessible_text.h src/ui/accessible.h src/gtk/rules.mk src/build-config.mk | $(BUILD_DIR)/gtk3
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(GTK3_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/gtk3/accessible.o $(BUILD_DIR)/gtk3/terminal_widget.o: src/gtk3/accessible.h src/gtk/accessible_text.h src/ui/accessible.h

$(BUILD_DIR)/gtk4/accessible_text.o: src/gtk/accessible_text.c src/gtk/accessible_text.h src/ui/accessible.h src/gtk/rules.mk src/build-config.mk | $(BUILD_DIR)/gtk4
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(GTK4_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/gtk4/accessible.o $(BUILD_DIR)/gtk4/terminal_widget.o: src/gtk4/accessible.h src/gtk/accessible_text.h src/ui/accessible.h

$(BUILD_DIR)/gtk3/gl_%.o: src/gtk/gl_%.c src/gtk/gl_area.h src/gtk/gl_surface.h src/gtk/rules.mk src/build-config.mk | $(BUILD_DIR)/gtk3
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/gtk3/pangocairo_renderer.o: src/pangocairo/renderer.c $(PANGO_CANDIDATE_OBJECT) \
		src/pangocairo/renderer.h src/pangocairo/renderer_private.h src/pangocairo/glyph_fit.h src/ui/glyph_fit.h \
		src/ui/view_private.h src/ui/color_private.h src/gtk/rules.mk src/build-config.mk | \
		$(BUILD_DIR)/gtk3
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) -c $< -o $@

$(GTK4_OBJECTS): $(GTK4_HEADERS) $(UI_HEADERS) include/boxrig/terminal.h \
	src/pangocairo/renderer.h src/pangocairo/renderer_private.h src/pangocairo/glyph_fit.h src/ui/glyph_fit.h \
	src/ui/renderer_lifecycle.h src/gtk/rules.mk

$(GTK3_OBJECTS): $(GTK3_HEADERS) $(UI_HEADERS) include/boxrig/terminal.h \
	src/pangocairo/renderer.h src/pangocairo/renderer_private.h src/pangocairo/glyph_fit.h src/ui/glyph_fit.h \
	src/ui/renderer_lifecycle.h src/gtk/rules.mk

$(filter $(BUILD_DIR)/gtk3/% $(BUILD_DIR)/gtk4/%,$(GTK3_OBJECTS) $(GTK4_OBJECTS)): $(GTK_RENDER_CONFIG)

.PHONY: force-gtk-render-config
force-gtk-render-config:

$(GTK_RENDER_CONFIG): $(GTK_RENDER_CONFIG_PREREQUISITE) | $(BUILD_DIR)
	@printf '%s\n' '$(GTK_OPENGL)' > $@

$(BUILD_DIR)/gtk3/terminal_widget.o $(BUILD_DIR)/gtk4/terminal_widget.o: src/gtk/animation.h

$(BUILD_DIR)/gtk3/ime_probe.o: src/gtk/ime_probe.c src/gtk/ime_probe.h include/boxrig/gtk/input.h src/gtk/rules.mk src/build-config.mk | $(BUILD_DIR)/gtk3
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/gtk4/ime_probe.o: src/gtk/ime_probe.c src/gtk/ime_probe.h include/boxrig/gtk/input.h src/gtk/rules.mk src/build-config.mk | $(BUILD_DIR)/gtk4
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) -c $< -o $@

$(GTK3_OBJECTS) $(GTK4_OBJECTS): src/gtk/ime_probe.h src/gtk/ime_cursor.h
