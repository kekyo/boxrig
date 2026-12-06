NOTIFICATION_POLICY_TEST_BINARY := $(BUILD_DIR)/tests/test_notification_policy

$(NOTIFICATION_POLICY_TEST_BINARY): tests/test_notification_policy.c $(UI_LIBRARY) tests/notification/rules.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_notification_policy.c $(UI_LIBRARY) $(SANITIZERS) -o $@

.PHONY: test-notification-dispatch
test: test-notification-dispatch
test-notification-dispatch: $(BUILD_DIR)/tests/test_notification_dispatch
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_notification_dispatch: tests/test_notification_dispatch.c $(UI_LIBRARY) $(LIBRARY) tests/notification/rules.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) -Wl,--wrap=boxrig_terminal_complete_host_request -o $@

.PHONY: test-win32-notifications
test-win32-notifications: $(MINGW_AMD64_HOST_TEST) $(MINGW_I686_HOST_TEST) $(MINGW_AMD64_SAMPLE_TEST) $(MINGW_I686_SAMPLE_TEST) $(MINGW_AMD64_NOTIFICATION_EXAMPLE) $(MINGW_I686_NOTIFICATION_EXAMPLE) $(MINGW_AMD64_PTY_HELPER) $(MINGW_I686_PTY_HELPER)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_HOST_TEST))
	$(WINE_RUN) $(abspath $(MINGW_I686_HOST_TEST))
	$(WINE_RUN) $(abspath $(MINGW_AMD64_SAMPLE_TEST)) --notifications $(abspath $(MINGW_AMD64_NOTIFICATION_EXAMPLE)) $(abspath $(MINGW_AMD64_PTY_HELPER))
	$(WINE_RUN) $(abspath $(MINGW_I686_SAMPLE_TEST)) --notifications $(abspath $(MINGW_I686_NOTIFICATION_EXAMPLE)) $(abspath $(MINGW_I686_PTY_HELPER))

.PHONY: test-freedesktop-notifications
test: test-freedesktop-notifications
test-freedesktop-notifications: $(BUILD_DIR)/tests/test_freedesktop_notifications
	dbus-run-session -- env ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_freedesktop_notifications: tests/test_freedesktop_notifications.c $(BUILD_DIR)/notification/freedesktop.o $(UI_LIBRARY) $(LIBRARY) tests/notification/rules.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(DBUS_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $(filter-out %.mk,$^) $(NOTIFICATION_LIBS) $(DBUS_LIBS) -Wl,--wrap=boxrig_terminal_complete_host_request -o $@

.PHONY: test-notification-samples
test: test-notification-samples
test-notification-samples: $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY) $(X11_FAKE_NOTIFICATION_SERVICE)
	dbus-run-session --config-file=tests/notification/session.conf -- $(XVFB_RUN) -a env NO_AT_BRIDGE=1 GTK_A11Y=none GDK_BACKEND=x11 tests/notification/sample.sh gtk3 cairo
	dbus-run-session --config-file=tests/notification/session.conf -- $(XVFB_RUN) -a env NO_AT_BRIDGE=1 GTK_A11Y=none GDK_BACKEND=x11 tests/notification/sample.sh gtk4 cairo
	dbus-run-session --config-file=tests/notification/session.conf -- tests/wayland/run_weston_test.sh $(WESTON) tests/notification/sample.sh
	dbus-run-session --config-file=tests/notification/session.conf -- env NO_AT_BRIDGE=1 GTK_A11Y=none GDK_BACKEND=wayland BOXRIG_TEST_NOTIFICATION_FRONTEND=gtk3 BOXRIG_TEST_NOTIFICATION_RENDERER=cairo tests/wayland/run_weston_test.sh $(WESTON) tests/notification/sample.sh
	dbus-run-session --config-file=tests/notification/session.conf -- env NO_AT_BRIDGE=1 GTK_A11Y=none GDK_BACKEND=wayland BOXRIG_TEST_NOTIFICATION_FRONTEND=gtk4 BOXRIG_TEST_NOTIFICATION_RENDERER=cairo tests/wayland/run_weston_test.sh $(WESTON) tests/notification/sample.sh

.PHONY: test-notification-empty-body
test: test-notification-empty-body
test-notification-empty-body: $(BUILD_DIR)/tests/test_notification_empty_body
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_notification_empty_body: tests/test_notification_empty_body.c src/core/notification.c $(CORE_HEADERS) $(LIBRARY) tests/notification/rules.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) -fno-sanitize-recover=undefined tests/test_notification_empty_body.c src/core/notification.c $(LIBRARY) $(SANITIZERS) -o $@
