CONPTY_VERSION := 1.24.260710001
CONPTY_PACKAGE_SHA256 := 175640566a3b59c4b132070ee96c2c77e5ab7edd2e92732a5eb3610bbf63d90e
CONPTY_BUILD_DIR := $(BUILD_DIR)/generated/conpty
CONPTY_PACKAGE := $(CONPTY_BUILD_DIR)/Microsoft.Windows.Console.ConPTY.$(CONPTY_VERSION).nupkg
CONPTY_PACKAGE_URL := https://api.nuget.org/v3-flatcontainer/microsoft.windows.console.conpty/$(CONPTY_VERSION)/microsoft.windows.console.conpty.$(CONPTY_VERSION).nupkg
CONPTY_VERIFIED := $(CONPTY_BUILD_DIR)/package.verified
CONPTY_HEADER := src/win32/conpty_api.h
CONPTY_AMD64_DLL := $(CONPTY_BUILD_DIR)/amd64/conpty.dll
CONPTY_I686_DLL := $(CONPTY_BUILD_DIR)/i686/conpty.dll
CONPTY_X86_HOST := $(CONPTY_BUILD_DIR)/hosts/x86/OpenConsole.exe
CONPTY_X64_HOST := $(CONPTY_BUILD_DIR)/hosts/x64/OpenConsole.exe
CONPTY_ARM64_HOST := $(CONPTY_BUILD_DIR)/hosts/arm64/OpenConsole.exe

MINGW_AMD64_EXAMPLE_CONPTY_ASSETS := \
	$(BUILD_DIR)/boxrig_term/win32/amd64/conpty.dll \
	$(BUILD_DIR)/boxrig_term/win32/amd64/LICENSE.conpty.txt \
	$(BUILD_DIR)/boxrig_term/win32/amd64/x64/OpenConsole.exe \
	$(BUILD_DIR)/boxrig_term/win32/amd64/arm64/OpenConsole.exe
MINGW_I686_EXAMPLE_CONPTY_ASSETS := \
	$(BUILD_DIR)/boxrig_term/win32/i686/conpty.dll \
	$(BUILD_DIR)/boxrig_term/win32/i686/LICENSE.conpty.txt \
	$(BUILD_DIR)/boxrig_term/win32/i686/x86/OpenConsole.exe \
	$(BUILD_DIR)/boxrig_term/win32/i686/x64/OpenConsole.exe \
	$(BUILD_DIR)/boxrig_term/win32/i686/arm64/OpenConsole.exe
MINGW_AMD64_BUILD_CONPTY_ASSETS := \
	$(MINGW_AMD64_BUILD_DIR)/conpty.dll \
	$(MINGW_AMD64_BUILD_DIR)/x64/OpenConsole.exe \
	$(MINGW_AMD64_BUILD_DIR)/arm64/OpenConsole.exe
MINGW_I686_BUILD_CONPTY_ASSETS := \
	$(MINGW_I686_BUILD_DIR)/conpty.dll \
	$(MINGW_I686_BUILD_DIR)/x86/OpenConsole.exe \
	$(MINGW_I686_BUILD_DIR)/x64/OpenConsole.exe \
	$(MINGW_I686_BUILD_DIR)/arm64/OpenConsole.exe
MINGW_AMD64_TEST_CONPTY_ASSETS := \
	$(MINGW_AMD64_BUILD_DIR)/tests/conpty.dll \
	$(MINGW_AMD64_BUILD_DIR)/tests/x64/OpenConsole.exe \
	$(MINGW_AMD64_BUILD_DIR)/tests/arm64/OpenConsole.exe
MINGW_I686_TEST_CONPTY_ASSETS := \
	$(MINGW_I686_BUILD_DIR)/tests/conpty.dll \
	$(MINGW_I686_BUILD_DIR)/tests/x86/OpenConsole.exe \
	$(MINGW_I686_BUILD_DIR)/tests/x64/OpenConsole.exe \
	$(MINGW_I686_BUILD_DIR)/tests/arm64/OpenConsole.exe

.PHONY: conpty-runtime-assets
conpty-runtime-assets: $(MINGW_AMD64_EXAMPLE_CONPTY_ASSETS) $(MINGW_I686_EXAMPLE_CONPTY_ASSETS) \
	$(MINGW_AMD64_BUILD_CONPTY_ASSETS) $(MINGW_I686_BUILD_CONPTY_ASSETS) \
	$(MINGW_AMD64_TEST_CONPTY_ASSETS) $(MINGW_I686_TEST_CONPTY_ASSETS)

$(CONPTY_PACKAGE): | $(CONPTY_BUILD_DIR)
	curl --fail --location --retry 2 '$(CONPTY_PACKAGE_URL)' --output '$@.tmp'
	printf '%s  %s\n' '$(CONPTY_PACKAGE_SHA256)' '$@.tmp' | sha256sum -c -
	mv '$@.tmp' '$@'

$(CONPTY_VERIFIED): $(CONPTY_PACKAGE) src/win32/conpty.mk | $(CONPTY_BUILD_DIR)
	printf '%s  %s\n' '$(CONPTY_PACKAGE_SHA256)' '$(CONPTY_PACKAGE)' | sha256sum -c -
	touch $@

