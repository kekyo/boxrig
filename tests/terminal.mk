.PHONY: measure-checkpoint-pty
measure-checkpoint-pty: $(BUILD_DIR)/tests/checkpoint_pty
	$<

$(BUILD_DIR)/tests/checkpoint_pty: tests/performance/checkpoint_pty.c $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(POSIX_CPPFLAGS) -std=c99 $(WARNINGS) $< $(LIBRARY) -lutil -o $@

TEST_BINARY := $(BUILD_DIR)/tests/test_terminal

PARSER_TEST_BINARY := $(BUILD_DIR)/tests/test_parser
GRAPHICS_TEST_BINARY := $(BUILD_DIR)/tests/test_graphics
SCREEN_TEST_BINARY := $(BUILD_DIR)/tests/test_screen

TEXT_LAYOUT_TEST_BINARY := $(BUILD_DIR)/tests/test_text_layout
SEARCH_TRANSFORM_PROTOTYPE_TEST_BINARY := $(BUILD_DIR)/tests/test_search_transform_prototype

UTF8_TEST_BINARY := $(BUILD_DIR)/tests/test_utf8

.PHONY: test-checkpoint

test: test-checkpoint
CHECKPOINT_TESTS := $(addprefix $(BUILD_DIR)/tests/,test_checkpoint test_checkpoint_screen test_checkpoint_graphics)
test-checkpoint: $(CHECKPOINT_TESTS)
	@set -e; for suite in $^; do ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $$suite; done

$(CHECKPOINT_TESTS): $(BUILD_DIR)/tests/%: tests/%.c $(CORE_HEADERS) $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) $(SANITIZERS) -o $@

.PHONY: test-last-printed-storage
test: test-last-printed-storage
test-last-printed-storage: $(BUILD_DIR)/tests/test_last_printed_storage
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_last_printed_storage: tests/test_last_printed_storage.c $(CORE_HEADERS) $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) $(SANITIZERS) -Wl,--wrap=malloc -Wl,--wrap=realloc -o $@

.PHONY: test-screen-row-move
test: test-screen-row-move
test-screen-row-move: $(BUILD_DIR)/tests/test_screen_row_move
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_screen_row_move: tests/test_screen_row_move.c $(CORE_HEADERS) $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) $(SANITIZERS) -Wl,--wrap=free -o $@

.PHONY: test-history-transfer

test: test-history-transfer
test-history-transfer: $(BUILD_DIR)/tests/test_history_transfer
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_history_transfer: tests/test_history_transfer.c $(CORE_HEADERS) $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) $(SANITIZERS) -Wl,--wrap=malloc -Wl,--wrap=calloc -Wl,--wrap=realloc -o $@

.PHONY: test-resize-history
test: test-resize-history
test-resize-history: $(BUILD_DIR)/tests/test_resize_history
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_resize_history: tests/test_resize_history.c $(CORE_HEADERS) $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) $(SANITIZERS) -Wl,--wrap=malloc -Wl,--wrap=calloc -Wl,--wrap=realloc -o $@

$(BUILD_DIR)/tests/measure_resize_history: tests/performance/resize_history.c $(CORE_HEADERS) $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) $(SANITIZERS) -o $@

$(BUILD_DIR)/tests/measure_scrollback_compression: tests/performance/scrollback_compression.c $(CORE_HEADERS) $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(LIBRARY) -o $@

.PHONY: test-scrollback-compression
test: test-scrollback-compression
test-scrollback-compression: $(BUILD_DIR)/tests/test_scrollback_compression
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_scrollback_compression: tests/test_scrollback_compression.c $(CORE_HEADERS) $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) $(SANITIZERS) -Wl,--wrap=malloc,--wrap=calloc,--wrap=realloc,--wrap=free,--wrap=inflate,--wrap=compress2 -o $@

.PHONY: test-cell-text-storage
test: test-cell-text-storage
test-cell-text-storage: $(BUILD_DIR)/tests/test_cell_text_storage
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_cell_text_storage: tests/test_cell_text_storage.c $(CORE_HEADERS) $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) $(SANITIZERS) -Wl,--wrap=malloc -Wl,--wrap=realloc -o $@

$(TEST_BINARY): tests/test_terminal.c $(CORE_SOURCES) $(CORE_HEADERS) $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_terminal.c $(CORE_SOURCES) $(LIBRARY) $(SANITIZERS) -o $@

$(PARSER_TEST_BINARY): tests/test_parser.c src/core/parser.c src/core/parser.h $(BUILD_DIR)/core/printable_vector.o tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_parser.c src/core/parser.c $(BUILD_DIR)/core/printable_vector.o $(SANITIZERS) -o $@

$(GRAPHICS_TEST_BINARY): tests/test_graphics.c $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) $(SANITIZERS) -o $@

$(SCREEN_TEST_BINARY): tests/test_screen.c src/core/screen.c src/core/history.c src/core/text.c src/core/regex.c src/core/unicode.c src/core/utf8.c $(UTF8PROC_SOURCE) $(CORE_HEADERS) $(ZLIB_OBJECTS) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_screen.c src/core/screen.c src/core/history.c src/core/text.c src/core/regex.c src/core/unicode.c src/core/utf8.c $(UTF8PROC_SOURCE) $(ZLIB_OBJECTS) $(SANITIZERS) -o $@

