SESSION_TEST_BINARY := $(BUILD_DIR)/tests/test_session
POSIX_SESSION_TEST_BINARY := $(BUILD_DIR)/tests/test_posix_session
POSIX_EXAMPLE_COMMON_TEST_BINARY := \
	$(BUILD_DIR)/tests/test_posix_example_common

PTY_TEST_BINARY := $(BUILD_DIR)/tests/test_posix_pty
PTY_HELPER_BINARY := $(BUILD_DIR)/tests/pty_helper

MINGW_AMD64_SESSION_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_session.exe
MINGW_I686_SESSION_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_win32_session.exe
MINGW_AMD64_PTY_TEST := $(MINGW_AMD64_BUILD_DIR)/tests/test_win32_pty.exe
MINGW_I686_PTY_TEST := $(MINGW_I686_BUILD_DIR)/tests/test_win32_pty.exe
MINGW_AMD64_PTY_HELPER := $(MINGW_AMD64_BUILD_DIR)/tests/pty_helper.exe
MINGW_I686_PTY_HELPER := $(MINGW_I686_BUILD_DIR)/tests/pty_helper.exe

.PHONY: test-pty-handoff

test: test-pty-handoff
test-pty-handoff: $(BUILD_DIR)/examples/pty_handoff
	sh tests/check_pty_handoff.sh $<

$(SESSION_TEST_BINARY): tests/test_session.c $(SESSION_LIBRARY) $(LIBRARY) tests/session.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/test_session.c $(SESSION_LIBRARY) $(LIBRARY) $(SANITIZERS) -o $@

$(POSIX_SESSION_TEST_BINARY): tests/test_posix_session.c $(POSIX_LIBRARY) \
		$(SESSION_LIBRARY) $(LIBRARY) tests/session.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) $< $(POSIX_LIBRARY) \
		$(SESSION_LIBRARY) $(LIBRARY) -lutil $(SANITIZERS) -o $@

$(POSIX_EXAMPLE_COMMON_TEST_BINARY): tests/test_posix_example_common.c \
		examples/boxrig_term/common/posix_application.c \
		examples/boxrig_term/common/posix_application.h $(POSIX_LIBRARY) \
		$(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/session.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) \
		-Iexamples/boxrig_term/common $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/test_posix_example_common.c \
		examples/boxrig_term/common/posix_application.c $(POSIX_LIBRARY) \
		$(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) -lutil $(SANITIZERS) -o $@

.PHONY: test-example-environment
test: test-example-environment
test-example-environment: $(EXAMPLE_BINARY) $(GTK3_EXAMPLE_BINARY) $(GTK4_EXAMPLE_BINARY) $(WAYLAND_EXAMPLE_BINARY)
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GTK_IM_MODULE=gtk-im-context-simple NO_AT_BRIDGE=1 GSK_RENDERER=cairo BOXRIG_TEST_SAMPLE_BINARY=$(EXAMPLE_BINARY) BOXRIG_TEST_SAMPLE_RENDERER=x11 tests/test_example_environment.sh
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GTK_IM_MODULE=gtk-im-context-simple NO_AT_BRIDGE=1 BOXRIG_TEST_SAMPLE_BINARY=$(GTK3_EXAMPLE_BINARY) BOXRIG_TEST_SAMPLE_RENDERER=cairo tests/test_example_environment.sh
	$(XVFB_RUN) -a env GDK_BACKEND=x11 GTK_IM_MODULE=gtk-im-context-simple NO_AT_BRIDGE=1 GSK_RENDERER=cairo BOXRIG_TEST_SAMPLE_BINARY=$(GTK4_EXAMPLE_BINARY) BOXRIG_TEST_SAMPLE_RENDERER=cairo tests/test_example_environment.sh
	env BOXRIG_TEST_SAMPLE_BINARY=$(WAYLAND_EXAMPLE_BINARY) BOXRIG_TEST_SAMPLE_RENDERER=wayland $(WAYLAND_WESTON_TEST_RUNNER) $(WESTON) tests/test_example_environment.sh

.PHONY: test-tty-erase
test: test-tty-erase
test-tty-erase: $(BUILD_DIR)/tests/test_posix_tty_erase
	$(BUILD_DIR)/tests/test_posix_tty_erase

$(BUILD_DIR)/tests/test_posix_tty_erase: tests/test_posix_tty_erase.c \
		examples/boxrig_term/common/posix_application.c \
		examples/boxrig_term/common/posix_application.h $(POSIX_LIBRARY) \
		$(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) tests/session.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) \
		-Iexamples/boxrig_term/common $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) $< examples/boxrig_term/common/posix_application.c \
		$(POSIX_LIBRARY) $(SESSION_LIBRARY) $(UI_LIBRARY) $(LIBRARY) \
		-lutil $(SANITIZERS) -o $@

