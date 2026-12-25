# The portable suite links the same archives as an embedding application.
MAC_COMMON_CASES := terminal parser graphics screen text_layout utf8 ui_lifecycle \
	renderer_lifecycle session checkpoint checkpoint_screen checkpoint_graphics \
	ui composition color image_compositor regex_captures ui_candidates editable_context \
	terminal_input_config notification_dispatch notification_policy accessible_snapshot \
	selection selection_layout_provider selection_history rectangular_copy selection_mode selection_style \
	selection_colors animation_clock blink_phase animation_runtime animation_poll scrollbar annotation_eviction input_shortcuts
MAC_COMMON_TESTS := $(addprefix $(BUILD_DIR)/tests/test_,$(MAC_COMMON_CASES))
MAC_COMMON_LIBS := $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY)
MAC_TEST_FLAGS = $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc -Isrc/ui $(CFLAGS) $(PROJECT_CFLAGS) -UNDEBUG
.PHONY: test-macos-common macos-common test-macos-headers
macos-common: $(MAC_COMMON_LIBS) $(MAC_COMMON_TESTS)
test-macos-common: macos-common test-macos-headers
	@set -e; for t in $(MAC_COMMON_TESTS); do echo "Running $$t"; \
		case $$t in */test_selection) "$$t" resources/unicode/18.0.0/WordBreakTest.txt;; *) "$$t";; esac; \
	done

.PHONY: test-macos-portable-headers
test-macos-portable-headers: headers = $(MAC_PORTABLE_HEADERS)
test-macos-headers: headers = $(MAC_HEADERS)
test-macos-headers test-macos-portable-headers:
	@set -e; for header in $(headers:include/%=%); do \
		echo "Checking $$header"; \
		for lang in c objective-c c++; do \
			case $$lang in c++) std=c++20;; *) std=c99;; esac; \
			$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(WARNINGS) \
				-std=$$std -x $$lang -DBOXRIG_PUBLIC_HEADER=\"$$header\" \
				-c tests/headers/standalone.c -o /dev/null; \
		done; \
	done

# Darwin's linker lacks --wrap. Override calls in just the objects under
# test, and use the unmodified library for the remaining symbols.
$(BUILD_DIR)/tests/view.o: private wrap := -Dmalloc=__wrap_malloc
$(BUILD_DIR)/tests/editable.o $(BUILD_DIR)/tests/composition.o: private wrap := -Dmalloc=__wrap_malloc -Dcalloc=__wrap_calloc
$(BUILD_DIR)/tests/color.o: private wrap := -Dcalloc=__wrap_calloc
$(BUILD_DIR)/tests/image.o $(BUILD_DIR)/tests/pixel_rows.o: private wrap := \
	-Dmalloc=__wrap_malloc -Dboxrig_ui_argb32_source_over=__wrap_boxrig_ui_argb32_source_over
$(BUILD_DIR)/tests/%.o: src/ui/%.c $(UI_HEADERS) tests/macos/rules.mk $(SIMD_CPU_STAMP) | $(BUILD_DIR)/tests
	$(CC) $(MAC_TEST_FLAGS) $(wrap) -c $< -o $@
$(BUILD_DIR)/tests/test_selection_history: private MAC_TEST_FLAGS += -DBOXRIG_TEST_SELECTION_ALLOCATIONS
$(BUILD_DIR)/tests/test_selection_history $(BUILD_DIR)/tests/test_selection_mode \
		$(BUILD_DIR)/tests/test_rectangular_copy: $(BUILD_DIR)/tests/selection_view.o
$(BUILD_DIR)/tests/selection_view.o: src/ui/view.c $(UI_HEADERS) tests/macos/rules.mk | $(BUILD_DIR)/tests
	$(CC) $(MAC_TEST_FLAGS) -Dmalloc=__wrap_malloc -Drealloc=__wrap_realloc -c $< -o $@
$(BUILD_DIR)/tests/test_animation_clock: $(BUILD_DIR)/tests/clock.o
$(BUILD_DIR)/tests/clock.o: src/core/clock.c $(CORE_HEADERS) tests/macos/rules.mk | $(BUILD_DIR)/tests
	$(CC) $(MAC_TEST_FLAGS) -Dcalloc=__wrap_calloc -c $< -o $@
