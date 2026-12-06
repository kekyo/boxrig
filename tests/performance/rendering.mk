.PHONY: test-pangocairo-backgrounds
test: test-pangocairo-backgrounds
test-pangocairo-backgrounds: $(BUILD_DIR)/tests/measure_pangocairo_backgrounds
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $< self-test

.PHONY: test-pangocairo-partial
test: test-pangocairo-partial
test-pangocairo-partial: $(BUILD_DIR)/tests/measure_pangocairo_partial
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $< self-test

$(BUILD_DIR)/tests/measure_pangocairo_partial: PARTIAL_MEASUREMENT_FLAGS = \
	-Wl,--wrap=cairo_fill -Wl,--wrap=boxrig_text_layout_visual_to_logical \
	-Wl,--wrap=boxrig_ui_color_resolve_cell -Wl,--wrap=pango_cairo_show_glyph_string
$(BUILD_DIR)/tests/measure_pangocairo_partial_unwrapped: PARTIAL_MEASUREMENT_FLAGS = \
	-DBOXRIG_BACKGROUND_MEASURE_UNWRAPPED

$(BUILD_DIR)/tests/measure_pangocairo_partial \
$(BUILD_DIR)/tests/measure_pangocairo_partial_unwrapped: tests/pangocairo/measure_partial.c \
		tests/pangocairo/measure_backgrounds.c src/pangocairo/renderer.c \
		src/pangocairo/renderer.h src/pangocairo/renderer_private.h src/pangocairo/glyph_fit.h src/ui/glyph_fit.h \
		src/ui/view_private.h src/ui/color_private.h $(PANGO_CANDIDATE_OBJECT) \
		$(UI_HEADERS) $(UI_LIBRARY) $(LIBRARY) tests/performance/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc $(POSIX_CPPFLAGS) \
		$(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) \
		tests/pangocairo/measure_partial.c src/pangocairo/renderer.c \
		$(PANGO_CANDIDATE_OBJECT) $(UI_LIBRARY) $(LIBRARY) \
		$(PANGO_CAIRO_LIBS) $(SANITIZERS) $(PARTIAL_MEASUREMENT_FLAGS) -o $@

$(BUILD_DIR)/tests/measure_pangocairo_backgrounds: BACKGROUND_MEASUREMENT_FLAGS = \
	-Wl,--wrap=cairo_fill -Wl,--wrap=boxrig_text_layout_visual_to_logical
$(BUILD_DIR)/tests/measure_pangocairo_backgrounds_unwrapped: BACKGROUND_MEASUREMENT_FLAGS = \
	-DBOXRIG_BACKGROUND_MEASURE_UNWRAPPED

$(BUILD_DIR)/tests/measure_pangocairo_backgrounds \
$(BUILD_DIR)/tests/measure_pangocairo_backgrounds_unwrapped: tests/pangocairo/measure_backgrounds.c \
		src/pangocairo/renderer.c src/pangocairo/renderer.h \
		src/pangocairo/renderer_private.h src/pangocairo/glyph_fit.h src/ui/glyph_fit.h src/ui/view_private.h src/ui/color_private.h \
		$(PANGO_CANDIDATE_OBJECT) $(UI_HEADERS) $(UI_LIBRARY) $(LIBRARY) tests/performance/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc $(POSIX_CPPFLAGS) \
		$(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) \
		tests/pangocairo/measure_backgrounds.c src/pangocairo/renderer.c \
		$(PANGO_CANDIDATE_OBJECT) $(UI_LIBRARY) $(LIBRARY) \
		$(PANGO_CAIRO_LIBS) $(SANITIZERS) $(BACKGROUND_MEASUREMENT_FLAGS) -o $@

OPENGL_UPDATE_PROBES := $(BUILD_DIR)/boxrig_term/x11/boxrig_term_work $(BUILD_DIR)/boxrig_term/gtk3/boxrig_term_work
$(OPENGL_UPDATE_PROBES): UPDATE_PROBE_SOURCE := tests/performance/opengl_update_probe.c
$(OPENGL_UPDATE_PROBES): UPDATE_PROBE_FLAGS := -Wl,--wrap=boxrig_ogl_renderer_lifecycle_create \
	-Wl,--wrap=boxrig_ogl_text_provider_shape_row -Wl,--wrap=boxrig_renderer_lifecycle_prepare_frame \
	-Wl,--wrap=boxrig_terminal_feed -Wl,--wrap=pango_shape_item $(PANGO_CAIRO_CPPFLAGS)
$(OPENGL_UPDATE_PROBES): tests/performance/opengl_update_probe.c tests/performance/rendering.mk
.PHONY: opengl-update-probes
opengl-update-probes: $(OPENGL_UPDATE_PROBES)

IMAGE_PHASE_PROBES := $(BUILD_DIR)/boxrig_term/x11/boxrig_term_image_work $(BUILD_DIR)/boxrig_term/gtk3/boxrig_term_image_work
IMAGE_PHASE_FLAGS := -Wl,--wrap=boxrig_kitty_graphics_set_consumer -Wl,--wrap=boxrig_terminal_feed \
	-Wl,--wrap=boxrig_renderer_lifecycle_prepare_frame -Wl,--wrap=boxrig_gl_runtime_upload_texture
