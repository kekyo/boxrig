.PHONY: measure-text-workloads

TEXT_MEASUREMENT_BUILD_DIR := $(BUILD_DIR)/text-measurement
TEXT_MEASUREMENT_TEXT_OBJECT := $(TEXT_MEASUREMENT_BUILD_DIR)/text.o
TEXT_MEASUREMENT_RECOGNIZER_OBJECT := \
	$(TEXT_MEASUREMENT_BUILD_DIR)/recognizer.o
TEXT_MEASUREMENT_GRAPHICS_OBJECT := \
	$(TEXT_MEASUREMENT_BUILD_DIR)/graphics_protocol.o
TEXT_MEASUREMENT_INTERPRETER_OBJECT := \
	$(TEXT_MEASUREMENT_BUILD_DIR)/interpreter.o
TEXT_MEASUREMENT_TERMINAL_OBJECT := $(TEXT_MEASUREMENT_BUILD_DIR)/terminal.o
TEXT_MEASUREMENT_SCREEN_OBJECT := $(TEXT_MEASUREMENT_BUILD_DIR)/screen.o
# Instrument only the modules enabled in the selected core profile.
TEXT_MEASUREMENT_OVERRIDES := $(TEXT_MEASUREMENT_TEXT_OBJECT) $(TEXT_MEASUREMENT_RECOGNIZER_OBJECT) \
	$(TEXT_MEASUREMENT_GRAPHICS_OBJECT) $(TEXT_MEASUREMENT_INTERPRETER_OBJECT) \
	$(TEXT_MEASUREMENT_TERMINAL_OBJECT) $(TEXT_MEASUREMENT_SCREEN_OBJECT)
TEXT_MEASUREMENT_CORE_OBJECTS := $(filter-out $(addprefix $(BUILD_DIR)/core/,$(notdir $(TEXT_MEASUREMENT_OVERRIDES))),$(CORE_OBJECTS)) \
	$(filter $(addprefix $(TEXT_MEASUREMENT_BUILD_DIR)/,$(notdir $(CORE_OBJECTS))),$(TEXT_MEASUREMENT_OVERRIDES))

TEXT_WORKLOAD_MEASUREMENT_BINARY := \
	$(TEXT_MEASUREMENT_BUILD_DIR)/measure_text_workloads
TEXT_MEASUREMENT_LIBRARY := $(TEXT_MEASUREMENT_BUILD_DIR)/libboxrig.a

TEXT_SYNC_TEST_BINARY := $(BUILD_DIR)/tests/test_text_sync

OSC_RECOGNIZER_REGRESSION_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_osc_recognizer_regression

measure-text-workloads: $(TEXT_WORKLOAD_MEASUREMENT_BINARY)
	$(TEXT_WORKLOAD_MEASUREMENT_BINARY) maximum-scrollback
	$(TEXT_WORKLOAD_MEASUREMENT_BINARY) long-soft-wrap
	$(TEXT_WORKLOAD_MEASUREMENT_BINARY) many-matches
	$(TEXT_WORKLOAD_MEASUREMENT_BINARY) continuous-output
	$(TEXT_WORKLOAD_MEASUREMENT_BINARY) large-copy-paste
	$(TEXT_WORKLOAD_MEASUREMENT_BINARY) recognizer-long-line
	$(TEXT_WORKLOAD_MEASUREMENT_BINARY) recognizer-many-patterns
	$(TEXT_WORKLOAD_MEASUREMENT_BINARY) recognizer-continuous-output
	$(TEXT_WORKLOAD_MEASUREMENT_BINARY) recognizer-off-viewport
	$(TEXT_WORKLOAD_MEASUREMENT_BINARY) recognizer-retained-matches

.PHONY: test-text-sync
test: test-text-sync
test-text-sync: $(TEXT_SYNC_TEST_BINARY)
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(TEXT_SYNC_TEST_BINARY): tests/test_text_sync.c $(CORE_HEADERS) $(TEXT_MEASUREMENT_LIBRARY) tests/performance/text.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -DBOXRIG_MEASURE_TEXT_WORKLOADS $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(TEXT_MEASUREMENT_LIBRARY) $(SANITIZERS) -o $@

.PHONY: test-recognizer-projection
test: test-recognizer-projection
test-recognizer-projection: $(BUILD_DIR)/tests/test_recognizer_projection
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_recognizer_projection: tests/test_recognizer_projection.c $(CORE_HEADERS) $(TEXT_MEASUREMENT_LIBRARY) tests/performance/text.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -DBOXRIG_MEASURE_TEXT_WORKLOADS $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(TEXT_MEASUREMENT_LIBRARY) $(SANITIZERS) -o $@

