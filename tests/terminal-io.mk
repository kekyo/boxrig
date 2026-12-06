.PHONY: test-encoding-hooks

.PHONY: test-terminal-newline test-terminal-newline-win32
test-terminal-newline: $(BUILD_DIR)/tests/test_terminal_newline $(BUILD_DIR)/examples/newline
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_terminal_newline
	$(BUILD_DIR)/examples/newline

$(BUILD_DIR)/tests/test_terminal_newline: tests/test_terminal_newline.c $(LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) -lm -o $@

test-terminal-newline-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_newline.exe $(MINGW_AMD64_BUILD_DIR)/tests/newline_example.exe $(MINGW_I686_BUILD_DIR)/tests/test_terminal_newline.exe $(MINGW_I686_BUILD_DIR)/tests/newline_example.exe
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_newline.exe)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/newline_example.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_terminal_newline.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/newline_example.exe)

test: test-terminal-newline-win32
test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_newline.exe $(MINGW_I686_BUILD_DIR)/tests/test_terminal_newline.exe

$(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_newline.exe: tests/test_terminal_newline.c $(MINGW_AMD64_LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_AMD64_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_AMD64_LIBRARY) -lm -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/newline_example.exe: examples/core/newline.c $(MINGW_AMD64_LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_AMD64_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_AMD64_LIBRARY) -lm -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_terminal_newline.exe: tests/test_terminal_newline.c $(MINGW_I686_LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_I686_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_I686_LIBRARY) -lm -o $@

$(MINGW_I686_BUILD_DIR)/tests/newline_example.exe: examples/core/newline.c $(MINGW_I686_LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_I686_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_I686_LIBRARY) -lm -o $@

.PHONY: test-terminal-key-mapping test-terminal-key-mapping-win32
test-terminal-key-mapping: $(BUILD_DIR)/tests/test_terminal_key_mapping $(BUILD_DIR)/examples/key_mapping
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_terminal_key_mapping
	$(BUILD_DIR)/examples/key_mapping

$(BUILD_DIR)/tests/test_terminal_key_mapping: tests/test_terminal_key_mapping.c $(LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) -lm -o $@

test-terminal-key-mapping-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_key_mapping.exe $(MINGW_AMD64_BUILD_DIR)/tests/key_mapping_example.exe $(MINGW_I686_BUILD_DIR)/tests/test_terminal_key_mapping.exe $(MINGW_I686_BUILD_DIR)/tests/key_mapping_example.exe
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_key_mapping.exe)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/key_mapping_example.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_terminal_key_mapping.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/key_mapping_example.exe)

test: test-terminal-key-mapping-win32
test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_key_mapping.exe $(MINGW_I686_BUILD_DIR)/tests/test_terminal_key_mapping.exe

$(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_key_mapping.exe: tests/test_terminal_key_mapping.c $(MINGW_AMD64_LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_AMD64_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_AMD64_LIBRARY) -lm -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/key_mapping_example.exe: examples/core/key_mapping.c $(MINGW_AMD64_LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_AMD64_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_AMD64_LIBRARY) -lm -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_terminal_key_mapping.exe: tests/test_terminal_key_mapping.c $(MINGW_I686_LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_I686_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_I686_LIBRARY) -lm -o $@

$(MINGW_I686_BUILD_DIR)/tests/key_mapping_example.exe: examples/core/key_mapping.c $(MINGW_I686_LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_I686_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_I686_LIBRARY) -lm -o $@

.PHONY: test-terminal-codec test-terminal-codec-frontends test-terminal-codec-win32
test-terminal-codec: $(BUILD_DIR)/tests/test_terminal_codec $(BUILD_DIR)/tests/test_session_codec $(BUILD_DIR)/tests/test_input_text_chunk $(BUILD_DIR)/examples/encoding
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_terminal_codec
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_session_codec
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_input_text_chunk
	$(BUILD_DIR)/examples/encoding

$(BUILD_DIR)/tests/test_terminal_codec: tests/test_terminal_codec.c $(LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) -lm -o $@

$(BUILD_DIR)/tests/test_session_codec: tests/test_session_codec.c $(SESSION_LIBRARY) $(LIBRARY) $(CORE_HEADERS) include/boxrig/session.h tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(SESSION_LIBRARY) $(LIBRARY) -lm -o $@

$(BUILD_DIR)/tests/test_input_text_chunk: tests/test_input_text_chunk.c $(UI_LIBRARY) include/boxrig/ui/input_text.h tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) -o $@