$(BUILD_DIR)/tests/test_editable_context: $(BUILD_DIR)/tests/editable.o
$(BUILD_DIR)/tests/test_terminal_input_config: $(BUILD_DIR)/tests/core_input.o
$(BUILD_DIR)/tests/core_input.o: src/core/input.c $(CORE_HEADERS) tests/macos/rules.mk | $(BUILD_DIR)/tests
	$(CC) $(MAC_TEST_FLAGS) -Dmalloc=__wrap_malloc -c $< -o $@
$(BUILD_DIR)/tests/test_notification_dispatch: $(BUILD_DIR)/tests/notification_view.o
$(BUILD_DIR)/tests/notification_view.o: src/ui/view.c $(UI_HEADERS) tests/macos/rules.mk | $(BUILD_DIR)/tests
	$(CC) $(MAC_TEST_FLAGS) -Dboxrig_terminal_complete_host_request=__wrap_boxrig_terminal_complete_host_request -c $< -o $@
$(BUILD_DIR)/tests/test_ui: $(BUILD_DIR)/tests/view.o
$(BUILD_DIR)/tests/test_composition: $(BUILD_DIR)/tests/composition.o
$(BUILD_DIR)/tests/test_color: $(BUILD_DIR)/tests/color.o
$(BUILD_DIR)/tests/test_image_compositor: $(BUILD_DIR)/tests/image.o $(BUILD_DIR)/tests/pixel_rows.o
$(MAC_COMMON_TESTS): $(BUILD_DIR)/tests/test_%: tests/test_%.c $(MAC_COMMON_LIBS) tests/macos/rules.mk | $(BUILD_DIR)/tests
	$(CC) $(MAC_TEST_FLAGS) -D__real_malloc=malloc -D__real_calloc=calloc -D__real_realloc=realloc \
		-D__real_boxrig_terminal_complete_host_request=boxrig_terminal_complete_host_request \
		-D__real_boxrig_ui_argb32_source_over=boxrig_ui_argb32_source_over \
		$< $(filter %.o,$^) $(MAC_COMMON_LIBS) -o $@

MAC_POSIX_LIBS := $(POSIX_LIBRARY) $(MAC_COMMON_LIBS)
MAC_POSIX_FLAGS = $(MAC_TEST_FLAGS) $(POSIX_CPPFLAGS) -Iexamples/boxrig_term/common
MAC_POSIX_TESTS := $(addprefix $(BUILD_DIR)/tests/test_posix_,session tty_erase example_common graphics_transport spawn pty)
MAC_POSIX_HELPER := $(BUILD_DIR)/tests/pty_helper
MAC_POSIX_APP := examples/boxrig_term/common/posix_application.c

.PHONY: test-macos-posix macos-posix
macos-posix: $(MAC_POSIX_TESTS) $(MAC_POSIX_HELPER) $(POSIX_EMITTER_BINARY)
test-macos-posix: macos-posix
	$(BUILD_DIR)/tests/test_posix_session $(MAC_POSIX_HELPER)
	$(BUILD_DIR)/tests/test_posix_tty_erase
	$(BUILD_DIR)/tests/test_posix_example_common
	$(BUILD_DIR)/tests/test_posix_spawn
	$(BUILD_DIR)/tests/test_posix_pty $(MAC_POSIX_HELPER) $(POSIX_EMITTER_BINARY)
	$(BUILD_DIR)/tests/test_posix_graphics_transport

$(MAC_POSIX_HELPER): tests/x11/pty_helper.c tests/frontend_sample_scenario.c tests/frontend_sample_scenario.h | $(BUILD_DIR)/tests
	$(CC) $(MAC_POSIX_FLAGS) $(filter %.c,$^) -o $@

MAC_SPAWN_HOOKS := malloc strdup calloc openpty pipe fork setenv execve setsid
$(BUILD_DIR)/tests/spawn.o: src/posix/pty.c include/boxrig/posix.h tests/macos/rules.mk | $(BUILD_DIR)/tests
	$(CC) $(MAC_POSIX_FLAGS) $(foreach call,$(MAC_SPAWN_HOOKS),-D$(call)=__wrap_$(call)) -c $< -o $@

