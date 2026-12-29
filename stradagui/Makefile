# StradaGUI - Optional Swappable Cross-Platform GUI Layer
# Supports backend=libui (default) and backend=gtk4 with identical application code.

STRADA  ?= strada
BACKEND ?= libui
PKG_CONFIG ?= pkg-config

LIBUI_DIR     ?= ../libui/vendor/libui-ng
LIBUI_A       ?= $(LIBUI_DIR)/build/meson-out/libui.a
UNAME_S       := $(shell uname -s 2>/dev/null || echo Windows)

ifeq ($(UNAME_S),Darwin)
    LIBUI_CFLAGS  = -I$(LIBUI_DIR)
    LIBUI_LDFLAGS = $(LIBUI_A) -Wl,-framework,Foundation -Wl,-framework,AppKit -lobjc
    EXE_EXT       =
else ifneq (,$(findstring MINGW,$(UNAME_S))$(findstring MSYS,$(UNAME_S))$(findstring CYGWIN,$(UNAME_S)))
    LIBUI_CFLAGS  = -I$(LIBUI_DIR)
    LIBUI_LDFLAGS = $(LIBUI_A) -luser32 -lkernel32 -lgdi32 -lcomctl32 -luxtheme \
                    -lmsimg32 -lcomdlg32 -ld2d1 -ldwrite -lole32 -loleaut32 \
                    -loleacc -luuid -lwindowscodecs -lm
    EXE_EXT       = .exe
else
    GTK3_LIBS    := $(shell $(PKG_CONFIG) --libs gtk+-3.0 2>/dev/null)
    LIBUI_CFLAGS  = -I$(LIBUI_DIR)
    LIBUI_LDFLAGS = $(LIBUI_A) $(GTK3_LIBS) -lm -ldl
    EXE_EXT       =
endif

GTK4_CFLAGS := $(shell $(PKG_CONFIG) --cflags gtk4 2>/dev/null)
GTK4_LIBS   := $(shell $(PKG_CONFIG) --libs gtk4 2>/dev/null | sed -E 's/-framework[[:space:]]+([^[:space:]]+)/-Wl,-framework,\1/g')
# ../lib/StradaGUI/GTK4.o may be built with WebKitGTK by either Makefile
HAS_WEBKIT6 := $(shell $(PKG_CONFIG) --exists webkitgtk-6.0 2>/dev/null && echo 1 || echo 0)
ifeq ($(HAS_WEBKIT6),1)
    GTK4_CFLAGS += -DSGTK_HAS_WEBKIT6 $(shell $(PKG_CONFIG) --cflags webkitgtk-6.0 2>/dev/null)
    GTK4_LIBS   += $(shell $(PKG_CONFIG) --libs webkitgtk-6.0 2>/dev/null)
endif
HAS_GTK4    := $(shell $(PKG_CONFIG) --exists gtk4 && echo 1 || echo 0)

# One job per core, unless make is given -j itself. A make started by another
# one shares that one's jobs.
BUILD_JOBS ?= $(shell nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 2)
ifeq ($(MAKELEVEL),0)
MAKEFLAGS += -j$(BUILD_JOBS)
endif
# "make clean all" does one after the other
ifneq ($(filter clean distclean reset uninstall,$(MAKECMDGOALS)),)
.NOTPARALLEL:
endif

.PHONY: all lib lib-libui lib-gtk4 test test-libui test-gtk4 demo clean

all: lib demo

lib: lib-libui
ifeq ($(HAS_GTK4),1)
lib: lib-gtk4
endif

lib-libui: backends/libui/StradaGUI.o
backends/libui/StradaGUI.o: backends/libui/StradaGUI.strada ../libui/StradaGUI/LibUI.o
	$(STRADA) -M -L ../libui $(LIBUI_CFLAGS) backends/libui/StradaGUI.strada -o backends/libui/StradaGUI.o

lib-gtk4: ../lib/StradaGUI.o
../lib/StradaGUI.o: ../lib/StradaGUI.strada ../lib/StradaGUI/GTK4.o
	$(STRADA) -M -L ../lib $(GTK4_CFLAGS) ../lib/StradaGUI.strada -o ../lib/StradaGUI.o

t/test_stradagui_libui$(EXE_EXT): t/test_stradagui.strada backends/libui/StradaGUI.o ../libui/StradaGUI/LibUI.o
	$(STRADA) -L backends/libui -L ../libui $(LIBUI_CFLAGS) $< -o $@ $(LIBUI_LDFLAGS)

t/test_stradagui_gtk4$(EXE_EXT): t/test_stradagui.strada ../lib/StradaGUI.o ../lib/StradaGUI/GTK4.o
	$(STRADA) -L ../lib $(GTK4_CFLAGS) $< -o $@ $(GTK4_LIBS)

test-libui: t/test_stradagui_libui$(EXE_EXT)
	./t/test_stradagui_libui$(EXE_EXT)

test-gtk4: t/test_stradagui_gtk4$(EXE_EXT)
	./t/test_stradagui_gtk4$(EXE_EXT)

test: test-libui
ifeq ($(HAS_GTK4),1)
test: test-gtk4
endif

ifeq ($(BACKEND),gtk4)
demo: examples/demo_gtk4$(EXE_EXT)
else
demo: examples/demo_libui$(EXE_EXT)
endif

examples/demo_libui$(EXE_EXT): examples/demo.strada backends/libui/StradaGUI.o ../libui/StradaGUI/LibUI.o
	$(STRADA) -L backends/libui -L ../libui $(LIBUI_CFLAGS) $< -o $@ $(LIBUI_LDFLAGS)

examples/demo_gtk4$(EXE_EXT): examples/demo.strada ../lib/StradaGUI.o ../lib/StradaGUI/GTK4.o
	$(STRADA) -L ../lib $(GTK4_CFLAGS) $< -o $@ $(GTK4_LIBS)

clean:
	rm -f backends/libui/StradaGUI.o backends/libui/StradaGUI.c \
	      ../lib/StradaGUI.o ../lib/StradaGUI.c \
	      t/test_stradagui_libui$(EXE_EXT) t/test_stradagui_gtk4$(EXE_EXT) t/*.c \
	      examples/demo_libui$(EXE_EXT) examples/demo_gtk4$(EXE_EXT) examples/*.c
