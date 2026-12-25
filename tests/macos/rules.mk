# The portable suite links the same archives as an embedding application.
MAC_HEADERS = $(CORE_PUBLIC_HEADERS) $(UI_HEADERS) include/boxrig/session.h
MAC_COMMON_CASES := terminal parser graphics screen text_layout utf8 ui_lifecycle \
	renderer_lifecycle session checkpoint checkpoint_screen checkpoint_graphics \
	ui composition color image_compositor
MAC_COMMON_TESTS := $(addprefix $(BUILD_DIR)/tests/test_,$(MAC_COMMON_CASES))
MAC_COMMON_LIBS := $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY)
MAC_TEST_FLAGS = $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc -Isrc/ui $(CFLAGS) $(PROJECT_CFLAGS) -UNDEBUG
.PHONY: test-macos-common macos-common test-macos-headers
macos-common: $(MAC_COMMON_LIBS) $(MAC_COMMON_TESTS)
test-macos-common: macos-common test-macos-headers
	@set -e; for t in $(MAC_COMMON_TESTS); do echo "Running $$t"; "$$t"; done

test-macos-headers:
	@set -e; for header in $(MAC_HEADERS:include/%=%); do \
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
$(BUILD_DIR)/tests/composition.o: private wrap := -Dmalloc=__wrap_malloc -Dcalloc=__wrap_calloc
$(BUILD_DIR)/tests/color.o: private wrap := -Dcalloc=__wrap_calloc
$(BUILD_DIR)/tests/image.o $(BUILD_DIR)/tests/pixel_rows.o: private wrap := \
	-Dmalloc=__wrap_malloc -Dboxrig_ui_argb32_source_over=__wrap_boxrig_ui_argb32_source_over
$(BUILD_DIR)/tests/%.o: src/ui/%.c $(UI_HEADERS) tests/macos/rules.mk $(SIMD_CPU_STAMP) | $(BUILD_DIR)/tests
	$(CC) $(MAC_TEST_FLAGS) $(wrap) -c $< -o $@
$(BUILD_DIR)/tests/test_ui: $(BUILD_DIR)/tests/view.o
$(BUILD_DIR)/tests/test_composition: $(BUILD_DIR)/tests/composition.o
$(BUILD_DIR)/tests/test_color: $(BUILD_DIR)/tests/color.o
$(BUILD_DIR)/tests/test_image_compositor: $(BUILD_DIR)/tests/image.o $(BUILD_DIR)/tests/pixel_rows.o
$(MAC_COMMON_TESTS): $(BUILD_DIR)/tests/test_%: tests/test_%.c $(MAC_COMMON_LIBS) tests/macos/rules.mk | $(BUILD_DIR)/tests
	$(CC) $(MAC_TEST_FLAGS) -D__real_malloc=malloc -D__real_calloc=calloc \
		-D__real_boxrig_ui_argb32_source_over=boxrig_ui_argb32_source_over \
		$< $(filter %.o,$^) $(MAC_COMMON_LIBS) -o $@
