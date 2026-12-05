# Only the optional kernels require the extra ISA. Keep dispatch and the
# rest of a generic Linux binary at the distribution's baseline.
SIMD_TARGET := $(shell $(CC) $(CFLAGS) -dumpmachine)
SIMD_DEFINES := $(shell $(CC) $(CPPFLAGS) $(CFLAGS) -dM -E -x c src/simd.h | awk '$$2 ~ /^BOXRIG_(ENABLE_SIMD|SIMD_(RVV|NEON))$$/ {print $$2 "=" $$3}')
ifeq ($(filter BOXRIG_ENABLE_SIMD=0 BOXRIG_SIMD_NEON=1 BOXRIG_SIMD_RVV=1,$(SIMD_DEFINES)),)
ifneq ($(filter arm%linux-gnueabihf,$(SIMD_TARGET)),)
SIMD_VECTOR_FLAGS := -mfpu=neon
SIMD_VECTOR_HEADER := arm_neon.h
else ifneq ($(filter riscv64%,$(SIMD_TARGET)),)
ifneq ($(findstring linux,$(SIMD_TARGET)),)
SIMD_VECTOR_FLAGS := -march=rv64gcv
SIMD_VECTOR_HEADER := riscv_vector.h
endif
endif
endif
ifdef SIMD_VECTOR_FLAGS
# Older toolchains can build the scalar library without vector intrinsics.
SIMD_CAN_BUILD := $(shell printf '%s\n' '#include "$(abspath src/simd.h)"' '#include <$(SIMD_VECTOR_HEADER)>' '#if !defined(BOXRIG_SIMD_NEON) && !defined(BOXRIG_SIMD_RVV)' '#error unsupported intrinsic API' '#endif' | $(CC) $(CPPFLAGS) $(CFLAGS) $(SIMD_VECTOR_FLAGS) -x c -fsyntax-only - >/dev/null 2>&1 && echo 1)
ifeq ($(SIMD_CAN_BUILD),1)
$(BUILD_DIR)/core/graphics_base64_vector.o $(BUILD_DIR)/core/compact_vector.o $(BUILD_DIR)/core/printable_vector.o $(BUILD_DIR)/ui/pixel_rows_vector.o: private override CFLAGS += $(SIMD_VECTOR_FLAGS)
$(BUILD_DIR)/core/graphics_base64.o $(BUILD_DIR)/core/compact.o $(BUILD_DIR)/core/parser.o $(PARSER_TEST_BINARY) $(BUILD_DIR)/ui/pixel_rows.o: private override CPPFLAGS += -DBOXRIG_SIMD_MULTIVERSION=1
endif
endif

# Rebuild just the affected objects if the user changes the SIMD setting.
SIMD_STAMP := $(BUILD_DIR)/simd.config
SIMD_SETTINGS := $(SIMD_DEFINES) $(SIMD_CAN_BUILD) $(SIMD_VECTOR_FLAGS)
ifneq ($(strip $(file <$(SIMD_STAMP))),$(strip $(SIMD_SETTINGS)))
.PHONY: force-simd-config
$(SIMD_STAMP): force-simd-config
endif
$(SIMD_STAMP):
	@mkdir -p $(@D)
	@printf '%s\n' '$(strip $(SIMD_SETTINGS))' > $@

SIMD_OBJECTS := core/graphics_base64.o core/graphics_base64_vector.o core/compact.o core/compact_vector.o core/parser.o core/printable_vector.o ui/image.o ui/pixel_rows.o ui/pixel_rows_vector.o
$(foreach dir,$(BUILD_DIR) $(MINGW_AMD64_BUILD_DIR) $(MINGW_I686_BUILD_DIR),$(addprefix $(dir)/,$(SIMD_OBJECTS))) $(PARSER_TEST_BINARY): src/simd.h $(SIMD_STAMP)
$(foreach dir,$(BUILD_DIR) $(MINGW_AMD64_BUILD_DIR) $(MINGW_I686_BUILD_DIR),$(addprefix $(dir)/,ui/pixel.o ui/pixel_rows.o ui/pixel_rows_vector.o ui/image.o ui/view.o opengl/renderer.o)): src/ui/pixel_rows.h
$(foreach dir,$(BUILD_DIR) $(MINGW_AMD64_BUILD_DIR) $(MINGW_I686_BUILD_DIR),$(addprefix $(dir)/,core/compact.o core/compact_vector.o)): src/core/compact_vector.h
