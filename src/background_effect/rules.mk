BACKGROUND_WAYLAND_HEADER := $(WAYLAND_PROTOCOL_DIR)/background-effect-v1-client-protocol.h
BACKGROUND_WAYLAND_SERVER_HEADER := $(WAYLAND_PROTOCOL_DIR)/background-effect-v1-server-protocol.h
BACKGROUND_WAYLAND_SOURCE := $(WAYLAND_PROTOCOL_DIR)/background-effect-v1-protocol.c
BACKGROUND_WAYLAND_LIBRARY := $(BUILD_DIR)/libboxrig-background-wayland.a
$(BACKGROUND_WAYLAND_HEADER): $(BACKGROUND_WAYLAND_XML) src/background_effect/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) client-header $< $@
$(BACKGROUND_WAYLAND_SERVER_HEADER): $(BACKGROUND_WAYLAND_XML) src/background_effect/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) server-header $< $@
$(BACKGROUND_WAYLAND_SOURCE): $(BACKGROUND_WAYLAND_XML) src/background_effect/rules.mk src/build-config.mk | $(WAYLAND_PROTOCOL_DIR)
	$(WAYLAND_SCANNER) private-code $< $@
$(BUILD_DIR)/background_effect:
	mkdir -p $@
$(BUILD_DIR)/background_effect/wayland.o: src/background_effect/wayland.c include/boxrig/wayland/background_effect.h include/boxrig/ui/background_effect.h $(BACKGROUND_WAYLAND_HEADER) src/background_effect/rules.mk src/build-config.mk | $(BUILD_DIR)/background_effect
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) -I$(WAYLAND_PROTOCOL_DIR) $(shell pkg-config --cflags wayland-client) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@
$(BUILD_DIR)/background_effect/protocol.o: $(BACKGROUND_WAYLAND_SOURCE) src/background_effect/rules.mk src/build-config.mk | $(BUILD_DIR)/background_effect
	$(CC) $(CPPFLAGS) $(shell pkg-config --cflags wayland-client) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@
$(BACKGROUND_WAYLAND_LIBRARY): $(BUILD_DIR)/background_effect/wayland.o $(BUILD_DIR)/background_effect/protocol.o
	$(AR) rcs $@ $^

BACKGROUND_GTK3_LIBRARY := $(BUILD_DIR)/libboxrig-background-gtk3.a
BACKGROUND_GTK4_LIBRARY := $(BUILD_DIR)/libboxrig-background-gtk4.a
BACKGROUND_GTK4_PKG_CONFIG := $(if $(shell pkg-config --atleast-version=4.18 gtk4 && echo supported),pkgconfig/boxrig-background-gtk4.pc,pkgconfig/gtk4-legacy/boxrig-background-gtk4.pc)
$(BUILD_DIR)/background_effect/gtk3.o: src/background_effect/gtk.c include/boxrig/gtk3/background_effect.h include/boxrig/wayland/background_effect.h include/boxrig/x11/background_effect.h src/background_effect/rules.mk src/build-config.mk | $(BUILD_DIR)/background_effect
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(GTK3_CPPFLAGS) $(shell pkg-config --cflags wayland-client) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) -Werror=deprecated-declarations -DBOXRIG_BACKGROUND_GTK3=1 -c $< -o $@
$(BUILD_DIR)/background_effect/gtk4.o: src/background_effect/gtk.c include/boxrig/gtk4/background_effect.h include/boxrig/wayland/background_effect.h src/background_effect/rules.mk src/build-config.mk | $(BUILD_DIR)/background_effect
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(GTK4_CPPFLAGS) $(shell pkg-config --cflags wayland-client) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) -c $< -o $@
$(BACKGROUND_GTK3_LIBRARY): $(BUILD_DIR)/background_effect/gtk3.o $(BUILD_DIR)/x11/background_effect.o
	$(AR) rcs $@ $^
$(BACKGROUND_GTK4_LIBRARY): $(BUILD_DIR)/background_effect/gtk4.o
	$(AR) rcs $@ $^
