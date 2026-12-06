NOTIFICATION_LIBRARY := $(BUILD_DIR)/libboxrig-notification.a
NOTIFICATION_OBJECTS := $(BUILD_DIR)/notification/freedesktop.o $(BUILD_DIR)/notification/glib_source.o
NOTIFICATION_HEADERS := $(wildcard include/boxrig/notification/*.h)

$(BUILD_DIR)/notification:
	$(INSTALL) -d $@

$(BUILD_DIR)/notification/%.o: src/notification/%.c $(NOTIFICATION_HEADERS) $(UI_HEADERS) src/notification/rules.mk src/build-config.mk | $(BUILD_DIR)/notification
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(NOTIFICATION_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(NOTIFICATION_LIBRARY): $(NOTIFICATION_OBJECTS)
	$(AR) rcs $@ $^
