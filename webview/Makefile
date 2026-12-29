# Cross-platform Makefile for Strada webview bindings
# Supports macOS (WKWebView/Cocoa), Linux (WebKitGTK), and Windows (MSYS2/MinGW64 + WebView2)

STRADA ?= strada
CXX    ?= c++
AR     ?= ar

WEBVIEW_DIR ?= vendor/webview
WEBVIEW_INC ?= $(WEBVIEW_DIR)/core/include
WEBVIEW_SRC ?= $(WEBVIEW_DIR)/core/src/webview.cc
WEBVIEW_A   ?= build/libwebview.a

UNAME_S := $(shell uname -s 2>/dev/null || echo Windows)

ifeq ($(UNAME_S),Darwin)
    WEBVIEW_CXXFLAGS = -std=c++14 -O2 -DWEBVIEW_STATIC -I$(WEBVIEW_INC)
    WEBVIEW_CFLAGS   = -DWEBVIEW_STATIC -I$(WEBVIEW_INC)
    WEBVIEW_LDFLAGS  = $(WEBVIEW_A) -Wl,-framework,WebKit -Wl,-framework,Cocoa -lc++ -ldl
    EXE_EXT          =
else ifneq (,$(findstring MINGW,$(UNAME_S))$(findstring MSYS,$(UNAME_S))$(findstring CYGWIN,$(UNAME_S)))
    WEBVIEW_CXXFLAGS = -std=c++14 -O2 -DWEBVIEW_STATIC -I$(WEBVIEW_INC)
    WEBVIEW_CFLAGS   = -DWEBVIEW_STATIC -I$(WEBVIEW_INC)
    WEBVIEW_LDFLAGS  = $(WEBVIEW_A) -ladvapi32 -lole32 -lshell32 -lshlwapi -luser32 -lversion -lstdc++
    EXE_EXT          = .exe
else
    # Linux / BSD: auto-detect WebKitGTK 6.0 (GTK 4) or WebKit2GTK 4.1/4.0 (GTK 3)
    WK_PKG := $(shell pkg-config --exists gtk4 webkitgtk-6.0 && echo "gtk4 webkitgtk-6.0" || \
                      (pkg-config --exists gtk+-3.0 webkit2gtk-4.1 && echo "gtk+-3.0 webkit2gtk-4.1" || \
                       echo "gtk+-3.0 webkit2gtk-4.0"))
    WK_CFLAGS := $(shell pkg-config --cflags $(WK_PKG) 2>/dev/null)
    WK_LIBS   := $(shell pkg-config --libs $(WK_PKG) 2>/dev/null)
    WEBVIEW_CXXFLAGS = -std=c++14 -O2 -DWEBVIEW_STATIC -I$(WEBVIEW_INC) $(WK_CFLAGS)
    WEBVIEW_CFLAGS   = -DWEBVIEW_STATIC -I$(WEBVIEW_INC)
    WEBVIEW_LDFLAGS  = $(WEBVIEW_A) $(WK_LIBS) -lstdc++ -ldl
    EXE_EXT          =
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

EXAMPLES = examples/hello$(EXE_EXT) examples/notes$(EXE_EXT) examples/arcade$(EXE_EXT)
TESTS    = t/test_webview$(EXE_EXT)

.PHONY: all deps lib examples tests test clean distclean flags

all: lib examples

deps: $(WEBVIEW_A)

$(WEBVIEW_SRC):
	mkdir -p $(dir $(WEBVIEW_DIR))
	git clone --depth 1 https://github.com/webview/webview.git $(WEBVIEW_DIR)

$(WEBVIEW_A): $(WEBVIEW_SRC) menu_macos.mm menu_stub.cc
	mkdir -p build
	$(CXX) $(WEBVIEW_CXXFLAGS) -c $(WEBVIEW_SRC) -o build/webview.o
ifeq ($(UNAME_S),Darwin)
	$(CXX) -std=c++14 -O2 -ObjC++ -c menu_macos.mm -o build/webview_menu.o
else
	$(CXX) -std=c++14 -O2 -c menu_stub.cc -o build/webview_menu.o
endif
	$(AR) rcs $(WEBVIEW_A) build/webview.o build/webview_menu.o

# Build sibling WebView.o so programs using `use StradaGUI::WebView;` link cleanly
MODULE = StradaGUI/WebView

lib: $(MODULE).o

$(MODULE).o: $(MODULE).strada $(WEBVIEW_A)
	$(STRADA) -M $(WEBVIEW_CFLAGS) $< -o $@

examples: $(EXAMPLES)

examples/hello$(EXE_EXT): examples/hello.strada $(MODULE).o $(WEBVIEW_A)
	$(STRADA) -L . $(WEBVIEW_CFLAGS) $< -o $@ $(WEBVIEW_LDFLAGS)

examples/notes$(EXE_EXT): examples/notes.strada $(MODULE).o $(WEBVIEW_A)
	$(STRADA) -L . $(WEBVIEW_CFLAGS) $< -o $@ $(WEBVIEW_LDFLAGS)

examples/arcade$(EXE_EXT): examples/arcade.strada $(MODULE).o $(WEBVIEW_A)
	$(STRADA) -L . $(WEBVIEW_CFLAGS) $< -o $@ $(WEBVIEW_LDFLAGS)

tests: $(TESTS)

t/test_webview$(EXE_EXT): t/test_webview.strada $(MODULE).o $(WEBVIEW_A)
	$(STRADA) -L . $(WEBVIEW_CFLAGS) $< -o $@ $(WEBVIEW_LDFLAGS)

test: t/test_webview$(EXE_EXT)
	./t/test_webview$(EXE_EXT)

flags:
	@echo "CFLAGS:  $(WEBVIEW_CFLAGS)"
	@echo "LDFLAGS: $(WEBVIEW_LDFLAGS)"

clean:
	rm -f $(MODULE).o $(EXAMPLES) $(TESTS)
	rm -f examples/*.c t/*.c

distclean: clean
	rm -rf build
