CC ?= cc
AR ?= ar
NM ?= nm
INSTALL ?= install
CPPFLAGS ?=
ifdef BOXRIG_ENABLE_SIMD
override CPPFLAGS += -DBOXRIG_ENABLE_SIMD=$(BOXRIG_ENABLE_SIMD)
endif
CFLAGS ?= -O2 -g
PREFIX ?= /usr/local
LIBDIR ?= $(PREFIX)/lib
INCLUDEDIR ?= $(PREFIX)/include
PKGCONFIGDIR ?= $(LIBDIR)/pkgconfig
BUILD_DIR ?= build

WARNINGS := -Wall -Wextra -Wpedantic -Werror
PNG_CONFIG_DIR := $(BUILD_DIR)/generated/libpng
PNG_CONFIG := $(PNG_CONFIG_DIR)/pnglibconf.h
DEPENDENCY_CPPFLAGS := -Ideps/zlib -Ideps/libpng -I$(PNG_CONFIG_DIR) -DPNG_STATIC
# Private static codecs must not interpose GTK or another shared library's codec.
NATIVE_DEPENDENCY_CFLAGS := -fvisibility=hidden
PUBLIC_CPPFLAGS := -Iinclude
CORE_PRIVATE_CPPFLAGS := -Isrc/core -Ideps/utf8proc -DUTF8PROC_STATIC
CORE_CPPFLAGS := $(PUBLIC_CPPFLAGS) $(CORE_PRIVATE_CPPFLAGS) $(DEPENDENCY_CPPFLAGS)
UI_CPPFLAGS := $(PUBLIC_CPPFLAGS)
FRONTEND_CPPFLAGS := $(PUBLIC_CPPFLAGS) -Isrc/ui
PROJECT_CPPFLAGS := $(CORE_CPPFLAGS)
PROJECT_CFLAGS := -std=c99 $(WARNINGS)