.PHONY: test-recognizer-budget
test: test-recognizer-budget
test-recognizer-budget: $(BUILD_DIR)/tests/test_recognizer_budget
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_recognizer_budget: tests/test_recognizer_budget.c $(CORE_HEADERS) $(TEXT_MEASUREMENT_LIBRARY) tests/performance/text.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -DBOXRIG_MEASURE_TEXT_WORKLOADS $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(TEXT_MEASUREMENT_LIBRARY) $(SANITIZERS) -o $@

.PHONY: test-recognizer-reuse
test: test-recognizer-reuse
test-recognizer-reuse: $(BUILD_DIR)/tests/test_recognizer_reuse
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_recognizer_reuse: tests/test_recognizer_reuse.c $(CORE_HEADERS) $(TEXT_MEASUREMENT_LIBRARY) tests/performance/text.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -DBOXRIG_MEASURE_TEXT_WORKLOADS $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(TEXT_MEASUREMENT_LIBRARY) $(SANITIZERS) -Wl,--wrap=calloc -Wl,--wrap=realloc -o $@

$(TEXT_MEASUREMENT_TEXT_OBJECT): src/core/text.c $(CORE_HEADERS) tests/performance/text.mk $(TEST_CONFIG_FILES) | \
		$(TEXT_MEASUREMENT_BUILD_DIR)
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) -DBOXRIG_MEASURE_TEXT_WORKLOADS -c $< -o $@

$(TEXT_MEASUREMENT_RECOGNIZER_OBJECT): src/core/recognizer.c \
		$(CORE_HEADERS) tests/performance/text.mk $(TEST_CONFIG_FILES) | $(TEXT_MEASUREMENT_BUILD_DIR)
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) -DBOXRIG_MEASURE_TEXT_WORKLOADS -c $< -o $@

$(TEXT_MEASUREMENT_GRAPHICS_OBJECT): src/core/graphics_protocol.c \
		$(CORE_HEADERS) tests/performance/text.mk $(TEST_CONFIG_FILES) | $(TEXT_MEASUREMENT_BUILD_DIR)
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) -DBOXRIG_MEASURE_TEXT_WORKLOADS -c $< -o $@

$(TEXT_MEASUREMENT_INTERPRETER_OBJECT): src/core/interpreter.c \
		$(CORE_HEADERS) tests/performance/text.mk $(TEST_CONFIG_FILES) | $(TEXT_MEASUREMENT_BUILD_DIR)
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) -DBOXRIG_MEASURE_TEXT_WORKLOADS -c $< -o $@

$(TEXT_MEASUREMENT_TERMINAL_OBJECT): src/core/terminal.c \
		$(CORE_HEADERS) tests/performance/text.mk $(TEST_CONFIG_FILES) | $(TEXT_MEASUREMENT_BUILD_DIR)
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) -DBOXRIG_MEASURE_TEXT_WORKLOADS -c $< -o $@

$(TEXT_MEASUREMENT_SCREEN_OBJECT): src/core/screen.c \
		$(CORE_HEADERS) tests/performance/text.mk $(TEST_CONFIG_FILES) | $(TEXT_MEASUREMENT_BUILD_DIR)
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) -DBOXRIG_MEASURE_TEXT_WORKLOADS -c $< -o $@

$(TEXT_MEASUREMENT_LIBRARY): $(TEXT_MEASUREMENT_CORE_OBJECTS) \
		$(UTF8PROC_OBJECT) $(LIBPNG_OBJECTS) $(ZLIB_OBJECTS) | \
		$(TEXT_MEASUREMENT_BUILD_DIR)
	$(RM) $@
	$(AR) rcs $@ $^

$(TEXT_WORKLOAD_MEASUREMENT_BINARY): tests/measure_text_workloads.c \
		$(TEXT_MEASUREMENT_LIBRARY) tests/performance/text.mk $(TEST_CONFIG_FILES) | $(TEXT_MEASUREMENT_BUILD_DIR)
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) -DBOXRIG_MEASURE_TEXT_WORKLOADS $< \
		$(TEXT_MEASUREMENT_LIBRARY) -Wl,--wrap=malloc \
		-Wl,--wrap=calloc -Wl,--wrap=realloc -Wl,--wrap=free \
		-Wl,--wrap=memmove -o $@

$(TEXT_MEASUREMENT_BUILD_DIR)/measure_text_workloads_unwrapped: \
		tests/measure_text_workloads.c $(TEXT_MEASUREMENT_LIBRARY) tests/performance/text.mk $(TEST_CONFIG_FILES) | \
		$(TEXT_MEASUREMENT_BUILD_DIR)
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) -DBOXRIG_MEASURE_TEXT_WORKLOADS \
		-DBOXRIG_MEASURE_UNWRAPPED $< $(TEXT_MEASUREMENT_LIBRARY) -o $@

