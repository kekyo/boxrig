.PHONY: verify-native-wayland-archive

WAYLAND_HEADERS := include/boxrig/wayland.h include/boxrig/ime.h

WAYLAND_PROTOCOL_DIR := $(BUILD_DIR)/generated/wayland
WAYLAND_VIEWPORTER_HEADER := $(WAYLAND_PROTOCOL_DIR)/viewporter-client-protocol.h
WAYLAND_VIEWPORTER_SERVER_HEADER := $(WAYLAND_PROTOCOL_DIR)/viewporter-server-protocol.h
WAYLAND_VIEWPORTER_SOURCE := $(WAYLAND_PROTOCOL_DIR)/viewporter-protocol.c
WAYLAND_FRACTIONAL_SCALE_HEADER := $(WAYLAND_PROTOCOL_DIR)/fractional-scale-v1-client-protocol.h
WAYLAND_FRACTIONAL_SCALE_SERVER_HEADER := $(WAYLAND_PROTOCOL_DIR)/fractional-scale-v1-server-protocol.h
WAYLAND_FRACTIONAL_SCALE_SOURCE := $(WAYLAND_PROTOCOL_DIR)/fractional-scale-v1-protocol.c
WAYLAND_XDG_SHELL_HEADER := $(WAYLAND_PROTOCOL_DIR)/xdg-shell-client-protocol.h
WAYLAND_XDG_SHELL_SOURCE := $(WAYLAND_PROTOCOL_DIR)/xdg-shell-protocol.c
WAYLAND_XDG_DECORATION_HEADER := $(WAYLAND_PROTOCOL_DIR)/xdg-decoration-v1-client-protocol.h
WAYLAND_XDG_DECORATION_SOURCE := $(WAYLAND_PROTOCOL_DIR)/xdg-decoration-v1-protocol.c
WAYLAND_TEXT_INPUT_HEADER := $(WAYLAND_PROTOCOL_DIR)/text-input-v3-client-protocol.h
WAYLAND_TEXT_INPUT_SERVER_HEADER := $(WAYLAND_PROTOCOL_DIR)/text-input-v3-server-protocol.h
WAYLAND_TEXT_INPUT_SOURCE := $(WAYLAND_PROTOCOL_DIR)/text-input-v3-protocol.c
WAYLAND_PRIMARY_SELECTION_HEADER := $(WAYLAND_PROTOCOL_DIR)/primary-selection-v1-client-protocol.h
WAYLAND_PRIMARY_SELECTION_SERVER_HEADER := $(WAYLAND_PROTOCOL_DIR)/primary-selection-v1-server-protocol.h
WAYLAND_PRIMARY_SELECTION_SOURCE := $(WAYLAND_PROTOCOL_DIR)/primary-selection-v1-protocol.c
WAYLAND_GENERATED_HEADERS := $(WAYLAND_VIEWPORTER_HEADER) $(WAYLAND_FRACTIONAL_SCALE_HEADER) \
	$(WAYLAND_TEXT_INPUT_HEADER) $(WAYLAND_PRIMARY_SELECTION_HEADER)
WAYLAND_GENERATED_SOURCES := $(WAYLAND_VIEWPORTER_SOURCE) $(WAYLAND_FRACTIONAL_SCALE_SOURCE) \
	$(WAYLAND_TEXT_INPUT_SOURCE) $(WAYLAND_PRIMARY_SELECTION_SOURCE)