$(IMAGE_PHASE_PROBES): UPDATE_PROBE_SOURCE := tests/performance/image_phase_probe.c
$(BUILD_DIR)/boxrig_term/x11/boxrig_term_image_work: UPDATE_PROBE_FLAGS := $(IMAGE_PHASE_FLAGS) \
	$(PANGO_CAIRO_CPPFLAGS) -Wl,--wrap=eglSwapBuffers -Wl,--wrap=glBlitFramebuffer
$(BUILD_DIR)/boxrig_term/gtk3/boxrig_term_image_work: UPDATE_PROBE_FLAGS := $(IMAGE_PHASE_FLAGS) \
	-DBOXRIG_IMAGE_GTK -Wl,--wrap=boxrig_pango_cairo_renderer_draw_view_composition \
	-Wl,--wrap=boxrig_premultiplied_image_create -Wl,--wrap=boxrig_composite_premultiplied_image \
	-Wl,--wrap=boxrig_pango_cairo_renderer_surface -Wl,--wrap=cairo_surface_mark_dirty \
	-Wl,--wrap=boxrig_gtk_gl_surface_present -Wl,--wrap=gtk_gl_area_queue_render \
	-Wl,--wrap=gtk_widget_add_tick_callback
$(IMAGE_PHASE_PROBES): tests/performance/image_phase_probe.c tests/performance/rendering.mk
.PHONY: image-phase-probes
image-phase-probes: $(IMAGE_PHASE_PROBES)

$(GTK3_GRAYSCALE_SAMPLE): UPDATE_PROBE_SOURCE := tests/performance/gtk3_grayscale.c
$(GTK3_GRAYSCALE_SAMPLE): UPDATE_PROBE_FLAGS := -Wl,--wrap=boxrig_font_rendering_policy_default
$(GTK3_GRAYSCALE_SAMPLE): tests/performance/gtk3_grayscale.c tests/performance/rendering.mk

.PHONY: test-pangocairo-updates
test: test-pangocairo-updates
test-pangocairo-updates: $(BUILD_DIR)/tests/test_pangocairo_updates $(BUILD_DIR)/tests/test_pangocairo_paint_updates
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $< self-test
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_pangocairo_paint_updates

$(BUILD_DIR)/tests/test_pangocairo_updates: CAIRO_UPDATE_SANITIZERS = $(SANITIZERS)
.PHONY: measure-checkpoint-draw
measure-checkpoint-draw: $(BUILD_DIR)/tests/performance/checkpoint_draw
	$<

$(BUILD_DIR)/tests/performance/cairo_grid_replay $(BUILD_DIR)/tests/performance/checkpoint_draw: $(BUILD_DIR)/tests/performance/%: tests/performance/%.c \
		src/pangocairo/renderer.c src/pangocairo/renderer.h src/pangocairo/renderer_private.h \
		src/pangocairo/glyph_fit.h src/ui/glyph_fit.h $(PANGO_CANDIDATE_OBJECT) $(UI_HEADERS) \
		$(UI_LIBRARY) $(LIBRARY) tests/performance/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc $(POSIX_CPPFLAGS) $(PANGO_CAIRO_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $< src/pangocairo/renderer.c $(PANGO_CANDIDATE_OBJECT) \
		$(UI_LIBRARY) $(LIBRARY) $(PANGO_CAIRO_LIBS) -o $@

$(BUILD_DIR)/tests/test_pangocairo_updates $(BUILD_DIR)/tests/performance/measure_pangocairo_updates: \
		tests/pangocairo/measure_updates.c src/pangocairo/renderer.c \
		src/pangocairo/renderer.h src/pangocairo/renderer_private.h src/pangocairo/glyph_fit.h \
		src/ui/glyph_fit.h src/ui/view_private.h src/ui/color_private.h \
		$(PANGO_CANDIDATE_OBJECT) $(UI_HEADERS) $(UI_LIBRARY) $(LIBRARY) tests/performance/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests/performance
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc $(POSIX_CPPFLAGS) \
		$(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(CAIRO_UPDATE_SANITIZERS) \
		tests/pangocairo/measure_updates.c src/pangocairo/renderer.c \
		$(PANGO_CANDIDATE_OBJECT) $(UI_LIBRARY) $(LIBRARY) \
		$(PANGO_CAIRO_LIBS) $(CAIRO_UPDATE_SANITIZERS) -o $@

$(BUILD_DIR)/tests/test_pangocairo_paint_updates: tests/pangocairo/test_paint_updates.c \
		src/pangocairo/renderer.c src/pangocairo/renderer.h src/pangocairo/renderer_private.h \
		src/pangocairo/glyph_fit.h src/ui/glyph_fit.h src/ui/view_private.h src/ui/color_private.h \
		$(PANGO_CANDIDATE_OBJECT) $(UI_HEADERS) $(UI_LIBRARY) $(LIBRARY) tests/performance/rendering.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) -Isrc $(POSIX_CPPFLAGS) $(PANGO_CAIRO_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< src/pangocairo/renderer.c \
		$(PANGO_CANDIDATE_OBJECT) $(UI_LIBRARY) $(LIBRARY) $(PANGO_CAIRO_LIBS) $(SANITIZERS) -o $@