$(MINGW_AMD64_SESSION_TEST): tests/win32/test_win32_session.c \
		$(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_SESSION_LIBRARY) \
		$(MINGW_AMD64_LIBRARY) \
		 tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_AMD64_WIN32_LIBRARY) \
		$(MINGW_AMD64_SESSION_LIBRARY) $(MINGW_AMD64_LIBRARY) \
		-municode -o $@

$(MINGW_I686_SESSION_TEST): tests/win32/test_win32_session.c \
		$(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_SESSION_LIBRARY) \
		$(MINGW_I686_LIBRARY) \
		 tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) \
		$(CFLAGS) $(PROJECT_CFLAGS) $< $(MINGW_I686_WIN32_LIBRARY) \
		$(MINGW_I686_SESSION_LIBRARY) $(MINGW_I686_LIBRARY) \
		-municode -o $@

$(MINGW_AMD64_PTY_TEST): tests/win32/test_win32_pty.c $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_LIBRARY) tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_win32_pty.c $(MINGW_AMD64_WIN32_LIBRARY) $(MINGW_AMD64_LIBRARY) -municode -o $@

$(MINGW_I686_PTY_TEST): tests/win32/test_win32_pty.c $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_LIBRARY) tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) tests/win32/test_win32_pty.c $(MINGW_I686_WIN32_LIBRARY) $(MINGW_I686_LIBRARY) -municode -o $@

$(MINGW_AMD64_PTY_HELPER): tests/win32/pty_helper.c \
		$(FRONTEND_SAMPLE_SCENARIO_SOURCE) \
		$(FRONTEND_SAMPLE_SCENARIO_HEADER) tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) tests/win32/pty_helper.c \
		$(FRONTEND_SAMPLE_SCENARIO_SOURCE) -o $@

$(MINGW_I686_PTY_HELPER): tests/win32/pty_helper.c \
		$(FRONTEND_SAMPLE_SCENARIO_SOURCE) \
		$(FRONTEND_SAMPLE_SCENARIO_HEADER) tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(CPPFLAGS) $(MINGW_TERM_CPPFLAGS) $(CFLAGS) \
		$(PROJECT_CFLAGS) tests/win32/pty_helper.c \
		$(FRONTEND_SAMPLE_SCENARIO_SOURCE) -o $@

$(PTY_TEST_BINARY): tests/x11/test_posix_pty.c $(POSIX_LIBRARY) $(LIBRARY) tests/session.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PROJECT_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $(SANITIZERS) tests/x11/test_posix_pty.c $(POSIX_LIBRARY) $(LIBRARY) -lutil $(SANITIZERS) -o $@

$(PTY_HELPER_BINARY): tests/x11/pty_helper.c \
		$(FRONTEND_SAMPLE_SCENARIO_SOURCE) \
		$(FRONTEND_SAMPLE_SCENARIO_HEADER) tests/session.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) \
		$(SANITIZERS) tests/x11/pty_helper.c \
		$(FRONTEND_SAMPLE_SCENARIO_SOURCE) $(SANITIZERS) -o $@

# The same private ABI is compiled at the basic Win32 floor; consumers need
# neither newer SDK declarations nor statically imported ConPTY functions.
PTY_RUNTIME_TEST_DEFINES := -mnop-fun-dllimport \
	-DCreatePipe=boxrig_test_CreatePipe -DCloseHandle=boxrig_test_CloseHandle \
	-DGetProcAddress=boxrig_test_GetProcAddress \
	-DUpdateProcThreadAttribute=boxrig_test_UpdateProcThreadAttribute \
	-DCreateProcessW=boxrig_test_CreateProcessW

$(MINGW_AMD64_BUILD_DIR)/tests/pty_runtime_impl.o: src/win32/pty.c src/win32/conpty_api.h include/boxrig/win32/pty.h tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(PUBLIC_CPPFLAGS) $(MINGW_UI_CPPFLAGS) $(PROJECT_CFLAGS) $(PTY_RUNTIME_TEST_DEFINES) -c $< -o $@

