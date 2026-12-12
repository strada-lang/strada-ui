# Cross-platform Makefile for Strada mobile (iOS + Android) WebView bridge

STRADA_SRC ?= $(shell test -d ../../strada-lang/runtime && echo ../../strada-lang || echo /usr/local/lib/strada)
STRADAC    ?= $(shell test -x $(STRADA_SRC)/stradac && echo $(STRADA_SRC)/stradac || echo stradac)
STRADA_LIB ?= $(STRADA_SRC)/lib
STRADA_RT  ?= $(STRADA_SRC)/runtime
CC         ?= cc

UNAME_S := $(shell uname -s 2>/dev/null || echo Linux)

BUILD_DIR = build
APP_C     = $(BUILD_DIR)/app.c
TEST_BIN  = t/test_mobile

HOST_CFLAGS = -O2 -std=c99 -Wno-unused-variable -Wno-unused-function -Wno-return-type -Wno-unused-value \
              -I$(STRADA_RT) -Iinclude
HOST_LIBS   = -lm -lpthread -ldl

.PHONY: all transpile host-test test ios android clean

all: transpile
ifeq ($(UNAME_S),Darwin)
	@$(MAKE) ios
endif

transpile: $(APP_C)

$(APP_C): strada/app.strada strada/MobileBridge.strada include/strada_mobile.h
	mkdir -p $(BUILD_DIR)
	$(STRADAC) -L strada -L $(STRADA_LIB) strada/app.strada $(APP_C)

$(TEST_BIN): t/test_mobile.c $(APP_C)
	$(CC) $(HOST_CFLAGS) t/test_mobile.c $(APP_C) $(STRADA_RT)/strada_runtime.c \
		-o $(TEST_BIN) $(HOST_LIBS)

host-test: $(TEST_BIN)
	./$(TEST_BIN)

test: host-test
ifeq ($(UNAME_S),Darwin)
	@if xcrun --sdk iphoneos --show-sdk-path >/dev/null 2>&1; then \
		$(MAKE) ios; \
	fi
endif

ios:
	STRADA_SRC="$(STRADA_SRC)" STRADAC="$(STRADAC)" STRADA_LIB="$(STRADA_LIB)" STRADA_RT="$(STRADA_RT)" \
		bash ios/build-ios.sh

android:
	STRADA_SRC="$(STRADA_SRC)" STRADAC="$(STRADAC)" STRADA_LIB="$(STRADA_LIB)" STRADA_RT="$(STRADA_RT)" \
		bash android/build-android.sh

clean:
	rm -rf $(BUILD_DIR) $(TEST_BIN)