test-terminal-codec-frontends: $(BUILD_DIR)/tests/test_gtk3_codec $(BUILD_DIR)/tests/test_gtk4_codec
	xvfb-run -a env GDK_BACKEND=x11 GSK_RENDERER=cairo NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk3_codec
	xvfb-run -a env GDK_BACKEND=x11 GSK_RENDERER=cairo NO_AT_BRIDGE=1 ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_gtk4_codec

$(BUILD_DIR)/tests/test_gtk3_codec: tests/gtk/test_widget_codec.c $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_HEADERS) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK3_CPPFLAGS) $(CFLAGS) $(GTK3_PROJECT_CFLAGS) $(SANITIZERS) -DBOXRIG_TEST_GTK3 -Wl,--wrap=gtk_im_multicontext_new,--wrap=gtk_im_context_filter_keypress $< $(GTK3_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK3_LIBS) -lm -o $@

$(BUILD_DIR)/tests/test_gtk4_codec: tests/gtk/test_widget_codec.c $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_HEADERS) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK4_CPPFLAGS) $(CFLAGS) $(GTK4_PROJECT_CFLAGS) $(SANITIZERS) -Wl,--wrap=gtk_im_multicontext_new,--wrap=gtk_event_controller_key_new,--wrap=gtk_event_controller_focus_new $< $(GTK4_LIBRARY) $(UI_LIBRARY) $(LIBRARY) $(GTK4_LIBS) -lm -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_codec.exe: tests/test_terminal_codec.c $(MINGW_AMD64_LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_AMD64_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_AMD64_LIBRARY) -lm -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_session_codec.exe: tests/test_session_codec.c $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_LIBRARY) $(CORE_HEADERS) include/boxrig/session.h tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_AMD64_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_LIBRARY) -lm -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/encoding_example.exe: examples/core/encoding.c $(MINGW_AMD64_LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_AMD64_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_AMD64_LIBRARY) -lm -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_terminal_codec.exe: tests/test_terminal_codec.c $(MINGW_I686_LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_I686_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_I686_LIBRARY) -lm -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_session_codec.exe: tests/test_session_codec.c $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_LIBRARY) $(CORE_HEADERS) include/boxrig/session.h tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_I686_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_LIBRARY) -lm -o $@

$(MINGW_I686_BUILD_DIR)/tests/encoding_example.exe: examples/core/encoding.c $(MINGW_I686_LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_I686_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_I686_LIBRARY) -lm -o $@

test-terminal-codec-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_codec.exe $(MINGW_AMD64_BUILD_DIR)/tests/test_session_codec.exe $(MINGW_AMD64_BUILD_DIR)/tests/encoding_example.exe $(MINGW_I686_BUILD_DIR)/tests/test_terminal_codec.exe $(MINGW_I686_BUILD_DIR)/tests/test_session_codec.exe $(MINGW_I686_BUILD_DIR)/tests/encoding_example.exe
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_codec.exe)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_session_codec.exe)
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/encoding_example.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_terminal_codec.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_session_codec.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/encoding_example.exe)

test: test-terminal-codec-frontends test-terminal-codec-win32
test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_codec.exe $(MINGW_AMD64_BUILD_DIR)/tests/test_session_codec.exe $(MINGW_AMD64_BUILD_DIR)/tests/encoding_example.exe $(MINGW_I686_BUILD_DIR)/tests/test_terminal_codec.exe $(MINGW_I686_BUILD_DIR)/tests/test_session_codec.exe $(MINGW_I686_BUILD_DIR)/tests/encoding_example.exe

