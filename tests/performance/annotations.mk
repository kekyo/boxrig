ANNOTATION_COST_BINARY := $(BUILD_DIR)/tests/performance/annotation_cost
ANNOTATION_COST_UNWRAPPED_BINARY := \
	$(BUILD_DIR)/tests/performance/annotation_cost_unwrapped

$(ANNOTATION_COST_BINARY): ANNOTATION_COST_FLAGS = \
	-Wl,--wrap=boxrig_terminal_get_text_fragment
$(ANNOTATION_COST_UNWRAPPED_BINARY): ANNOTATION_COST_FLAGS = \
	-DBOXRIG_ANNOTATION_UNWRAPPED
$(ANNOTATION_COST_BINARY) $(ANNOTATION_COST_UNWRAPPED_BINARY): \
		tests/performance/annotation_cost.c $(UI_LIBRARY) $(LIBRARY) tests/performance/annotations.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) $< $(UI_LIBRARY) $(LIBRARY) \
		$(ANNOTATION_COST_FLAGS) -o $@

.PHONY: test-annotation-cost
test: test-annotation-cost
test-annotation-cost: $(ANNOTATION_COST_BINARY) $(ANNOTATION_COST_UNWRAPPED_BINARY)
	$(ANNOTATION_COST_BINARY) self-test
	$(ANNOTATION_COST_UNWRAPPED_BINARY) self-test
	$(ANNOTATION_COST_BINARY) 16 10 45 2 bound
	$(ANNOTATION_COST_BINARY) 10000 10 45 2 bound
	$(ANNOTATION_COST_BINARY) 1000 0 45 2 bound
	$(ANNOTATION_COST_BINARY) 1000 100 45 2 bound hidden
	$(ANNOTATION_COST_BINARY) 1000 100 45 2 bound visible

$(BUILD_DIR)/tests/performance/selection_cost: \
		tests/performance/selection_cost.c $(UI_LIBRARY) $(LIBRARY) tests/performance/annotations.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) $< $(UI_LIBRARY) $(LIBRARY) \
		-Wl,--wrap=boxrig_terminal_get_text_fragment \
		-Wl,--wrap=boxrig_terminal_create_text_snapshot -o $@

.PHONY: test-selection-cost
test: test-selection-cost
test-selection-cost: $(BUILD_DIR)/tests/performance/selection_cost \
		$(BUILD_DIR)/tests/performance/selection_cost_cairo
	$(BUILD_DIR)/tests/performance/selection_cost
	$(BUILD_DIR)/tests/performance/selection_cost_cairo

