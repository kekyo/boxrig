# Only the optional kernels require the extra ISA. Keep dispatch and the
# rest of a generic Linux binary at the distribution's baseline.
SIMD_TARGET := $(shell $(CC) $(CPPFLAGS) $(CFLAGS) -dumpmachine)
SIMD_DEFINES := $(shell $(CC) $(CPPFLAGS) $(CFLAGS) -dM -E -x c src/simd.h | awk '$$2 ~ /^(BOXRIG_(ENABLE_SIMD|SIMD_(RVV|NEON))|__SSE2__|__SSSE3__)$$/ {print $$2 "=" $$3}')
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
# Check the baseline libc and kernel headers too. Linking catches a libc
# which declares getauxval in the headers but does not export it.
SIMD_CAN_BUILD := $(shell printf '%s\n' '#include "$(abspath src/simd.h)"' '#include <$(SIMD_VECTOR_HEADER)>' '#if !defined(BOXRIG_SIMD_NEON) && !defined(BOXRIG_SIMD_RVV)' '#error unsupported intrinsic API' '#endif' | $(CC) $(CPPFLAGS) $(CFLAGS) $(SIMD_VECTOR_FLAGS) -x c -fsyntax-only - >/dev/null 2>&1 && \
	printf '%s\n' '#define BOXRIG_SIMD_MULTIVERSION 1' '#include "$(abspath src/simd.h)"' 'int main(void) { return boxrig_has_vector(); }' | $(CC) $(CPPFLAGS) $(CFLAGS) -std=c99 -Werror=implicit-function-declaration -x c - $(LDFLAGS) -o /dev/null >/dev/null 2>&1 && echo 1)
ifeq ($(SIMD_CAN_BUILD),1)
$(BUILD_DIR)/core/graphics_base64_vector.o $(BUILD_DIR)/core/compact_vector.o $(BUILD_DIR)/core/printable_vector.o $(BUILD_DIR)/ui/pixel_rows_vector.o: private override CFLAGS += $(SIMD_VECTOR_FLAGS)
$(BUILD_DIR)/core/graphics_base64.o $(BUILD_DIR)/core/compact.o $(BUILD_DIR)/core/parser.o $(PARSER_TEST_BINARY) $(BUILD_DIR)/ui/pixel_rows.o: private override CPPFLAGS += -DBOXRIG_SIMD_MULTIVERSION=1
endif
endif

# A different target ISA can also change compiler-generated instructions
# in ordinary code and bundled libraries. Compare the built-in macros of
# each SDK compiler, independently of the project SIMD on/off switch.
SIMD_HASH := $(if $(filter Darwin,$(BOXRIG_PLATFORM)),shasum -a 256,sha256sum)
compiler_target_signature = $(shell $(1) $(CPPFLAGS) $(CFLAGS) -dM -E -x c /dev/null 2>/dev/null | awk '$$2 ~ /^__/ { print }' | LC_ALL=C sort | $(SIMD_HASH) | cut -d' ' -f1)
SIMD_CPU_SETTINGS := $(call compiler_target_signature,$(CC))
ifneq ($(BOXRIG_PLATFORM),Darwin)
SIMD_CPU_SETTINGS += $(call compiler_target_signature,$(MINGW_AMD64_CC)) $(call compiler_target_signature,$(MINGW_I686_CC))
endif
SIMD_CPU_STAMP := $(BUILD_DIR)/target-cpu.config
SIMD_STAMP := $(BUILD_DIR)/simd.config
SIMD_SETTINGS := $(strip $(SIMD_DEFINES) $(SIMD_CAN_BUILD) $(SIMD_VECTOR_FLAGS))

.PHONY: force-simd-config
ifneq ($(file <$(SIMD_CPU_STAMP)),$(SIMD_CPU_SETTINGS))
$(SIMD_CPU_STAMP): force-simd-config
endif
ifneq ($(file <$(SIMD_STAMP)),$(SIMD_SETTINGS))
$(SIMD_STAMP): force-simd-config
endif
$(SIMD_CPU_STAMP): private config := $(SIMD_CPU_SETTINGS)
$(SIMD_STAMP): private config := $(SIMD_SETTINGS)
$(SIMD_CPU_STAMP) $(SIMD_STAMP):
	@mkdir -p $(@D)
	@printf '%s\n' '$(config)' > $@

SIMD_NATIVE_OBJECTS := $(CORE_OBJECTS) $(TEXT_MEASUREMENT_CORE_OBJECTS) $(UTF8PROC_OBJECT) $(LIBPNG_OBJECTS) $(ZLIB_OBJECTS) \
	$(UI_OBJECTS) $(SESSION_OBJECTS) $(POSIX_OBJECTS) $(X11_OBJECTS) $(GTK3_OBJECTS) $(GTK4_OBJECTS) $(WAYLAND_OBJECTS) \
	$(OPENGL_RENDERER_OBJECTS) $(X11_OPENGL_OBJECTS) $(WAYLAND_OPENGL_OBJECTS) $(NOTIFICATION_OBJECTS) \
	$(BUILD_DIR)/background_effect/gtk3.o $(BUILD_DIR)/background_effect/gtk4.o $(BUILD_DIR)/boxrig_term/uri_launcher.o
SIMD_WIN32_OBJECTS := $(foreach arch,MINGW_AMD64 MINGW_I686,$(foreach group,CORE_OBJECTS UI_OBJECTS SESSION_OBJECTS WIN32_OBJECTS UTF8PROC_OBJECT LIBPNG_OBJECTS ZLIB_OBJECTS OGL_OBJECTS WGL_OBJECTS,$($(arch)_$(group)))) \
	$(D3D11_AMD64_OBJECTS) $(D3D11_I686_OBJECTS)
$(sort $(SIMD_NATIVE_OBJECTS) $(SIMD_WIN32_OBJECTS)): $(SIMD_CPU_STAMP)

SIMD_OBJECTS := core/graphics_base64.o core/graphics_base64_vector.o core/compact.o core/compact_vector.o core/parser.o core/printable_vector.o ui/image.o ui/pixel_rows.o ui/pixel_rows_vector.o
$(foreach dir,$(BUILD_DIR) $(MINGW_AMD64_BUILD_DIR) $(MINGW_I686_BUILD_DIR),$(addprefix $(dir)/,$(SIMD_OBJECTS))) $(PARSER_TEST_BINARY): src/simd.h $(SIMD_STAMP)
$(foreach dir,$(BUILD_DIR) $(MINGW_AMD64_BUILD_DIR) $(MINGW_I686_BUILD_DIR),$(addprefix $(dir)/,ui/pixel.o ui/pixel_rows.o ui/pixel_rows_vector.o ui/image.o ui/view.o opengl/renderer.o)): src/ui/pixel_rows.h
$(foreach dir,$(BUILD_DIR) $(MINGW_AMD64_BUILD_DIR) $(MINGW_I686_BUILD_DIR),$(addprefix $(dir)/,core/compact.o core/compact_vector.o)): src/core/compact_vector.h