$(BUILD_DIR)/tests/test_posix_spawn: private hooks := $(foreach call,$(MAC_SPAWN_HOOKS),-D__real_$(call)=$(call))
$(BUILD_DIR)/tests/test_posix_spawn: $(BUILD_DIR)/tests/spawn.o
$(BUILD_DIR)/tests/test_posix_tty_erase $(BUILD_DIR)/tests/test_posix_example_common: $(MAC_POSIX_APP) $(MAC_POSIX_APP:.c=.h)
$(BUILD_DIR)/tests/test_posix_pty: tests/x11/test_posix_pty.c
$(filter-out $(BUILD_DIR)/tests/test_posix_pty,$(MAC_POSIX_TESTS)): $(BUILD_DIR)/tests/%: tests/%.c
$(MAC_POSIX_TESTS): $(MAC_POSIX_LIBS) tests/macos/rules.mk | $(BUILD_DIR)/tests
	$(CC) $(MAC_POSIX_FLAGS) $(hooks) $(filter %.c %.o,$^) $(MAC_POSIX_LIBS) -o $@

.PHONY: test-coregraphics
test: test-coregraphics
test-coregraphics: $(BUILD_DIR)/tests/test_coregraphics
	$< $(BUILD_DIR)/tests/frames.y4m
$(BUILD_DIR)/tests/test_coregraphics: tests/macos/test_renderer.c $(CG_LIBRARY) $(UI_LIBRARY) $(LIBRARY) | $(BUILD_DIR)/tests
	$(CC) $(MAC_TEST_FLAGS) $^ $(CG_FRAMEWORKS) -o $@

.PHONY: test-macos-view
test: test-macos-view
test-macos-view: $(BUILD_DIR)/tests/test_macos_view
	$<
$(BUILD_DIR)/tests/test_macos_view: tests/macos/test_view.m $(BUILD_DIR)/tests/frontend_component_fixture.o $(MAC_LIBS) | $(BUILD_DIR)/tests
	$(CC) $(MAC_OBJC_FLAGS) -UNDEBUG $^ $(MAC_FRAMEWORKS) -o $@

$(BUILD_DIR)/tests/frontend_component_fixture.o: tests/frontend_component_fixture.c tests/frontend_component_fixture.h \
		tests/frontend_conformance_cases.h tests/frontend_conformance_matrix.def | $(BUILD_DIR)/tests
	$(CC) $(MAC_TEST_FLAGS) -c $< -o $@

.PHONY: test-macos-app
test: test-macos-app
test-macos-app: $(MAC_EXAMPLE) $(POSIX_EMITTER_BINARY) $(BUILD_DIR)/tests/graphics_child
	bash tests/macos/app.sh $(MAC_EXAMPLE) $(POSIX_EMITTER_BINARY) $(BUILD_DIR)/tests/graphics_child
$(BUILD_DIR)/tests/graphics_child: tests/graphics_child.c | $(BUILD_DIR)/tests
	$(CC) $(MAC_POSIX_FLAGS) $< -o $@

test-macos-app: test-macos-notification
.PHONY: test-macos-notification
test-macos-notification: $(BUILD_DIR)/tests/test_macos_notification
	$<
$(BUILD_DIR)/tests/test_macos_notification: tests/macos/test_notification.m $(BUILD_DIR)/macos/notifications.o $(UI_LIBRARY) $(LIBRARY) | $(BUILD_DIR)/tests
	$(CC) $(MAC_OBJC_FLAGS) -UNDEBUG -Iexamples/boxrig_term/macos $^ -framework Foundation -framework UserNotifications -o $@

.PHONY: test-macos-ui
test-macos-ui: macos-sdk
	bash tests/macos/ui.sh $(MAC_XCFRAMEWORK)

# Interactive input from a person at a Mac. Keep this out of unattended CI.
MAC_INPUT_CASE ?= input-ime-commit
.PHONY: test-p2-macos-input
test-p2-macos-input: $(MAC_EXAMPLE) $(POSIX_EMITTER_BINARY)
	$(MAC_EXAMPLE) -- $(abspath $(POSIX_EMITTER_BINARY)) -t "$(MAC_INPUT_CASE)"
