# Static analysis of the library and sample applications.
CPPCHECK ?= cppcheck
CPPCHECK_JOBS ?= 2
BUILD_DIR ?= build

CPPCHECK_FLAGS := --std=c99 --std=c++20 --enable=warning,performance,portability \
	--error-exitcode=1 --inline-suppr --quiet -j $(CPPCHECK_JOBS) \
	--template='{file}:{line}:{column}: {severity}: {message} [{id}]' \
	-Iinclude -Isrc/core -Isrc/ui --library=opengl -D__x86_64__
CPPCHECK_WINDOWS_DIRS := src/d3d11 $(wildcard src/win32*) examples/win32 \
	$(wildcard examples/*/win32)

.PHONY: test-cppcheck
test-cppcheck:
	mkdir -p "$(BUILD_DIR)/cppcheck/unix64" "$(BUILD_DIR)/cppcheck/win64"
	$(CPPCHECK) $(CPPCHECK_FLAGS) --cppcheck-build-dir="$(BUILD_DIR)/cppcheck/unix64" \
		--platform=unix64 --library=posix --library=gtk --library=cairo \
		-D__linux__ -D_POSIX_C_SOURCE=200809L -DBOXRIG_GTK_OPENGL=1 -DBOXRIG_HAVE_LIBDECOR=1 \
		-DGDK_WINDOWING_WAYLAND -DGTK_MAJOR_VERSION=4 '-DGTK_CHECK_VERSION(major,minor,micro)=1' \
		$(addprefix -i,$(CPPCHECK_WINDOWS_DIRS)) -isrc/core/compact.c -isrc/lovyangfx -iexamples/esp_wrover_kit \
		src examples docs/ja/step-by-step
	# The compact implementation uses a different terminal structure.
	$(CPPCHECK) $(CPPCHECK_FLAGS) --platform=unix64 -DBOXRIG_FEATURE_COMPACT_CELLS=1 \
		-DBOXRIG_FEATURE_LOG_CURSOR=1 -DBOXRIG_FEATURE_ENCODING_HOOKS=0 \
		src/core/compact.c src/lovyangfx examples/esp_wrover_kit
	$(CPPCHECK) $(CPPCHECK_FLAGS) --cppcheck-build-dir="$(BUILD_DIR)/cppcheck/win64" \
		--platform=win64 --library=windows -D_WIN32 -D_WIN64 -DUNICODE -D_UNICODE \
		-D_WIN32_WINNT=0x0a00 -DBOXRIG_TERM_ENABLE_D3D11 -DBOXRIG_TERM_ENABLE_OPENGL \
		$(CPPCHECK_WINDOWS_DIRS) examples/pty_spawn examples/boxrig_term/common
