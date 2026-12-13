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

# Build sibling gtk4.o so programs using `use gtk4;` link cleanly
lib: check-deps gtk4.o

gtk4.o: gtk4.strada
	$(STRADA) -M $(GTK4_CFLAGS) gtk4.strada

examples: $(EXAMPLES)

examples/hello$(EXE_EXT): examples/hello.strada gtk4.o
	$(STRADA) $(GTK4_CFLAGS) $< -o $@ $(GTK4_LIBS)

examples/gallery$(EXE_EXT): examples/gallery.strada gtk4.o
	$(STRADA) $(GTK4_CFLAGS) $< -o $@ $(GTK4_LIBS)

examples/todo$(EXE_EXT): examples/todo.strada gtk4.o
	$(STRADA) $(GTK4_CFLAGS) $< -o $@ $(GTK4_LIBS)

tests: $(TESTS)

t/test_gtk4$(EXE_EXT): t/test_gtk4.strada gtk4.o
	$(STRADA) $(GTK4_CFLAGS) $< -o $@ $(GTK4_LIBS)

test: t/test_gtk4$(EXE_EXT)
	./t/test_gtk4$(EXE_EXT)

flags:
	@echo "CFLAGS: $(GTK4_CFLAGS)"
	@echo "LIBS:   $(GTK4_LIBS)"

clean:
	rm -f gtk4.o gtk4.so gtk4.c $(EXAMPLES) $(TESTS)
	rm -f examples/*.c t/*.c