$(MINGW_I686_BUILD_DIR)/tests/pty_runtime_impl.o: src/win32/pty.c src/win32/conpty_api.h include/boxrig/win32/pty.h tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(PUBLIC_CPPFLAGS) $(MINGW_UI_CPPFLAGS) $(PROJECT_CFLAGS) $(PTY_RUNTIME_TEST_DEFINES) -c $< -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/conpty_runtime_impl.o: src/win32/conpty_runtime.c src/win32/conpty_api.h include/boxrig/win32/pty.h tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(PUBLIC_CPPFLAGS) $(MINGW_UI_CPPFLAGS) $(PROJECT_CFLAGS) -mnop-fun-dllimport -DGetProcAddress=boxrig_test_GetProcAddress -c $< -o $@

$(MINGW_I686_BUILD_DIR)/tests/conpty_runtime_impl.o: src/win32/conpty_runtime.c src/win32/conpty_api.h include/boxrig/win32/pty.h tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(PUBLIC_CPPFLAGS) $(MINGW_UI_CPPFLAGS) $(PROJECT_CFLAGS) -mnop-fun-dllimport -DGetProcAddress=boxrig_test_GetProcAddress -c $< -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/pty_runtime_fixture.dll: tests/win32/pty_runtime_fixture.c tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(MINGW_UI_CPPFLAGS) $(PROJECT_CFLAGS) -shared $< -Wl,--kill-at -o $@

$(MINGW_I686_BUILD_DIR)/tests/pty_runtime_fixture.dll: tests/win32/pty_runtime_fixture.c tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(MINGW_UI_CPPFLAGS) $(PROJECT_CFLAGS) -shared $< -Wl,--kill-at -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/pty_runtime_missing.dll: tests/win32/pty_runtime_fixture.c tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CC) $(MINGW_UI_CPPFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TEST_MISSING_EXPORT -shared $< -Wl,--kill-at -o $@

$(MINGW_I686_BUILD_DIR)/tests/pty_runtime_missing.dll: tests/win32/pty_runtime_fixture.c tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CC) $(MINGW_UI_CPPFLAGS) $(PROJECT_CFLAGS) -DBOXRIG_TEST_MISSING_EXPORT -shared $< -Wl,--kill-at -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_pty_runtime.exe: tests/win32/test_pty_runtime.c $(MINGW_AMD64_BUILD_DIR)/tests/pty_runtime_impl.o $(MINGW_AMD64_BUILD_DIR)/tests/conpty_runtime_impl.o tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests/pty_runtime_fixture.dll $(MINGW_AMD64_BUILD_DIR)/tests/pty_runtime_missing.dll
	$(MINGW_AMD64_CC) $(PUBLIC_CPPFLAGS) $(MINGW_UI_CPPFLAGS) $(PROJECT_CFLAGS) $(filter-out %.mk,$^) -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_pty_runtime.exe: tests/win32/test_pty_runtime.c $(MINGW_I686_BUILD_DIR)/tests/pty_runtime_impl.o $(MINGW_I686_BUILD_DIR)/tests/conpty_runtime_impl.o tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests/pty_runtime_fixture.dll $(MINGW_I686_BUILD_DIR)/tests/pty_runtime_missing.dll
	$(MINGW_I686_CC) $(PUBLIC_CPPFLAGS) $(MINGW_UI_CPPFLAGS) $(PROJECT_CFLAGS) $(filter-out %.mk,$^) -o $@

.PHONY: test-win32-pty-runtime
test-win32-pty-runtime: $(MINGW_AMD64_BUILD_DIR)/tests/test_pty_runtime.exe $(MINGW_I686_BUILD_DIR)/tests/test_pty_runtime.exe
	$(WINE_RUN) $(abspath $(MINGW_AMD64_BUILD_DIR)/tests/test_pty_runtime.exe)
	$(WINE_RUN) $(abspath $(MINGW_I686_BUILD_DIR)/tests/test_pty_runtime.exe)

test: test-win32-pty-runtime

$(MINGW_AMD64_BUILD_DIR)/tests/test_pty_spawn.exe: tests/win32/test_pty_spawn.cpp $(MINGW_AMD64_WIN32_LIBRARY) deps/cardio/include/cardio.h tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CXX) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Ideps/cardio/include $(CFLAGS) -std=c++20 $(WARNINGS) -static -municode $< $(MINGW_AMD64_WIN32_LIBRARY) -lversion -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_pty_spawn.exe: tests/win32/test_pty_spawn.cpp $(MINGW_I686_WIN32_LIBRARY) deps/cardio/include/cardio.h tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CXX) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Ideps/cardio/include $(CFLAGS) -std=c++20 $(WARNINGS) -static -municode $< $(MINGW_I686_WIN32_LIBRARY) -lversion -o $@

test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_pty_spawn.exe $(MINGW_I686_BUILD_DIR)/tests/test_pty_spawn.exe

