MAC_APP := $(BUILD_DIR)/boxrig_term.app
MAC_EXAMPLE := $(MAC_APP)/Contents/MacOS/boxrig_term
MAC_EXAMPLE_OBJECTS := $(BUILD_DIR)/macos/notifications.o $(BUILD_DIR)/macos/main.o $(BUILD_DIR)/macos/posix_application.o
MAC_EXAMPLE_HEADERS := examples/boxrig_term/macos/notifications.h examples/boxrig_term/common/posix_application.h $(CORE_PUBLIC_HEADERS) \
	$(UI_HEADERS) include/boxrig/posix.h include/boxrig/session.h examples/boxrig_term/macos/rules.mk

$(BUILD_DIR)/macos/notifications.o: examples/boxrig_term/macos/notifications.m $(MAC_EXAMPLE_HEADERS)
	@mkdir -p $(@D)
	$(CC) $(MAC_OBJC_FLAGS) -c $< -o $@
$(BUILD_DIR)/macos/main.o: examples/boxrig_term/macos/main.m include/boxrig/macos.h $(MAC_EXAMPLE_HEADERS)
	@mkdir -p $(@D)
	$(CC) $(MAC_OBJC_FLAGS) $(POSIX_CPPFLAGS) -Iexamples/boxrig_term/common -c $< -o $@
$(BUILD_DIR)/macos/posix_application.o: examples/boxrig_term/common/posix_application.c $(MAC_EXAMPLE_HEADERS)
	@mkdir -p $(@D)
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@
$(MAC_EXAMPLE): $(MAC_EXAMPLE_OBJECTS) $(POSIX_LIBRARY) $(MAC_LIBS) examples/boxrig_term/macos/Info.plist
	@mkdir -p $(@D)
	cp examples/boxrig_term/macos/Info.plist $(MAC_APP)/Contents/
	$(CC) $(CFLAGS) $(filter %.o %.a,$^) $(MAC_FRAMEWORKS) -framework UserNotifications -o $@
	codesign --force --sign - $(MAC_APP)
native: $(MAC_EXAMPLE)