$(BUILD_DIR)/tests/performance/selection_cost_cairo: \
		tests/performance/selection_cost.c src/pangocairo/renderer.c \
		$(PANGO_CANDIDATE_OBJECT) $(UI_LIBRARY) $(LIBRARY) tests/performance/annotations.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc $(POSIX_CPPFLAGS) \
		$(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		-DBOXRIG_SELECTION_COST_CAIRO $< src/pangocairo/renderer.c \
		$(PANGO_CANDIDATE_OBJECT) $(UI_LIBRARY) $(LIBRARY) \
		$(PANGO_CAIRO_LIBS) -Wl,--wrap=boxrig_terminal_get_text_fragment \
		-Wl,--wrap=boxrig_terminal_create_text_snapshot -o $@

$(BUILD_DIR)/tests/performance/annotation_gtk_peer: tests/performance/annotation_gtk_peer.c tests/performance/annotations.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< -o $@

$(BUILD_DIR)/tests/performance/annotation_gtk_probe: tests/performance/annotation_gtk_probe.c tests/performance/annotations.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(POSIX_CPPFLAGS) $(X11_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(X11_LIBS) -lXtst -o $@

$(BUILD_DIR)/tests/performance/annotation_gl_vendor: tests/performance/annotation_gl_vendor.c tests/performance/annotations.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< -lX11 -lGL -o $@

$(BUILD_DIR)/tests/performance/annotation_gtk_counted: $(GTK3_EXAMPLE_SOURCES) \
		tests/performance/annotation_gtk_count.c $(GTK3_LIBRARY) $(NOTIFICATION_LIBRARY) \
		$(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) \
		tests/performance/annotations.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) \
		-DBOXRIG_ANNOTATION_COUNT_LINE_CLEAR=1 \
		$(GTK3_EXAMPLE_SOURCES) tests/performance/annotation_gtk_count.c \
		$(GTK3_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) \
		$(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) -lutil $(POSIX_URI_LIBS) \
		-Wl,--wrap=boxrig_term_text_policy_create \
		-Wl,--wrap=boxrig_term_text_policy_resume \
		-Wl,--wrap=boxrig_ui_view_replace_text_annotations \
		-Wl,--wrap=boxrig_ui_view_clear_text_annotation_line \
		-Wl,--wrap=boxrig_ui_view_clear_text_annotations \
		-Wl,--wrap=boxrig_terminal_text_recognizer_event_peek -o $@

PLAN11_BASELINE_TEXT_POLICY := $(BUILD_DIR)/tests/performance/plan11-text_policy.c
PLAN11_BASELINE_GTK3_SOURCES := \
	$(filter-out examples/boxrig_term/common/text_policy.c,$(GTK3_EXAMPLE_SOURCES)) \
	$(PLAN11_BASELINE_TEXT_POLICY)

$(PLAN11_BASELINE_TEXT_POLICY): | $(BUILD_DIR)/tests/performance
	git show 2a7a682:examples/boxrig_term/common/text_policy.c > $@.tmp && mv $@.tmp $@

$(BUILD_DIR)/tests/performance/annotation_gtk_counted_baseline: $(PLAN11_BASELINE_GTK3_SOURCES) \
		tests/performance/annotation_gtk_count.c $(GTK3_LIBRARY) $(NOTIFICATION_LIBRARY) \
		$(POSIX_LIBRARY) $(SESSION_LIBRARY) artifacts/plan11/baseline/libboxrig-ui.a \
		artifacts/plan11/baseline/libboxrig.a tests/performance/annotations.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_URI_CPPFLAGS) $(POSIX_CPPFLAGS) \
		-Iexamples/boxrig_term/common \
		$(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) \
		$(PLAN11_BASELINE_GTK3_SOURCES) tests/performance/annotation_gtk_count.c \
		$(GTK3_LIBRARY) $(NOTIFICATION_LIBRARY) $(POSIX_LIBRARY) $(SESSION_LIBRARY) \
		artifacts/plan11/baseline/libboxrig-ui.a artifacts/plan11/baseline/libboxrig.a \
		$(GTK3_LIBS) -lutil $(POSIX_URI_LIBS) \
		-Wl,--wrap=boxrig_term_text_policy_create \
		-Wl,--wrap=boxrig_term_text_policy_resume \
		-Wl,--wrap=boxrig_ui_view_replace_text_annotations \
		-Wl,--wrap=boxrig_ui_view_clear_text_annotations \
		-Wl,--wrap=boxrig_terminal_text_recognizer_event_peek -o $@

.PHONY: test-annotation-gtk annotation-gtk-comparison annotation-gtk-stress
test: test-annotation-gtk
test-annotation-gtk: $(GTK3_EXAMPLE_BINARY) $(BUILD_DIR)/tests/performance/annotation_gtk_peer $(BUILD_DIR)/tests/performance/annotation_gtk_probe $(BUILD_DIR)/tests/performance/annotation_gl_vendor
	bash tests/performance/run_annotation_gtk.sh $(GTK3_EXAMPLE_BINARY) $(BUILD_DIR)/tests/performance/annotation_gtk_peer $(BUILD_DIR)/tests/performance/annotation_gtk_probe cairo 0 idle none $(BUILD_DIR)/tests/performance/annotation-gtk-smoke

annotation-gtk-comparison: $(GTK3_EXAMPLE_BINARY) $(BUILD_DIR)/tests/performance/annotation_gtk_peer $(BUILD_DIR)/tests/performance/annotation_gtk_probe $(BUILD_DIR)/tests/performance/annotation_gl_vendor $(BUILD_DIR)/tests/performance/annotation_gtk_counted $(BUILD_DIR)/tests/performance/annotation_gtk_counted_baseline
	node tests/performance/run_annotation_gtk_matrix.mjs artifacts/plan11/gtk-matrix

annotation-gtk-stress: $(BUILD_DIR)/tests/performance/annotation_gtk_peer $(BUILD_DIR)/tests/performance/annotation_gtk_probe $(BUILD_DIR)/tests/performance/annotation_gl_vendor
	node tests/performance/run_annotation_gtk_stress.mjs artifacts/plan11/gtk-matrix