$(OSC_RECOGNIZER_REGRESSION_TEST_BINARY): \
		tests/test_osc_recognizer_regression.c $(LIBRARY) tests/performance/text.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/test_osc_recognizer_regression.c $(LIBRARY) \
		$(SANITIZERS) -o $@

$(BUILD_DIR)/tests/performance/steady_recognizer: tests/performance/steady_recognizer.c \
		tests/measure_text_workloads.c $(TEXT_MEASUREMENT_LIBRARY) tests/performance/text.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) -I. -DBOXRIG_MEASURE_TEXT_WORKLOADS $< \
		$(TEXT_MEASUREMENT_LIBRARY) -Wl,--wrap=malloc -Wl,--wrap=calloc \
		-Wl,--wrap=realloc -Wl,--wrap=free -Wl,--wrap=memmove -o $@

$(BUILD_DIR)/tests/performance/steady_recognizer_unwrapped: tests/performance/steady_recognizer.c \
		tests/measure_text_workloads.c $(TEXT_MEASUREMENT_LIBRARY) tests/performance/text.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) -I. -DBOXRIG_MEASURE_TEXT_WORKLOADS \
		-DBOXRIG_MEASURE_UNWRAPPED $< $(TEXT_MEASUREMENT_LIBRARY) -o $@

.PHONY: test-steady-recognizer
test: test-steady-recognizer
test-steady-recognizer: $(BUILD_DIR)/tests/performance/steady_recognizer
	$< self-test

.PHONY: test-performance-phases
test: test-performance-phases
test-performance-phases: $(PHASE_STATE_TEST)
	$(PHASE_STATE_TEST)

.PHONY: test-ascii-runs
.PHONY: test-input-profile
test: test-input-profile
test-input-profile: $(BUILD_DIR)/tests/performance/profile_input
	bash tests/performance/test_input_profile.sh $< $(BUILD_DIR)/tests/performance

$(BUILD_DIR)/tests/performance/profile_input: INPUT_PROFILE_FLAGS = \
	-Wl,--wrap=boxrig_screen_put_ascii_run -Wl,--wrap=boxrig_unicode_decoder_put \
	-Wl,--wrap=boxrig_screen_put_codepoint -Wl,--wrap=boxrig_screen_put_encoded \
	-Wl,--wrap=utf8proc_grapheme_break_stateful \
	-Wl,--wrap=utf8proc_get_property -Wl,--wrap=utf8proc_charwidth
$(BUILD_DIR)/tests/performance/profile_input_unwrapped: INPUT_PROFILE_FLAGS = -DBOXRIG_INPUT_UNWRAPPED

$(BUILD_DIR)/tests/performance/profile_input \
$(BUILD_DIR)/tests/performance/profile_input_unwrapped: tests/performance/profile_input.c \
		tests/measure_text_workloads.c $(TEXT_MEASUREMENT_LIBRARY) tests/performance/text.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) -DBOXRIG_MEASURE_TEXT_WORKLOADS -DBOXRIG_MEASURE_UNWRAPPED \
		$< $(TEXT_MEASUREMENT_LIBRARY) -Wl,--wrap=boxrig_terminal_create \
		-Wl,--wrap=boxrig_text_workload_counters_reset \
		-Wl,--wrap=boxrig_text_workload_counters_read \
		$(INPUT_PROFILE_FLAGS) -o $@

$(BUILD_DIR)/tests/performance/interactive_workload: tests/performance/interactive_workload.c \
		tests/performance/pty_workload.c tests/performance/interval_trace.c \
		tests/performance/interval_trace.h tests/performance/text.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< \
		tests/performance/interval_trace.c -o $@

$(BUILD_DIR)/tests/performance/interactive_probe: tests/performance/interactive_probe.c \
		tests/performance/text.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< \
		$(X11_LIBS) -lXtst -o $@

test: test-ascii-runs
test-ascii-runs: $(BUILD_DIR)/tests/test_ascii_runs
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_ascii_runs: tests/test_ascii_runs.c $(CORE_HEADERS) $(LIBRARY) tests/performance/text.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) $(SANITIZERS) -Wl,--wrap=boxrig_unicode_cluster_analyzer_accept -Wl,--wrap=malloc -o $@

$(TEXT_MEASUREMENT_BUILD_DIR):
	mkdir -p $@

$(TEXT_MEASUREMENT_CORE_OBJECTS): $(BOXRIG_CONFIG_STAMP)