.PHONY: test-terminal-io-integration
test: test-terminal-io-integration

test-terminal-io-integration: $(BUILD_DIR)/tests/test_terminal_io_work $(BUILD_DIR)/tests/test_terminal_io_views
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_terminal_io_work
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 $(BUILD_DIR)/tests/test_terminal_io_views

$(BUILD_DIR)/tests/test_terminal_io_work: tests/test_terminal_io_work.c $(LIBRARY) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) -lm -Wl,--wrap=boxrig_unicode_encode -o $@

$(BUILD_DIR)/tests/test_terminal_io_views: tests/test_terminal_io_views.c $(UI_LIBRARY) $(LIBRARY) $(UI_HEADERS) $(CORE_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(UI_LIBRARY) $(LIBRARY) -lm -o $@

test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_io_views.exe

$(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_io_views.exe: tests/test_terminal_io_views.c $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) $(CORE_HEADERS) $(UI_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(MINGW_AMD64_CORE_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) -static-libgcc $< $(MINGW_AMD64_UI_LIBRARY) $(MINGW_AMD64_LIBRARY) -lm -o $@

test-p2-win32: $(MINGW_I686_BUILD_DIR)/tests/test_terminal_io_views.exe

.PHONY: test-input-config
test: test-input-config
test-input-config: $(BUILD_DIR)/tests/test_terminal_input_config
	$(BUILD_DIR)/tests/test_terminal_input_config

$(BUILD_DIR)/tests/test_terminal_input_config: tests/test_terminal_input_config.c $(LIBRARY) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(LIBRARY) -Wl,--wrap=malloc -o $@

.PHONY: test-input-config-win32
test: test-input-config-win32
test-input-config-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_input_config.exe $(MINGW_I686_BUILD_DIR)/tests/test_terminal_input_config.exe
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_input_config.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_terminal_input_config.exe)

$(MINGW_AMD64_BUILD_DIR)/tests/test_terminal_input_config.exe: tests/test_terminal_input_config.c $(MINGW_AMD64_LIBRARY) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_LIBRARY) -Wl,--wrap=malloc -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_terminal_input_config.exe: tests/test_terminal_input_config.c $(MINGW_I686_LIBRARY) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_LIBRARY) -Wl,--wrap=malloc -o $@

test: test-encoding-hooks

.PHONY: test-elder-terms-encoding
ELDER_TERMS_DIR ?= ../elder-terms
ELDER_SDK_DIR := $(abspath $(BUILD_DIR)/elder-terms-sdk)
ELDER_CODEC_DIR = $(ELDER_TERMS_DIR)/elder-terms-terminal/src/terminal-sessions
test-elder-terms-encoding: $(BUILD_DIR)/tests/test_elder_terms_encoding
	$<
$(BUILD_DIR)/tests/test_elder_terms_encoding: tests/test_elder_terms_encoding.cpp $(ELDER_CODEC_DIR)/terminal-text-stream.cpp $(ELDER_CODEC_DIR)/terminal-text-stream.h $(LIBRARY) $(CORE_SDK_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	+$(MAKE) install-core PREFIX=/usr DESTDIR="$(ELDER_SDK_DIR)"
	$(CXX) $(CXXFLAGS) -std=c++20 $(WARNINGS) -I$(ELDER_SDK_DIR)/usr/include -I$(ELDER_CODEC_DIR) $< $(ELDER_CODEC_DIR)/terminal-text-stream.cpp $(ELDER_SDK_DIR)/usr/lib/libboxrig.a -lm -o $@

test-encoding-hooks: $(BUILD_DIR)/tests/test_encoding_hooks
	$<
$(BUILD_DIR)/tests/test_encoding_hooks: tests/test_encoding_hooks.c $(LIBRARY) $(CORE_PUBLIC_HEADERS) tests/terminal-io.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(LIBRARY) -lm -o $@
