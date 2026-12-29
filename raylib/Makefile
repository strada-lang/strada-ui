# Cross-platform Makefile for Strada raylib 2D/3D game bindings
# Supports macOS (Homebrew raylib), Linux (libraylib-dev / pkg-config), and Windows (MSYS2/MinGW64)

STRADA     ?= strada
PKG_CONFIG ?= pkg-config

UNAME_S := $(shell uname -s 2>/dev/null || echo Windows)

ifneq (,$(findstring MINGW,$(UNAME_S))$(findstring MSYS,$(UNAME_S))$(findstring CYGWIN,$(UNAME_S)))
    EXE_EXT = .exe
else
    EXE_EXT =
endif

RAYLIB_CFLAGS := $(shell $(PKG_CONFIG) --cflags raylib 2>/dev/null)
RAYLIB_LIBS   := $(shell $(PKG_CONFIG) --libs raylib 2>/dev/null | sed -E 's/-framework[[:space:]]+([^[:space:]]+)/-Wl,-framework,\1/g')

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

EXAMPLES = examples/starfighter$(EXE_EXT) examples/cube3d$(EXE_EXT)
TESTS    = t/test_raylib$(EXE_EXT)

.PHONY: all check-deps lib examples tests test clean flags

all: check-deps lib examples

check-deps:
	@$(PKG_CONFIG) --exists raylib || ( \
		echo "Error: raylib development files not found via pkg-config."; \
		echo "  macOS:   brew install raylib pkg-config"; \
		echo "  Debian:  sudo apt install libraylib-dev pkg-config"; \
		echo "  Fedora:  sudo dnf install raylib-devel pkgconf-pkg-config"; \
		echo "  Windows: pacman -S mingw-w64-x86_64-raylib mingw-w64-x86_64-pkgconf"; \
		exit 1 )

MODULE = ../lib/StradaGUI/Raylib

lib: check-deps $(MODULE).o

$(MODULE).o: $(MODULE).strada
	$(STRADA) -M $(RAYLIB_CFLAGS) $< -o $@

examples: $(EXAMPLES)

examples/starfighter$(EXE_EXT): examples/starfighter.strada $(MODULE).o
	$(STRADA) -L ../lib $(RAYLIB_CFLAGS) $< -o $@ $(RAYLIB_LIBS)

examples/cube3d$(EXE_EXT): examples/cube3d.strada $(MODULE).o
	$(STRADA) -L ../lib $(RAYLIB_CFLAGS) $< -o $@ $(RAYLIB_LIBS)

tests: $(TESTS)

t/test_raylib$(EXE_EXT): t/test_raylib.strada $(MODULE).o
	$(STRADA) -L ../lib $(RAYLIB_CFLAGS) $< -o $@ $(RAYLIB_LIBS)

test: t/test_raylib$(EXE_EXT)
	./t/test_raylib$(EXE_EXT)

flags:
	@echo "CFLAGS: $(RAYLIB_CFLAGS)"
	@echo "LIBS:   $(RAYLIB_LIBS)"

clean:
	rm -f $(MODULE).o $(EXAMPLES) $(TESTS)
	rm -f examples/*.c t/*.c