POSIX_CPPFLAGS := -D_POSIX_C_SOURCE=200809L -D_XOPEN_SOURCE=700 -D_DEFAULT_SOURCE
BOXRIG_PLATFORM ?= $(shell uname -s)
ifeq ($(BOXRIG_PLATFORM),Darwin)
export MACOSX_DEPLOYMENT_TARGET ?= 14.0
POSIX_CPPFLAGS += -D_DARWIN_C_SOURCE
else
X11_CPPFLAGS := $(shell pkg-config --cflags x11 xcomposite xrender xfixes 'pango >= 1.50' 'cairo >= 1.18' pangocairo pangoft2 fontconfig)
X11_LIBS := $(shell pkg-config --libs x11 xcomposite xrender xfixes 'pango >= 1.50' 'cairo >= 1.18' pangocairo pangoft2 fontconfig)
OPENGL_CPPFLAGS := $(shell pkg-config --cflags gl egl x11)
OPENGL_LIBS := $(shell pkg-config --libs gl egl x11) -lpthread
PANGO_CAIRO_CPPFLAGS := $(shell pkg-config --cflags 'pango >= 1.50' 'cairo >= 1.18' pangocairo pangoft2 fontconfig)
PANGO_CAIRO_LIBS := $(shell pkg-config --libs 'pango >= 1.50' 'cairo >= 1.18' pangocairo pangoft2 fontconfig)
OPENGL_RENDERER_CPPFLAGS := $(OPENGL_CPPFLAGS) $(PANGO_CAIRO_CPPFLAGS)
OPENGL_RENDERER_LIBS := $(OPENGL_LIBS) $(PANGO_CAIRO_LIBS) -lm
GTK4_CPPFLAGS := $(shell pkg-config --cflags 'gtk4 >= 4.14' 'cairo >= 1.18' pangocairo pangoft2 fontconfig)
GTK4_LIBS := $(shell pkg-config --libs 'gtk4 >= 4.14' 'cairo >= 1.18' pangocairo pangoft2 fontconfig) -lm
GTK4_PROJECT_CFLAGS := $(PROJECT_CFLAGS) -Wno-pedantic
GTK3_CPPFLAGS := $(shell pkg-config --cflags 'gtk+-3.0 >= 3.24' 'cairo >= 1.18' pangocairo pangoft2 fontconfig)
GTK3_LIBS := $(shell pkg-config --libs 'gtk+-3.0 >= 3.24' 'cairo >= 1.18' pangocairo pangoft2 fontconfig) -lm
GTK_OPENGL ?= 1
ifneq ($(filter $(GTK_OPENGL),0 1),$(GTK_OPENGL))
$(error GTK_OPENGL must be 0 or 1)
endif
GTK3_CPPFLAGS += -DBOXRIG_GTK_OPENGL=$(GTK_OPENGL)
GTK4_CPPFLAGS += -DBOXRIG_GTK_OPENGL=$(GTK_OPENGL)
ifeq ($(GTK_OPENGL),1)
GTK3_CPPFLAGS += $(shell pkg-config --cflags epoxy)
GTK3_LIBS += $(shell pkg-config --libs epoxy)
GTK4_CPPFLAGS += $(shell pkg-config --cflags epoxy)
GTK4_LIBS += $(shell pkg-config --libs epoxy)
endif
WAYLAND_CPPFLAGS := $(shell pkg-config --cflags 'wayland-client >= 1.22' 'wayland-server >= 1.22' 'xkbcommon >= 1.6')
WAYLAND_LIBS := $(shell pkg-config --libs 'wayland-client >= 1.22' 'wayland-server >= 1.22' 'xkbcommon >= 1.6')
WAYLAND_CLIENT_CPPFLAGS := $(shell pkg-config --cflags 'wayland-client >= 1.22' 'xkbcommon >= 1.6')
WAYLAND_CLIENT_LIBS := $(shell pkg-config --libs 'wayland-client >= 1.22' 'xkbcommon >= 1.6')
IBUS_CPPFLAGS := $(shell pkg-config --cflags 'ibus-1.0 >= 1.5.29')
IBUS_LIBS := $(shell pkg-config --libs 'ibus-1.0 >= 1.5.29')
GTK3_CPPFLAGS += $(IBUS_CPPFLAGS) $(shell pkg-config --cflags wayland-client)
GTK3_LIBS += $(IBUS_LIBS) $(shell pkg-config --libs wayland-client)
GTK4_CPPFLAGS += $(IBUS_CPPFLAGS) $(shell pkg-config --cflags wayland-client)
GTK4_LIBS += $(IBUS_LIBS) $(shell pkg-config --libs wayland-client)
WAYLAND_CPPFLAGS += $(IBUS_CPPFLAGS)
WAYLAND_CLIENT_CPPFLAGS += $(IBUS_CPPFLAGS)
WAYLAND_LIBS += $(IBUS_LIBS)
WAYLAND_CLIENT_LIBS += $(IBUS_LIBS)
WAYLAND_OPENGL_CPPFLAGS := $(shell pkg-config --cflags gl egl wayland-egl)
WAYLAND_OPENGL_LIBS := $(shell pkg-config --libs gl egl wayland-egl) -lpthread -lm
WAYLAND_EXAMPLE_CURSOR_CPPFLAGS := $(shell pkg-config --cflags wayland-cursor)
WAYLAND_EXAMPLE_CURSOR_LIBS := $(shell pkg-config --libs wayland-cursor)
WAYLAND_EXAMPLE_PRIVATE_ARCHIVE_LDFLAGS := -Wl,--exclude-libs,ALL
WAYLAND_LIBDECOR ?= auto
WAYLAND_LIBDECOR_DETECTED := $(shell pkg-config --exists 'libdecor-0 >= 0.2.0' && printf 1 || printf 0)
ifeq ($(WAYLAND_LIBDECOR),auto)
WAYLAND_LIBDECOR_ENABLED := $(WAYLAND_LIBDECOR_DETECTED)
else ifeq ($(WAYLAND_LIBDECOR),1)
ifeq ($(WAYLAND_LIBDECOR_DETECTED),0)
$(error WAYLAND_LIBDECOR=1 requires libdecor-0 >= 0.2.0)
endif
WAYLAND_LIBDECOR_ENABLED := 1
else ifeq ($(WAYLAND_LIBDECOR),0)
WAYLAND_LIBDECOR_ENABLED := 0
else
$(error WAYLAND_LIBDECOR must be auto, 1, or 0)
endif
ifeq ($(WAYLAND_LIBDECOR_ENABLED),1)
WAYLAND_LIBDECOR_VERSION := $(shell pkg-config --modversion 'libdecor-0 >= 0.2.0')
WAYLAND_SAMPLE_EXPECTED_VIEWS := decorated
WAYLAND_EXAMPLE_LIBDECOR_CPPFLAGS := -DBOXRIG_HAVE_LIBDECOR=1 \
	$(shell pkg-config --cflags 'libdecor-0 >= 0.2.0')