$(TEXT_LAYOUT_TEST_BINARY): tests/test_text_layout.c $(UI_LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_text_layout.c $(UI_LIBRARY) $(SANITIZERS) -o $@

$(SEARCH_TRANSFORM_PROTOTYPE_TEST_BINARY): \
		tests/test_search_transform_prototype.c \
		tests/search_transform_prototype.c \
		tests/search_transform_prototype.h $(UTF8PROC_OBJECT) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/test_search_transform_prototype.c \
		tests/search_transform_prototype.c $(UTF8PROC_OBJECT) \
		$(SANITIZERS) -o $@

$(UTF8_TEST_BINARY): tests/test_utf8.c src/ui/utf8.c src/ui/utf8.h tests/terminal.mk $(TEST_CONFIG_FILES) | \
		$(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) -Isrc/ui $(CFLAGS) \
		$(PROJECT_CFLAGS) $(SANITIZERS) tests/test_utf8.c src/ui/utf8.c \
		$(SANITIZERS) -o $@

TERMINFO_TEST_BINARY := $(BUILD_DIR)/tests/test_terminfo

$(TERMINFO_TEST_BINARY): tests/test_terminfo.c $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) $(SANITIZERS) -o $@

.PHONY: test-regex
test: test-regex
test-regex: $(BUILD_DIR)/tests/test_regex $(BUILD_DIR)/tests/test_regex_captures $(BUILD_DIR)/boxrig-regex
	$(BUILD_DIR)/tests/test_regex
	$(BUILD_DIR)/tests/test_regex_captures
	sh tests/check_regex_cli.sh $(BUILD_DIR)/boxrig-regex $(BUILD_DIR)/tests/regex-cli

$(BUILD_DIR)/tests/test_regex: tests/test_regex.c $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(LIBRARY) -lm -o $@

$(BUILD_DIR)/tests/test_regex_captures: tests/test_regex_captures.c $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(LIBRARY) -lm -o $@

.PHONY: test-regex-win32
test: test-regex-win32
test-regex-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_regex.exe $(MINGW_I686_BUILD_DIR)/tests/test_regex.exe $(MINGW_AMD64_BUILD_DIR)/tests/test_regex_captures.exe $(MINGW_I686_BUILD_DIR)/tests/test_regex_captures.exe
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_regex.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_regex.exe)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_regex_captures.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_regex_captures.exe)

$(MINGW_AMD64_BUILD_DIR)/tests/test_regex.exe: tests/test_regex.c $(MINGW_AMD64_LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_LIBRARY) -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_regex.exe: tests/test_regex.c $(MINGW_I686_LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_LIBRARY) -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_regex_captures.exe: tests/test_regex_captures.c $(MINGW_AMD64_LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_LIBRARY) -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_regex_captures.exe: tests/test_regex_captures.c $(MINGW_I686_LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_LIBRARY) -o $@

.PHONY: test-screen-row-rotation
test: test-screen-row-rotation
test-screen-row-rotation: $(BUILD_DIR)/tests/test_screen_row_rotation
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_screen_row_rotation: tests/test_screen_row_rotation.c $(CORE_HEADERS) $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) $(SANITIZERS) -Wl,--wrap=calloc -Wl,--wrap=memmove -Wl,--wrap=boxrig_screen_view_cell -o $@

.PHONY: test-checkpoint-builds
test-checkpoint-builds: $(LIBRARY) | $(BUILD_DIR)/tests
	+$(MAKE) BUILD_DIR="$(BUILD_DIR)/checkpoint-log" CPPFLAGS="-DBOXRIG_FEATURE_EXTENDED_VT=0" core
	$(CC) $(PUBLIC_CPPFLAGS) $(PROJECT_CFLAGS) tests/test_checkpoint_build.c $(LIBRARY) -lm -o $(BUILD_DIR)/tests/checkpoint-full
	$(CC) $(PUBLIC_CPPFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_FEATURE_EXTENDED_VT=0 tests/test_checkpoint_build.c $(BUILD_DIR)/checkpoint-log/libboxrig.a -lm -o $(BUILD_DIR)/checkpoint-log/checkpoint-log
	$(BUILD_DIR)/tests/checkpoint-full write $(BUILD_DIR)/checkpoint-log/full.cp
	$(BUILD_DIR)/checkpoint-log/checkpoint-log reject $(BUILD_DIR)/checkpoint-log/full.cp
	$(BUILD_DIR)/checkpoint-log/checkpoint-log write $(BUILD_DIR)/checkpoint-log/log.cp
	$(BUILD_DIR)/checkpoint-log/checkpoint-log read $(BUILD_DIR)/checkpoint-log/log.cp
	$(BUILD_DIR)/tests/checkpoint-full reject $(BUILD_DIR)/checkpoint-log/log.cp
test: test-checkpoint-builds

.PHONY: test-hyperlink-ranges
test: test-hyperlink-ranges
test-hyperlink-ranges: $(BUILD_DIR)/tests/test_hyperlink_ranges
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $<

$(BUILD_DIR)/tests/test_hyperlink_ranges: tests/test_hyperlink_ranges.c $(CORE_HEADERS) $(LIBRARY) tests/terminal.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) $(SANITIZERS) -o $@
