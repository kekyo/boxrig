PANGO_CANDIDATE_OBJECT := $(BUILD_DIR)/pangocairo/candidates.o

$(PANGO_CANDIDATE_OBJECT): src/pangocairo/candidates.c src/pangocairo/candidates.h src/ui/candidates_private.h $(UI_HEADERS) src/pangocairo/rules.mk src/build-config.mk | $(BUILD_DIR)
	mkdir -p $(dir $@)
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) $(PANGO_CAIRO_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(BUILD_DIR)/gtk3/pangocairo_renderer.o $(BUILD_DIR)/gtk4/pangocairo_renderer.o $(BUILD_DIR)/wayland/pangocairo_renderer.o: src/pangocairo/candidates.h
