.PHONY: verify-native-core-archive verify-amd64-core-archive verify-i686-core-archive

CORE_SOURCES := $(wildcard src/core/*.c)
ifneq ($(filter BOXRIG_FEATURE_TEXT_RECOGNIZER=0,$(BOXRIG_FEATURE_SETTINGS)),)
CORE_SOURCES := $(filter-out src/core/recognizer.c,$(CORE_SOURCES))
endif
ifneq ($(filter BOXRIG_FEATURE_KITTY_GRAPHICS=0,$(BOXRIG_FEATURE_SETTINGS)),)
CORE_SOURCES := $(filter-out src/core/graphics.c src/core/graphics_protocol.c src/core/graphics_base64%.c,$(CORE_SOURCES))
endif
ifneq ($(filter BOXRIG_FEATURE_CHECKPOINT=0,$(BOXRIG_FEATURE_SETTINGS)),)
CORE_SOURCES := $(filter-out src/core/checkpoint%.c,$(CORE_SOURCES))
endif
ifneq ($(filter BOXRIG_FEATURE_COMPACT_CELLS=1,$(BOXRIG_FEATURE_SETTINGS)),)
CORE_SOURCES := $(addprefix src/core/,compact.c compact_vector.c codec.c encoding.c io.c log_controls.c parser.c printable_vector.c utf8.c)
else
CORE_SOURCES := $(filter-out src/core/compact.c src/core/compact_vector.c,$(CORE_SOURCES))
endif
CORE_OBJECTS := $(patsubst src/core/%.c,$(BUILD_DIR)/core/%.o,$(CORE_SOURCES))

UTF8PROC_SOURCE := deps/utf8proc/utf8proc.c
UTF8PROC_OBJECT := $(if $(filter BOXRIG_FEATURE_COMPACT_CELLS=0,$(BOXRIG_FEATURE_SETTINGS)),$(BUILD_DIR)/core/utf8proc.o)
ZLIB_SOURCES := deps/zlib/adler32.c deps/zlib/compress.c deps/zlib/crc32.c \
	deps/zlib/deflate.c deps/zlib/infback.c deps/zlib/inffast.c \
	deps/zlib/inflate.c deps/zlib/inftrees.c deps/zlib/trees.c \
	deps/zlib/uncompr.c deps/zlib/zutil.c
LIBPNG_SOURCES := deps/libpng/png.c deps/libpng/pngerror.c \
	deps/libpng/pngget.c deps/libpng/pngmem.c deps/libpng/pngpread.c \
	deps/libpng/pngread.c deps/libpng/pngrio.c deps/libpng/pngrtran.c \
	deps/libpng/pngrutil.c deps/libpng/pngset.c deps/libpng/pngtrans.c \
	deps/libpng/pngwio.c deps/libpng/pngwrite.c deps/libpng/pngwtran.c \
	deps/libpng/pngwutil.c
# libpng selects NEON from target compiler macros; the ARM sources use the same
# guards, so they must accompany the generic decoder even in cross builds.
LIBPNG_SOURCES += deps/libpng/arm/arm_init.c \
	deps/libpng/arm/filter_neon_intrinsics.c deps/libpng/arm/palette_neon_intrinsics.c
ifneq ($(filter BOXRIG_FEATURE_KITTY_GRAPHICS=0,$(BOXRIG_FEATURE_SETTINGS)),)
LIBPNG_SOURCES :=
ifeq ($(filter BOXRIG_FEATURE_HISTORY_DEFLATE=1 BOXRIG_FEATURE_CHECKPOINT=1,$(BOXRIG_FEATURE_SETTINGS)),)
ZLIB_SOURCES :=
endif
endif
ZLIB_OBJECTS := $(patsubst deps/zlib/%.c,$(BUILD_DIR)/deps/zlib/%.o,$(ZLIB_SOURCES))
LIBPNG_OBJECTS := $(patsubst deps/libpng/%.c,$(BUILD_DIR)/deps/libpng/%.o,$(LIBPNG_SOURCES))
CORE_PUBLIC_HEADERS := include/boxrig/config.h include/boxrig/terminal.h include/boxrig/regex.h include/boxrig/status.h
CORE_SDK_HEADERS = $(filter-out include/boxrig/config.h,$(CORE_PUBLIC_HEADERS)) $(SDK_CONFIG)
CORE_HEADERS := src/core/log_controls.h src/core/checkpoint_internal.h src/core/codec.h $(CORE_PUBLIC_HEADERS) src/core/dcs.h src/core/graphics.h src/core/parser.h src/core/regex.h src/core/terminal_internal.h src/core/unicode.h
LIBRARY := $(BUILD_DIR)/libboxrig.a

MINGW_AMD64_CORE_OBJECTS := $(patsubst src/core/%.c,$(MINGW_AMD64_BUILD_DIR)/core/%.o,$(CORE_SOURCES))
MINGW_I686_CORE_OBJECTS := $(patsubst src/core/%.c,$(MINGW_I686_BUILD_DIR)/core/%.o,$(CORE_SOURCES))

MINGW_AMD64_UTF8PROC_OBJECT := $(if $(filter BOXRIG_FEATURE_COMPACT_CELLS=0,$(BOXRIG_FEATURE_SETTINGS)),$(MINGW_AMD64_BUILD_DIR)/core/utf8proc.o)
MINGW_I686_UTF8PROC_OBJECT := $(if $(filter BOXRIG_FEATURE_COMPACT_CELLS=0,$(BOXRIG_FEATURE_SETTINGS)),$(MINGW_I686_BUILD_DIR)/core/utf8proc.o)
MINGW_AMD64_ZLIB_OBJECTS := $(patsubst deps/zlib/%.c,$(MINGW_AMD64_BUILD_DIR)/deps/zlib/%.o,$(ZLIB_SOURCES))
MINGW_I686_ZLIB_OBJECTS := $(patsubst deps/zlib/%.c,$(MINGW_I686_BUILD_DIR)/deps/zlib/%.o,$(ZLIB_SOURCES))
MINGW_AMD64_LIBPNG_OBJECTS := $(patsubst deps/libpng/%.c,$(MINGW_AMD64_BUILD_DIR)/deps/libpng/%.o,$(LIBPNG_SOURCES))
MINGW_I686_LIBPNG_OBJECTS := $(patsubst deps/libpng/%.c,$(MINGW_I686_BUILD_DIR)/deps/libpng/%.o,$(LIBPNG_SOURCES))
MINGW_AMD64_LIBRARY := $(MINGW_AMD64_BUILD_DIR)/libboxrig.a
MINGW_I686_LIBRARY := $(MINGW_I686_BUILD_DIR)/libboxrig.a

verify-native-core-archive: $(CORE_OBJECTS) $(UTF8PROC_OBJECT) $(LIBPNG_OBJECTS) $(ZLIB_OBJECTS)
	$(call verify_archive_members,$(LIBRARY),$(AR),$(CORE_OBJECTS) $(UTF8PROC_OBJECT) $(LIBPNG_OBJECTS) $(ZLIB_OBJECTS))

verify-amd64-core-archive: $(MINGW_AMD64_CORE_OBJECTS) $(MINGW_AMD64_UTF8PROC_OBJECT) $(MINGW_AMD64_LIBPNG_OBJECTS) $(MINGW_AMD64_ZLIB_OBJECTS)
	$(call verify_archive_members,$(MINGW_AMD64_LIBRARY),$(MINGW_AMD64_AR),$(MINGW_AMD64_CORE_OBJECTS) $(MINGW_AMD64_UTF8PROC_OBJECT) $(MINGW_AMD64_LIBPNG_OBJECTS) $(MINGW_AMD64_ZLIB_OBJECTS))

verify-i686-core-archive: $(MINGW_I686_CORE_OBJECTS) $(MINGW_I686_UTF8PROC_OBJECT) $(MINGW_I686_LIBPNG_OBJECTS) $(MINGW_I686_ZLIB_OBJECTS)
	$(call verify_archive_members,$(MINGW_I686_LIBRARY),$(MINGW_I686_AR),$(MINGW_I686_CORE_OBJECTS) $(MINGW_I686_UTF8PROC_OBJECT) $(MINGW_I686_LIBPNG_OBJECTS) $(MINGW_I686_ZLIB_OBJECTS))

$(LIBRARY): $(CORE_OBJECTS) $(UTF8PROC_OBJECT) $(LIBPNG_OBJECTS) $(ZLIB_OBJECTS) | $(BUILD_DIR) verify-native-core-archive
	$(RM) $@
	$(AR) rcs $@ $^

$(BUILD_DIR)/core/%.o: src/core/%.c src/core/rules.mk src/build-config.mk | $(BUILD_DIR)/core
	$(CC) $(CPPFLAGS) $(CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(UTF8PROC_OBJECT): $(UTF8PROC_SOURCE) deps/utf8proc/utf8proc.h src/core/rules.mk src/build-config.mk | $(BUILD_DIR)/core
	$(CC) $(CPPFLAGS) -Ideps/utf8proc -DUTF8PROC_STATIC $(CFLAGS) $(NATIVE_DEPENDENCY_CFLAGS) -std=c99 -c $< -o $@

$(BUILD_DIR)/deps/zlib/%.o: deps/zlib/%.c src/core/rules.mk src/build-config.mk | $(BUILD_DIR)/deps/zlib
	$(CC) $(CPPFLAGS) -Ideps/zlib $(CFLAGS) $(NATIVE_DEPENDENCY_CFLAGS) -std=c99 -c $< -o $@

$(BUILD_DIR)/deps/libpng/%.o: deps/libpng/%.c $(PNG_CONFIG) src/core/rules.mk src/build-config.mk | $(BUILD_DIR)/deps/libpng
	mkdir -p $(@D)
	$(CC) $(CPPFLAGS) $(DEPENDENCY_CPPFLAGS) $(CFLAGS) $(NATIVE_DEPENDENCY_CFLAGS) -std=c99 -c $< -o $@

$(UTF8PROC_OBJECT) $(LIBPNG_OBJECTS) $(ZLIB_OBJECTS): src/core/rules.mk

$(CORE_OBJECTS): $(CORE_HEADERS) $(if $(LIBPNG_SOURCES),$(PNG_CONFIG)) src/core/rules.mk

$(MINGW_AMD64_LIBRARY): $(MINGW_AMD64_CORE_OBJECTS) $(MINGW_AMD64_UTF8PROC_OBJECT) $(MINGW_AMD64_LIBPNG_OBJECTS) $(MINGW_AMD64_ZLIB_OBJECTS) | $(MINGW_AMD64_BUILD_DIR) verify-amd64-core-archive
	$(RM) $@
	$(MINGW_AMD64_AR) rcs $@ $^

$(MINGW_I686_LIBRARY): $(MINGW_I686_CORE_OBJECTS) $(MINGW_I686_UTF8PROC_OBJECT) $(MINGW_I686_LIBPNG_OBJECTS) $(MINGW_I686_ZLIB_OBJECTS) | $(MINGW_I686_BUILD_DIR) verify-i686-core-archive
	$(RM) $@
	$(MINGW_I686_AR) rcs $@ $^

$(MINGW_AMD64_BUILD_DIR)/core/%.o: src/core/%.c src/core/rules.mk src/build-config.mk | $(MINGW_AMD64_BUILD_DIR)/core
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(CORE_CPPFLAGS) $(MINGW_AMD64_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(MINGW_I686_BUILD_DIR)/core/%.o: src/core/%.c src/core/rules.mk src/build-config.mk | $(MINGW_I686_BUILD_DIR)/core
	$(MINGW_I686_CC) $(CPPFLAGS) $(CORE_CPPFLAGS) $(MINGW_I686_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -c $< -o $@

$(MINGW_AMD64_UTF8PROC_OBJECT): $(UTF8PROC_SOURCE) deps/utf8proc/utf8proc.h src/core/rules.mk src/build-config.mk | $(MINGW_AMD64_BUILD_DIR)/core
	$(MINGW_AMD64_CC) $(CPPFLAGS) -Ideps/utf8proc -DUTF8PROC_STATIC $(MINGW_AMD64_CORE_CPPFLAGS) $(CFLAGS) -std=c99 -c $< -o $@

$(MINGW_I686_UTF8PROC_OBJECT): $(UTF8PROC_SOURCE) deps/utf8proc/utf8proc.h src/core/rules.mk src/build-config.mk | $(MINGW_I686_BUILD_DIR)/core
	$(MINGW_I686_CC) $(CPPFLAGS) -Ideps/utf8proc -DUTF8PROC_STATIC $(MINGW_I686_CORE_CPPFLAGS) $(CFLAGS) -std=c99 -c $< -o $@

$(MINGW_AMD64_BUILD_DIR)/deps/zlib/%.o: deps/zlib/%.c src/core/rules.mk src/build-config.mk | $(MINGW_AMD64_BUILD_DIR)/deps/zlib
	$(MINGW_AMD64_CC) $(CPPFLAGS) -Ideps/zlib $(MINGW_AMD64_CORE_CPPFLAGS) $(CFLAGS) -std=c99 -c $< -o $@

$(MINGW_I686_BUILD_DIR)/deps/zlib/%.o: deps/zlib/%.c src/core/rules.mk src/build-config.mk | $(MINGW_I686_BUILD_DIR)/deps/zlib
	$(MINGW_I686_CC) $(CPPFLAGS) -Ideps/zlib $(MINGW_I686_CORE_CPPFLAGS) $(CFLAGS) -std=c99 -c $< -o $@

$(MINGW_AMD64_BUILD_DIR)/deps/libpng/%.o: deps/libpng/%.c $(PNG_CONFIG) src/core/rules.mk src/build-config.mk | $(MINGW_AMD64_BUILD_DIR)/deps/libpng
	mkdir -p $(@D)
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(DEPENDENCY_CPPFLAGS) $(MINGW_AMD64_CORE_CPPFLAGS) $(CFLAGS) -std=c99 -c $< -o $@

$(MINGW_I686_BUILD_DIR)/deps/libpng/%.o: deps/libpng/%.c $(PNG_CONFIG) src/core/rules.mk src/build-config.mk | $(MINGW_I686_BUILD_DIR)/deps/libpng
	mkdir -p $(@D)
	$(MINGW_I686_CC) $(CPPFLAGS) $(DEPENDENCY_CPPFLAGS) $(MINGW_I686_CORE_CPPFLAGS) $(CFLAGS) -std=c99 -c $< -o $@

$(MINGW_AMD64_UTF8PROC_OBJECT) $(MINGW_I686_UTF8PROC_OBJECT) \
$(MINGW_AMD64_ZLIB_OBJECTS) $(MINGW_I686_ZLIB_OBJECTS) \
$(MINGW_AMD64_LIBPNG_OBJECTS) $(MINGW_I686_LIBPNG_OBJECTS): src/core/rules.mk

$(MINGW_AMD64_CORE_OBJECTS) $(MINGW_I686_CORE_OBJECTS): \
	$(CORE_HEADERS) $(if $(LIBPNG_SOURCES),$(PNG_CONFIG)) src/core/rules.mk

$(PNG_CONFIG): deps/libpng/scripts/pnglibconf.h.prebuilt src/core/rules.mk | $(PNG_CONFIG_DIR)
	sed -e '/^#define PNG_FLOATING_ARITHMETIC_SUPPORTED$$/d' \
		-e '/^#define PNG_FLOATING_POINT_SUPPORTED$$/d' $< > $@
