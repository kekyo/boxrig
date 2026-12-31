CG_LIBRARY := $(BUILD_DIR)/libboxrig-coregraphics.a
CG_OBJECTS := $(addprefix $(BUILD_DIR)/coregraphics/,line.o renderer.o)
CG_FRAMEWORKS := -framework CoreFoundation -framework CoreGraphics -framework CoreText
$(CG_OBJECTS): $(BUILD_DIR)/coregraphics/%.o: src/coregraphics/%.c src/coregraphics/line.h \
		include/boxrig/coregraphics.h $(CORE_PUBLIC_HEADERS) $(UI_HEADERS) $(wildcard src/ui/*.h) \
		src/coregraphics/rules.mk $(SIMD_CPU_STAMP) $(BOXRIG_CONFIG_STAMP)
	@mkdir -p $(@D)
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) -Isrc $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(CG_LIBRARY): $(CG_OBJECTS)
	$(RM) $@
	$(AR) rcs $@ $^
native: $(CG_LIBRARY)