.PHONY: test-posix-spawn
.PHONY: test-async-spawn

test: test-async-spawn
test-async-spawn: $(BUILD_DIR)/tests/test_async_spawn $(BUILD_DIR)/examples/pty_spawn
	NO_AT_BRIDGE=1 GDK_BACKEND=x11 xvfb-run -a $<
	sh tests/check_spawn_example.sh $(BUILD_DIR)/examples/pty_spawn

ASYNC_SPAWN_SOURCE := examples/pty_spawn/operation.cpp
ASYNC_SPAWN_HEADERS := examples/pty_spawn/operation.h deps/cardio/include/cardio.h
ASYNC_SPAWN_POSIX_WRAP := -Wl,--wrap=boxrig_posix_pty_spawn_with_diagnostic,--wrap=boxrig_posix_pty_destroy
ASYNC_SPAWN_WIN32_WRAP := -Wl,--wrap=boxrig_win32_pty_spawn_with_config,--wrap=boxrig_win32_pty_close,--wrap=boxrig_win32_pty_destroy

$(BUILD_DIR)/tests/test_async_spawn: tests/test_async_spawn.cpp $(ASYNC_SPAWN_SOURCE) $(ASYNC_SPAWN_HEADERS) $(POSIX_LIBRARY) $(LIBRARY) tests/session.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CXX) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) $(GTK3_CPPFLAGS) -Iexamples/pty_spawn -Ideps/cardio/include -DCARDIO_WITH_GLIB=1 $(CFLAGS) -std=c++20 $(WARNINGS) tests/test_async_spawn.cpp $(ASYNC_SPAWN_SOURCE) $(POSIX_LIBRARY) $(LIBRARY) -lutil $(GTK3_LIBS) -pthread $(ASYNC_SPAWN_POSIX_WRAP) -o $@

$(MINGW_AMD64_BUILD_DIR)/tests/test_async_spawn.exe: tests/test_async_spawn.cpp $(ASYNC_SPAWN_SOURCE) $(ASYNC_SPAWN_HEADERS) $(MINGW_AMD64_WIN32_LIBRARY) tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_AMD64_BUILD_DIR)/tests
	$(MINGW_AMD64_CXX) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Iexamples/pty_spawn -Ideps/cardio/include $(CFLAGS) -std=c++20 $(WARNINGS) -static tests/test_async_spawn.cpp $(ASYNC_SPAWN_SOURCE) $(MINGW_AMD64_WIN32_LIBRARY) -lversion -luser32 $(ASYNC_SPAWN_WIN32_WRAP) -o $@

$(MINGW_I686_BUILD_DIR)/tests/test_async_spawn.exe: tests/test_async_spawn.cpp $(ASYNC_SPAWN_SOURCE) $(ASYNC_SPAWN_HEADERS) $(MINGW_I686_WIN32_LIBRARY) tests/session.mk $(TEST_CONFIG_FILES) | $(MINGW_I686_BUILD_DIR)/tests
	$(MINGW_I686_CXX) $(PUBLIC_CPPFLAGS) $(MINGW_WIN32_CPPFLAGS) -Iexamples/pty_spawn -Ideps/cardio/include $(CFLAGS) -std=c++20 $(WARNINGS) -static tests/test_async_spawn.cpp $(ASYNC_SPAWN_SOURCE) $(MINGW_I686_WIN32_LIBRARY) -lversion -luser32 $(ASYNC_SPAWN_WIN32_WRAP) -o $@

test-p2-win32: $(MINGW_AMD64_BUILD_DIR)/tests/test_async_spawn.exe $(MINGW_I686_BUILD_DIR)/tests/test_async_spawn.exe example-pty-spawn-win32

test: test-posix-spawn
test-posix-spawn: $(BUILD_DIR)/tests/test_posix_spawn
	$(BUILD_DIR)/tests/test_posix_spawn

$(BUILD_DIR)/tests/test_posix_spawn: tests/test_posix_spawn.c $(POSIX_LIBRARY) $(LIBRARY) tests/session.mk $(TEST_CONFIG_FILES) | $(BUILD_DIR)/tests
	$(CC) $(CPPFLAGS) $(PUBLIC_CPPFLAGS) $(POSIX_CPPFLAGS) $(CFLAGS) $(PROJECT_CFLAGS) $< $(POSIX_LIBRARY) $(LIBRARY) -lutil -Wl,--wrap=execve,--wrap=setenv,--wrap=setsid,--wrap=calloc,--wrap=malloc,--wrap=strdup,--wrap=openpty,--wrap=pipe2,--wrap=fork -o $@
