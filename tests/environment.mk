TEST_CONFIG_FILES := src/build-config.mk tests/environment.mk
SANITIZERS := -fsanitize=address,undefined -fno-omit-frame-pointer

MINGW_IMM_TEST_CPPFLAGS := \
	-DImmGetContext=boxrig_test_ImmGetContext \
	-DImmReleaseContext=boxrig_test_ImmReleaseContext \
	-DImmGetProperty=boxrig_test_ImmGetProperty \
	-DImmGetCompositionStringW=boxrig_test_ImmGetCompositionStringW \
	-DImmSetCompositionStringW=boxrig_test_ImmSetCompositionStringW \
	-DImmSetCompositionWindow=boxrig_test_ImmSetCompositionWindow \
	-DImmSetCandidateWindow=boxrig_test_ImmSetCandidateWindow \
	-DImmGetVirtualKey=boxrig_test_ImmGetVirtualKey \
	-DImmNotifyIME=boxrig_test_ImmNotifyIME
MINGW_CLIPBOARD_TEST_CPPFLAGS := \
	-DDECLSPEC_IMPORT= \
	-DOpenClipboard=boxrig_test_OpenClipboard \
	-DCloseClipboard=boxrig_test_CloseClipboard \
	-DEmptyClipboard=boxrig_test_EmptyClipboard \
	-DSetClipboardData=boxrig_test_SetClipboardData \
	-DGlobalAlloc=boxrig_test_GlobalAlloc \
	-DGlobalSize=boxrig_test_GlobalSize \
	-DGlobalUnlock=boxrig_test_GlobalUnlock \
	-DGlobalFree=boxrig_test_GlobalFree
MINGW_KEYMAP_TEST_CPPFLAGS := \
	-DToUnicodeEx=boxrig_test_ToUnicodeEx

WINE ?= wine
XVFB_RUN ?= xvfb-run
WESTON ?= weston
GTK4_TEST_IM_MODULE := gtk-im-context-simple
GTK4_TEST_IM_ENV := BOXRIG_TEST_GTK4_IM_MODULE=$(GTK4_TEST_IM_MODULE) \
	GTK_IM_MODULE=$(GTK4_TEST_IM_MODULE)
TEST_FONT_FILE ?= $(shell fc-match -f '%{file}\n' 'DejaVu Sans Mono' | head -n 1)

WINE_PREFIX := $(abspath $(BUILD_DIR)/wine)
WINESERVER ?= wineserver
WINE_RUN := env WINEARCH=win64 WINEDEBUG=-all \
	WINEDLLOVERRIDES=mscoree,mshtml= WINEPREFIX=$(WINE_PREFIX) \
	BOXRIG_TEST_ALLOW_CONPTY_NORMALIZATION=wine sh -c \
	'$(WINESERVER) -k >/dev/null 2>&1 || true; \
	$(WINESERVER) -w >/dev/null 2>&1 || true; \
	$(XVFB_RUN) -a $(WINE) "$$@"; wine_status=$$?; \
	$(WINESERVER) -k >/dev/null 2>&1 || true; \
	$(WINESERVER) -w >/dev/null 2>&1 || true; \
	exit $$wine_status' boxrig-wine-run
