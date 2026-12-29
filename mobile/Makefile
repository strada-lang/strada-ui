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

.PHONY: all transpile host-test test ios ios-sim-bundle ios-sim-run android android-emu-run clean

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

ios-sim-bundle: ios
	@mkdir -p $(BUILD_DIR)/ios-sim/StradaMobileApp.app
	@cp $(BUILD_DIR)/ios-sim/StradaMobileApp $(BUILD_DIR)/ios-sim/StradaMobileApp.app/StradaMobileApp
	@printf '%s\n' \
		'<?xml version="1.0" encoding="UTF-8"?>' \
		'<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">' \
		'<plist version="1.0"><dict>' \
		'<key>CFBundleExecutable</key><string>StradaMobileApp</string>' \
		'<key>CFBundleIdentifier</key><string>org.strada.mobile</string>' \
		'<key>CFBundleName</key><string>StradaMobileApp</string>' \
		'<key>CFBundlePackageType</key><string>APPL</string>' \
		'<key>CFBundleShortVersionString</key><string>1.0</string>' \
		'<key>CFBundleVersion</key><string>1</string>' \
		'<key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>' \
		'<key>NSPhotoLibraryUsageDescription</key><string>Select photos inside your Strada app.</string>' \
		'<key>NSFaceIDUsageDescription</key><string>Authenticate inside your Strada app.</string>' \
		'</dict></plist>' > $(BUILD_DIR)/ios-sim/StradaMobileApp.app/Info.plist
	@echo "✓ Packaged $(BUILD_DIR)/ios-sim/StradaMobileApp.app"

ios-sim-run: ios-sim-bundle
	xcrun simctl install booted $(BUILD_DIR)/ios-sim/StradaMobileApp.app
	xcrun simctl launch booted org.strada.mobile

android:
	STRADA_SRC="$(STRADA_SRC)" STRADAC="$(STRADAC)" STRADA_LIB="$(STRADA_LIB)" STRADA_RT="$(STRADA_RT)" \
		bash android/build-android.sh

android-emu-run: android
	adb install -r android/app/build/outputs/apk/debug/app-debug.apk
	adb shell am start -n org.strada.mobile/.MainActivity

clean:
	rm -rf $(BUILD_DIR) $(TEST_BIN)
