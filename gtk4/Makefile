# Cross-platform Makefile for Strada GTK 4 bindings
# Supports macOS (Homebrew gtk4), Linux (libgtk-4-dev / gtk4-devel), and Windows (MSYS2/MinGW64)

STRADA     ?= strada
PKG_CONFIG ?= pkg-config

UNAME_S := $(shell uname -s 2>/dev/null || echo Windows)

ifneq (,$(findstring MINGW,$(UNAME_S))$(findstring MSYS,$(UNAME_S))$(findstring CYGWIN,$(UNAME_S)))
    EXE_EXT = .exe
else
    EXE_EXT =
endif

# Normalize any `-framework Foo` into `-Wl,-framework,Foo` for strada-driver
GTK4_CFLAGS := $(shell $(PKG_CONFIG) --cflags gtk4 2>/dev/null)
GTK4_LIBS   := $(shell $(PKG_CONFIG) --libs gtk4 2>/dev/null | sed -E 's/-framework[[:space:]]+([^[:space:]]+)/-Wl,-framework,\1/g')
HAS_WEBKIT6 := $(shell $(PKG_CONFIG) --exists webkitgtk-6.0 2>/dev/null && echo 1 || echo 0)
ifeq ($(HAS_WEBKIT6),1)
    GTK4_CFLAGS += -DSGTK_HAS_WEBKIT6 $(shell $(PKG_CONFIG) --cflags webkitgtk-6.0 2>/dev/null)
    GTK4_LIBS   += $(shell $(PKG_CONFIG) --libs webkitgtk-6.0 2>/dev/null | sed -E 's/-framework[[:space:]]+([^[:space:]]+)/-Wl,-framework,\1/g')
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

EXAMPLES = examples/hello$(EXE_EXT) examples/gallery$(EXE_EXT) examples/todo$(EXE_EXT)
TESTS    = t/test_gtk4$(EXE_EXT)

.PHONY: all check-deps lib examples tests test clean flags

all: check-deps lib examples

check-deps:
	@$(PKG_CONFIG) --exists gtk4 || ( \
		echo "Error: gtk4 development files not found via pkg-config."; \
		echo "  macOS:   brew install gtk4 pkg-config"; \
		echo "  Debian:  sudo apt install libgtk-4-dev pkg-config"; \
		echo "  Fedora:  sudo dnf install gtk4-devel pkgconf-pkg-config"; \
		echo "  Windows: pacman -S mingw-w64-x86_64-gtk4 mingw-w64-x86_64-pkgconf"; \
		exit 1 )

# Build the object next to its source, so programs using `use StradaGUI::GTK4;`
# do not compile the module again
MODULE = ../lib/StradaGUI/GTK4

lib: check-deps $(MODULE).o

$(MODULE).o: $(MODULE).strada
	$(STRADA) -M $(GTK4_CFLAGS) $< -o $@

examples: $(EXAMPLES)

examples/hello$(EXE_EXT): examples/hello.strada $(MODULE).o
	$(STRADA) -L ../lib $(GTK4_CFLAGS) $< -o $@ $(GTK4_LIBS)

examples/gallery$(EXE_EXT): examples/gallery.strada $(MODULE).o
	$(STRADA) -L ../lib $(GTK4_CFLAGS) $< -o $@ $(GTK4_LIBS)

examples/todo$(EXE_EXT): examples/todo.strada $(MODULE).o
	$(STRADA) -L ../lib $(GTK4_CFLAGS) $< -o $@ $(GTK4_LIBS)

tests: $(TESTS)

t/test_gtk4$(EXE_EXT): t/test_gtk4.strada $(MODULE).o
	$(STRADA) -L ../lib $(GTK4_CFLAGS) $< -o $@ $(GTK4_LIBS)

test: t/test_gtk4$(EXE_EXT)
	./t/test_gtk4$(EXE_EXT)

flags:
	@echo "CFLAGS: $(GTK4_CFLAGS)"
	@echo "LIBS:   $(GTK4_LIBS)"

clean:
	rm -f $(MODULE).o $(EXAMPLES) $(TESTS)
	rm -f examples/*.c t/*.c