WAYLAND_EXAMPLE_LIBDECOR_LIBS := $(shell pkg-config --libs 'libdecor-0 >= 0.2.0')
else
WAYLAND_LIBDECOR_VERSION := disabled
WAYLAND_SAMPLE_EXPECTED_VIEWS := undecorated
WAYLAND_EXAMPLE_LIBDECOR_CPPFLAGS := -DBOXRIG_HAVE_LIBDECOR=0
WAYLAND_EXAMPLE_LIBDECOR_LIBS :=
endif
WAYLAND_SCANNER ?= wayland-scanner
GTK3_PROJECT_CFLAGS := $(PROJECT_CFLAGS) -Wno-deprecated-declarations
XEXT_CPPFLAGS := $(shell pkg-config --cflags xext)
XEXT_LIBS := $(shell pkg-config --libs xext)
NOTIFICATION_CPPFLAGS := $(shell pkg-config --cflags gio-2.0)
NOTIFICATION_LIBS := $(shell pkg-config --libs gio-2.0)
X11_LIBS += $(NOTIFICATION_LIBS)
DBUS_CPPFLAGS := $(shell pkg-config --cflags dbus-1)
DBUS_LIBS := $(shell pkg-config --libs dbus-1)
XTEST_CPPFLAGS := $(shell pkg-config --cflags xtst)
XTEST_LIBS := $(shell pkg-config --libs xtst)
XDIRTY_CPPFLAGS := $(shell pkg-config --cflags xdamage)
XDIRTY_LIBS := $(shell pkg-config --libs xdamage)
endif
MINGW_AMD64_CC ?= x86_64-w64-mingw32-gcc
MINGW_AMD64_AR ?= x86_64-w64-mingw32-ar
MINGW_AMD64_NM ?= x86_64-w64-mingw32-nm
MINGW_AMD64_WINDRES ?= x86_64-w64-mingw32-windres
MINGW_I686_CC ?= i686-w64-mingw32-gcc
MINGW_I686_AR ?= i686-w64-mingw32-ar
MINGW_I686_NM ?= i686-w64-mingw32-nm
MINGW_I686_WINDRES ?= i686-w64-mingw32-windres
# Keep portable archives, basic native UI, and ConPTY consumers on separate
# SDK floors. Probes can name newer APIs without raising the library floor.
MINGW_CPPFLAGS := -DUNICODE -D_UNICODE
MINGW_AMD64_CORE_CPPFLAGS := $(MINGW_CPPFLAGS) -DWINVER=0x0502 \
	-D_WIN32_WINNT=0x0502 -DNTDDI_VERSION=0x05020000
MINGW_I686_CORE_CPPFLAGS := $(MINGW_CPPFLAGS) -DWINVER=0x0500 \
	-D_WIN32_WINNT=0x0500 -DNTDDI_VERSION=0x05000000
MINGW_WIN32_CPPFLAGS := $(MINGW_CPPFLAGS) -DWINVER=0x0a00 \
	-D_WIN32_WINNT=0x0a00 -DNTDDI_VERSION=0x0a000006
MINGW_UI_CPPFLAGS := $(MINGW_CPPFLAGS) -DWINVER=0x0600 \
	-D_WIN32_WINNT=0x0600 -DNTDDI_VERSION=0x06000200
MINGW_TERM_CPPFLAGS := $(MINGW_CPPFLAGS) -DWINVER=0x0a00 \
	-D_WIN32_WINNT=0x0a00 -DNTDDI_VERSION=0x0a000006
MINGW_PROBE_CPPFLAGS := $(MINGW_TERM_CPPFLAGS)
MINGW_AMD64_CORE_LDFLAGS := -Wl,--major-os-version,5,--minor-os-version,2 \
	-Wl,--major-subsystem-version,5,--minor-subsystem-version,2
MINGW_I686_CORE_LDFLAGS := -Wl,--major-os-version,5,--minor-os-version,0 \
	-Wl,--major-subsystem-version,5,--minor-subsystem-version,0

WIN32_RENDERER_LIBS := -lole32 -luuid -lgdi32 -limm32 -luser32
WIN32_HOST_LIBS := -lshell32 -luser32
WIN32_TRANSPARENCY_LIBS := -lgdi32 -luser32

MINGW_AMD64_BUILD_DIR := $(BUILD_DIR)/win32/amd64
MINGW_I686_BUILD_DIR := $(BUILD_DIR)/win32/i686

MINGW_AMD64_CXX ?= x86_64-w64-mingw32-g++
MINGW_I686_CXX ?= i686-w64-mingw32-g++

define verify_archive_members
	@if test -f $(1); then \
		actual="$$($(2) t $(1) | tr '\n' ' ')"; \
		expected="$(notdir $(3)) "; \
		if test "$$actual" != "$$expected"; then \
			$(RM) $(1); \
			$(2) rcs $(1) $(3); \
		fi; \
	fi
endef