WAYLAND_SOURCES := $(wildcard src/wayland/*.c)
WAYLAND_PRIVATE_HEADERS := $(wildcard src/wayland/*.h)
WAYLAND_OBJECTS := $(patsubst src/wayland/%.c,$(BUILD_DIR)/wayland/%.o,$(WAYLAND_SOURCES)) \
	$(BUILD_DIR)/wayland/pangocairo_renderer.o \
	$(BUILD_DIR)/wayland/viewporter-protocol.o \
	$(BUILD_DIR)/wayland/fractional-scale-v1-protocol.o \
	$(BUILD_DIR)/wayland/text-input-v3-protocol.o \
	$(BUILD_DIR)/wayland/primary-selection-v1-protocol.o
WAYLAND_OBJECTS += $(IME_OBJECTS) $(PANGO_CANDIDATE_OBJECT)
WAYLAND_OBJECTS += $(BUILD_DIR)/background_effect/wayland.o $(BUILD_DIR)/background_effect/protocol.o

WAYLAND_LIBRARY := $(BUILD_DIR)/libboxrig-wayland.a

WAYLAND_PKG_CONFIG := pkgconfig/boxrig-wayland.pc

verify-native-wayland-archive: $(WAYLAND_OBJECTS)
	$(call verify_archive_members,$(WAYLAND_LIBRARY),$(AR),$(WAYLAND_OBJECTS))

$(WAYLAND_LIBRARY): $(WAYLAND_OBJECTS) | $(BUILD_DIR) verify-native-wayland-archive
	$(RM) $@
	$(AR) rcs $@ $^

$(BUILD_DIR)/wayland/%.o: src/wayland/%.c $(WAYLAND_PRIVATE_HEADERS) \
		$(WAYLAND_GENERATED_HEADERS) src/wayland/rules.mk src/build-config.mk | $(BUILD_DIR)/wayland
	$(CC) $(CPPFLAGS) $(FRONTEND_CPPFLAGS) $(POSIX_CPPFLAGS) \
		-I$(WAYLAND_PROTOCOL_DIR) $(WAYLAND_CPPFLAGS) $(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/wayland/pangocairo_renderer.o: src/pangocairo/renderer.c $(PANGO_CANDIDATE_OBJECT) \
		src/pangocairo/renderer.h src/pangocairo/renderer_private.h src/pangocairo/glyph_fit.h src/ui/glyph_fit.h \
		src/ui/view_private.h src/ui/color_private.h src/wayland/rules.mk src/build-config.mk | \
		$(BUILD_DIR)/wayland
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/wayland/viewporter-protocol.o: $(WAYLAND_VIEWPORTER_SOURCE) src/wayland/rules.mk src/build-config.mk | $(BUILD_DIR)/wayland
	$(CC) $(CPPFLAGS) -I$(WAYLAND_PROTOCOL_DIR) $(WAYLAND_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/wayland/fractional-scale-v1-protocol.o: \
		$(WAYLAND_FRACTIONAL_SCALE_SOURCE) src/wayland/rules.mk src/build-config.mk | $(BUILD_DIR)/wayland
	$(CC) $(CPPFLAGS) -I$(WAYLAND_PROTOCOL_DIR) $(WAYLAND_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/wayland/text-input-v3-protocol.o: \
		$(WAYLAND_TEXT_INPUT_SOURCE) src/wayland/rules.mk src/build-config.mk | $(BUILD_DIR)/wayland
	$(CC) $(CPPFLAGS) -I$(WAYLAND_PROTOCOL_DIR) $(WAYLAND_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/wayland/primary-selection-v1-protocol.o: \
		$(WAYLAND_PRIMARY_SELECTION_SOURCE) src/wayland/rules.mk src/build-config.mk | $(BUILD_DIR)/wayland
	$(CC) $(CPPFLAGS) -I$(WAYLAND_PROTOCOL_DIR) $(WAYLAND_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

# Initialize all definitions once, including when parallel generators need them.
$(WAYLAND_PROTOCOL_XMLS) &:
	git submodule update --init --checkout -- $(WAYLAND_PROTOCOLS_DIR)
	@for protocol in $(WAYLAND_PROTOCOL_XMLS); do \
		test -f "$$protocol" || { \
			printf 'Missing Wayland protocol definition: %s\n' "$$protocol" >&2; \
			exit 1; \
		}; \
	done

$(WAYLAND_VIEWPORTER_HEADER): $(WAYLAND_VIEWPORTER_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	@printf 'wayland protocol: %s (wayland-protocols %s, wp_viewporter max 1)\n' '$<' '$(WAYLAND_PROTOCOLS_VERSION)'
	$(WAYLAND_SCANNER) client-header $< $@

$(WAYLAND_VIEWPORTER_SOURCE): $(WAYLAND_VIEWPORTER_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) private-code $< $@

$(WAYLAND_VIEWPORTER_SERVER_HEADER): $(WAYLAND_VIEWPORTER_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) server-header $< $@

$(WAYLAND_FRACTIONAL_SCALE_HEADER): $(WAYLAND_FRACTIONAL_SCALE_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	@printf 'wayland protocol: %s (wayland-protocols %s, wp_fractional_scale_manager_v1 max 1)\n' '$<' '$(WAYLAND_PROTOCOLS_VERSION)'
	$(WAYLAND_SCANNER) client-header $< $@

$(WAYLAND_FRACTIONAL_SCALE_SOURCE): $(WAYLAND_FRACTIONAL_SCALE_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) private-code $< $@

$(WAYLAND_FRACTIONAL_SCALE_SERVER_HEADER): $(WAYLAND_FRACTIONAL_SCALE_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) server-header $< $@

$(WAYLAND_TEXT_INPUT_HEADER): $(WAYLAND_TEXT_INPUT_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	@printf 'wayland protocol: %s (wayland-protocols %s, zwp_text_input_manager_v3 max 2)\n' '$<' '$(WAYLAND_PROTOCOLS_VERSION)'
	$(WAYLAND_SCANNER) client-header $< $@

$(WAYLAND_TEXT_INPUT_SOURCE): $(WAYLAND_TEXT_INPUT_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) private-code $< $@

$(WAYLAND_TEXT_INPUT_SERVER_HEADER): $(WAYLAND_TEXT_INPUT_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) server-header $< $@

$(WAYLAND_PRIMARY_SELECTION_HEADER): $(WAYLAND_PRIMARY_SELECTION_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	@printf 'wayland protocol: %s (wayland-protocols %s, zwp_primary_selection_device_manager_v1 max 1)\n' '$<' '$(WAYLAND_PROTOCOLS_VERSION)'
	$(WAYLAND_SCANNER) client-header $< $@

$(WAYLAND_PRIMARY_SELECTION_SOURCE): $(WAYLAND_PRIMARY_SELECTION_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) private-code $< $@

$(WAYLAND_PRIMARY_SELECTION_SERVER_HEADER): $(WAYLAND_PRIMARY_SELECTION_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) server-header $< $@

$(WAYLAND_XDG_SHELL_HEADER): $(WAYLAND_XDG_SHELL_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	@printf 'wayland sample protocol: %s (wayland-protocols %s, xdg_wm_base max 7)\n' '$<' '$(WAYLAND_PROTOCOLS_VERSION)'
	$(WAYLAND_SCANNER) client-header $< $@

$(WAYLAND_XDG_SHELL_SOURCE): $(WAYLAND_XDG_SHELL_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) private-code $< $@

$(WAYLAND_XDG_DECORATION_HEADER): $(WAYLAND_XDG_DECORATION_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	@printf 'wayland sample protocol: %s (wayland-protocols %s, zxdg_decoration_manager_v1 max 1)\n' '$<' '$(WAYLAND_PROTOCOLS_VERSION)'
	$(WAYLAND_SCANNER) client-header $< $@

$(WAYLAND_XDG_DECORATION_SOURCE): $(WAYLAND_XDG_DECORATION_XML) src/wayland/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) private-code $< $@

$(WAYLAND_OBJECTS): $(WAYLAND_HEADERS) $(UI_HEADERS) \
	include/boxrig/terminal.h src/pangocairo/renderer.h \
	src/pangocairo/renderer_private.h src/pangocairo/glyph_fit.h src/ui/glyph_fit.h src/ui/renderer_lifecycle.h \
	src/ui/utf8.h src/wayland/rules.mk