$(CONPTY_AMD64_DLL): $(CONPTY_VERIFIED) | $(CONPTY_BUILD_DIR)/amd64
	unzip -p $(CONPTY_PACKAGE) runtimes/win-x64/native/conpty.dll > $@

$(CONPTY_I686_DLL): $(CONPTY_VERIFIED) | $(CONPTY_BUILD_DIR)/i686
	unzip -p $(CONPTY_PACKAGE) runtimes/win-x86/native/conpty.dll > $@

$(CONPTY_X86_HOST): $(CONPTY_VERIFIED) | $(CONPTY_BUILD_DIR)/hosts/x86
	unzip -p $(CONPTY_PACKAGE) build/native/runtimes/x86/OpenConsole.exe > $@

$(CONPTY_X64_HOST): $(CONPTY_VERIFIED) | $(CONPTY_BUILD_DIR)/hosts/x64
	unzip -p $(CONPTY_PACKAGE) build/native/runtimes/x64/OpenConsole.exe > $@

$(CONPTY_ARM64_HOST): $(CONPTY_VERIFIED) | $(CONPTY_BUILD_DIR)/hosts/arm64
	unzip -p $(CONPTY_PACKAGE) build/native/runtimes/arm64/OpenConsole.exe > $@

$(BUILD_DIR)/boxrig_term/win32/amd64/conpty.dll \
$(MINGW_AMD64_BUILD_DIR)/conpty.dll \
$(MINGW_AMD64_BUILD_DIR)/tests/conpty.dll: $(CONPTY_AMD64_DLL) | \
	$(BUILD_DIR)/boxrig_term/win32/amd64 $(MINGW_AMD64_BUILD_DIR) \
	$(MINGW_AMD64_BUILD_DIR)/tests
	cp $< $@

$(BUILD_DIR)/boxrig_term/win32/i686/conpty.dll \
$(MINGW_I686_BUILD_DIR)/conpty.dll \
$(MINGW_I686_BUILD_DIR)/tests/conpty.dll: $(CONPTY_I686_DLL) | \
	$(BUILD_DIR)/boxrig_term/win32/i686 $(MINGW_I686_BUILD_DIR) \
	$(MINGW_I686_BUILD_DIR)/tests
	cp $< $@

$(BUILD_DIR)/boxrig_term/win32/i686/x86/OpenConsole.exe \
$(MINGW_I686_BUILD_DIR)/x86/OpenConsole.exe \
$(MINGW_I686_BUILD_DIR)/tests/x86/OpenConsole.exe: $(CONPTY_X86_HOST) | \
	$(BUILD_DIR)/boxrig_term/win32/i686/x86 $(MINGW_I686_BUILD_DIR)/x86 \
	$(MINGW_I686_BUILD_DIR)/tests/x86
	cp $< $@

$(BUILD_DIR)/boxrig_term/win32/amd64/x64/OpenConsole.exe \
$(MINGW_AMD64_BUILD_DIR)/x64/OpenConsole.exe \
$(MINGW_AMD64_BUILD_DIR)/tests/x64/OpenConsole.exe \
$(BUILD_DIR)/boxrig_term/win32/i686/x64/OpenConsole.exe \
$(MINGW_I686_BUILD_DIR)/x64/OpenConsole.exe \
$(MINGW_I686_BUILD_DIR)/tests/x64/OpenConsole.exe: $(CONPTY_X64_HOST) | \
	$(BUILD_DIR)/boxrig_term/win32/amd64/x64 \
	$(MINGW_AMD64_BUILD_DIR)/x64 $(MINGW_AMD64_BUILD_DIR)/tests/x64 \
	$(BUILD_DIR)/boxrig_term/win32/i686/x64 \
	$(MINGW_I686_BUILD_DIR)/x64 $(MINGW_I686_BUILD_DIR)/tests/x64
	cp $< $@

$(BUILD_DIR)/boxrig_term/win32/amd64/arm64/OpenConsole.exe \
$(MINGW_AMD64_BUILD_DIR)/arm64/OpenConsole.exe \
$(MINGW_AMD64_BUILD_DIR)/tests/arm64/OpenConsole.exe \
$(BUILD_DIR)/boxrig_term/win32/i686/arm64/OpenConsole.exe \
$(MINGW_I686_BUILD_DIR)/arm64/OpenConsole.exe \
$(MINGW_I686_BUILD_DIR)/tests/arm64/OpenConsole.exe: $(CONPTY_ARM64_HOST) | \
	$(BUILD_DIR)/boxrig_term/win32/amd64/arm64 \
	$(MINGW_AMD64_BUILD_DIR)/arm64 $(MINGW_AMD64_BUILD_DIR)/tests/arm64 \
	$(BUILD_DIR)/boxrig_term/win32/i686/arm64 \
	$(MINGW_I686_BUILD_DIR)/arm64 $(MINGW_I686_BUILD_DIR)/tests/arm64
	cp $< $@
