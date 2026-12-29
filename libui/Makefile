# Cross-platform Makefile for Strada libui-ng bindings
# Supports macOS (Cocoa), Linux (GTK 3 backend), and Windows (MSYS2/MinGW64)

STRADA ?= strada
MESON  ?= meson
NINJA  ?= ninja

LIBUI_DIR   ?= vendor/libui-ng
LIBUI_BUILD ?= $(LIBUI_DIR)/build
LIBUI_A     ?= $(LIBUI_BUILD)/meson-out/libui.a

# Platform detection
UNAME_S := $(shell uname -s 2>/dev/null || echo Windows)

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
    # Linux / BSD (libui-ng uses GTK 3 on Unix)
    GTK3_CFLAGS  := $(shell pkg-config --cflags gtk+-3.0 2>/dev/null)
    GTK3_LIBS    := $(shell pkg-config --libs gtk+-3.0 2>/dev/null)
    LIBUI_CFLAGS  = -I$(LIBUI_DIR) $(GTK3_CFLAGS)
    LIBUI_LDFLAGS = $(LIBUI_A) $(GTK3_LIBS) -lm -ldl
    EXE_EXT       =
endif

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

EXAMPLES = examples/hello$(EXE_EXT) examples/gallery$(EXE_EXT) examples/drawing$(EXE_EXT) examples/breakout$(EXE_EXT)
TESTS    = t/test_libui$(EXE_EXT)

.PHONY: all deps lib examples tests test clean distclean flags

all: lib examples

deps: $(LIBUI_A)

$(LIBUI_DIR)/ui.h:
	mkdir -p $(dir $(LIBUI_DIR))
	git clone --depth 1 https://github.com/libui-ng/libui-ng.git $(LIBUI_DIR)

$(LIBUI_A): $(LIBUI_DIR)/ui.h
	cd $(LIBUI_DIR) && \
		(test -d build || $(MESON) setup build --buildtype=release --default-library=static -Dexamples=false -Dtests=false) && \
		$(NINJA) -C build

# Build sibling LibUI.o so programs using `use StradaGUI::LibUI;` link cleanly without re-compiling it
MODULE = StradaGUI/LibUI

lib: $(MODULE).o

$(MODULE).o: $(MODULE).strada $(LIBUI_A)
	$(STRADA) -M $(LIBUI_CFLAGS) $< -o $@

examples: $(EXAMPLES)

examples/hello$(EXE_EXT): examples/hello.strada $(MODULE).o $(LIBUI_A)
	$(STRADA) -L . $(LIBUI_CFLAGS) $< -o $@ $(LIBUI_LDFLAGS)

examples/gallery$(EXE_EXT): examples/gallery.strada $(MODULE).o $(LIBUI_A)
	$(STRADA) -L . $(LIBUI_CFLAGS) $< -o $@ $(LIBUI_LDFLAGS)

examples/drawing$(EXE_EXT): examples/drawing.strada $(MODULE).o $(LIBUI_A)
	$(STRADA) -L . $(LIBUI_CFLAGS) $< -o $@ $(LIBUI_LDFLAGS)

examples/breakout$(EXE_EXT): examples/breakout.strada $(MODULE).o $(LIBUI_A)
	$(STRADA) -L . $(LIBUI_CFLAGS) $< -o $@ $(LIBUI_LDFLAGS)

tests: $(TESTS)

t/test_libui$(EXE_EXT): t/test_libui.strada $(MODULE).o $(LIBUI_A)
	$(STRADA) -L . $(LIBUI_CFLAGS) $< -o $@ $(LIBUI_LDFLAGS)

test: t/test_libui$(EXE_EXT)
	./t/test_libui$(EXE_EXT)

# Print flags for compiling external Strada programs against this binding
flags:
	@echo "CFLAGS:  $(LIBUI_CFLAGS)"
	@echo "LDFLAGS: $(LIBUI_LDFLAGS)"

clean:
	rm -f $(MODULE).o $(EXAMPLES) $(TESTS)
	rm -f examples/*.c t/*.c

distclean: clean
	rm -rf $(LIBUI_BUILD)
