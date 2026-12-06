$(BUILD_DIR)/tests/performance/notcurses_replay: tests/performance/notcurses_replay.c $(LIBRARY) tests/performance/replay.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(LIBRARY) -o $@

.PHONY: test-notcurses-replay
test: test-notcurses-replay
test-notcurses-replay: $(BUILD_DIR)/tests/performance/notcurses_replay
	bash tests/performance/test_notcurses_replay.sh $<

$(BUILD_DIR)/tests/performance/terminal_geometry: tests/performance/terminal_geometry.c tests/performance/replay.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< -o $@

.PHONY: notcurses-evaluation-tools
notcurses-evaluation-tools: $(GTK3_EXAMPLE_BINARY) $(BUILD_DIR)/tests/performance/notcurses_replay $(BUILD_DIR)/tests/performance/terminal_geometry $(BUILD_DIR)/tests/performance/annotation_gl_vendor

# Only this optional measurement probe needs the demo's matching headers.
NOTCURSES_CPPFLAGS ?= $(shell pkg-config --cflags notcurses)
.PHONY: notcurses-part-tools
notcurses-part-tools: $(EXAMPLE_BINARY) $(BUILD_DIR)/tests/performance/notcurses_parts.so $(BUILD_DIR)/tests/performance/terminal_geometry $(BUILD_DIR)/tests/performance/annotation_gl_vendor

$(BUILD_DIR)/tests/performance/notcurses_parts.so: tests/performance/notcurses_parts.c tests/performance/replay.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(CPPFLAGS) $(NOTCURSES_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -shared -fPIC $< -ldl -o $@

$(BUILD_DIR)/tests/performance/frame_latency: tests/performance/frame_latency.c tests/performance/replay.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $$(pkg-config --cflags --libs x11 xtst) -o $@

.PHONY: test-frame-latency
test: test-frame-latency
test-frame-latency: $(PHASE_TRACE_BINARY) $(BUILD_DIR)/tests/performance/frame_latency $(BUILD_DIR)/tests/performance/terminal_geometry $(BUILD_DIR)/tests/performance/annotation_gl_vendor
	output=$$(mktemp -d $(BUILD_DIR)/tests/performance/frame-latency.XXXXXXXX); \
		xvfb-run -a -s '-screen 0 1280x800x24' bash tests/performance/run_frame_latency.sh \
		$(PHASE_TRACE_BINARY) cairo 24 80 "$$output/cairo"
	output=$$(mktemp -d $(BUILD_DIR)/tests/performance/frame-burst.XXXXXXXX); \
		BOXRIG_LATENCY_CONTINUOUS=1 xvfb-run -a -s '-screen 0 1280x800x24' bash tests/performance/run_frame_latency.sh \
		$(PHASE_TRACE_BINARY) cairo 24 80 "$$output/cairo" && \
		awk 'NR > 1 && $$2 == 0 { exit 1 } END { if (NR != 24) exit 1 }' "$$output/cairo/burst.tsv"
	output=$$(mktemp -d $(BUILD_DIR)/tests/performance/key-echo.XXXXXXXX); \
		BOXRIG_PERFORMANCE_DIR=$(BUILD_DIR)/tests/performance BOXRIG_LATENCY_KEY_ECHO=1 \
		BOXRIG_GTK_IME=gtk GTK_IM_MODULE=gtk-im-context-simple xvfb-run -a \
		bash tests/performance/run_frame_latency.sh $(PHASE_TRACE_BINARY) cairo 24 80 "$$output/cairo"
