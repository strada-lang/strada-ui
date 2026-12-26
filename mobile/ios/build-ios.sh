#!/usr/bin/env bash
# Cross-compile a Strada mobile app + runtime into:
#   build/ios-device/libstrada_app.a  (arm64 iPhone/iPad)
#   build/ios-sim/libstrada_app.a     (arm64 iOS Simulator)
#   build/StradaApp.xcframework       (ready to drag into Xcode)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MOBILE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
STRADA_SRC="${STRADA_SRC:-$(cd "$MOBILE_DIR/../.." && pwd)/strada-lang}"
STRADAC="${STRADAC:-$STRADA_SRC/stradac}"
STRADA_LIB="${STRADA_LIB:-$STRADA_SRC/lib}"
STRADA_RT="${STRADA_RT:-$STRADA_SRC/runtime}"
IOS_MIN="${IOS_MIN:-15.0}"

BUILD_DIR="$MOBILE_DIR/build"
mkdir -p "$BUILD_DIR/ios-device" "$BUILD_DIR/ios-sim"

echo "==> Transpiling Strada app to portable C..."
"$STRADAC" -L "$MOBILE_DIR/strada" -L "$STRADA_LIB" \
    "$MOBILE_DIR/strada/app.strada" "$BUILD_DIR/app.c"

COMMON_CFLAGS=(
    -O2 -std=c99
    -Wno-unused-variable -Wno-unused-function -Wno-return-type -Wno-unused-value
    -I"$STRADA_RT"
    -I"$MOBILE_DIR/include"
)

echo "==> Compiling for iOS Device (arm64, iphoneos, min iOS $IOS_MIN)..."
xcrun --sdk iphoneos clang -arch arm64 -mios-version-min="$IOS_MIN" "${COMMON_CFLAGS[@]}" \
    -c "$STRADA_RT/strada_runtime.c" -o "$BUILD_DIR/ios-device/strada_runtime.o"
xcrun --sdk iphoneos clang -arch arm64 -mios-version-min="$IOS_MIN" "${COMMON_CFLAGS[@]}" \
    -c "$BUILD_DIR/app.c" -o "$BUILD_DIR/ios-device/app.o"
libtool -static -o "$BUILD_DIR/ios-device/libstrada_app.a" \
    "$BUILD_DIR/ios-device/strada_runtime.o" "$BUILD_DIR/ios-device/app.o"

echo "==> Compiling for iOS Simulator (arm64, iphonesimulator, min iOS $IOS_MIN)..."
xcrun --sdk iphonesimulator clang -arch arm64 -mios-simulator-version-min="$IOS_MIN" "${COMMON_CFLAGS[@]}" \
    -c "$STRADA_RT/strada_runtime.c" -o "$BUILD_DIR/ios-sim/strada_runtime.o"
xcrun --sdk iphonesimulator clang -arch arm64 -mios-simulator-version-min="$IOS_MIN" "${COMMON_CFLAGS[@]}" \
    -c "$BUILD_DIR/app.c" -o "$BUILD_DIR/ios-sim/app.o"
libtool -static -o "$BUILD_DIR/ios-sim/libstrada_app.a" \
    "$BUILD_DIR/ios-sim/strada_runtime.o" "$BUILD_DIR/ios-sim/app.o"

echo "==> Packaging StradaApp.xcframework..."
rm -rf "$BUILD_DIR/StradaApp.xcframework"
if ! xcodebuild -create-xcframework \
    -library "$BUILD_DIR/ios-device/libstrada_app.a" -headers "$MOBILE_DIR/include" \
    -library "$BUILD_DIR/ios-sim/libstrada_app.a"    -headers "$MOBILE_DIR/include" \
    -output "$BUILD_DIR/StradaApp.xcframework" >/dev/null 2>&1; then
    echo "    (xcodebuild unavailable; assembling XCFramework layout directly)"
    mkdir -p "$BUILD_DIR/StradaApp.xcframework/ios-arm64/Headers" \
             "$BUILD_DIR/StradaApp.xcframework/ios-arm64-simulator/Headers"
    cp "$BUILD_DIR/ios-device/libstrada_app.a" "$BUILD_DIR/StradaApp.xcframework/ios-arm64/"
    cp "$MOBILE_DIR/include/"*.h "$BUILD_DIR/StradaApp.xcframework/ios-arm64/Headers/"
    cp "$BUILD_DIR/ios-sim/libstrada_app.a" "$BUILD_DIR/StradaApp.xcframework/ios-arm64-simulator/"
    cp "$MOBILE_DIR/include/"*.h "$BUILD_DIR/StradaApp.xcframework/ios-arm64-simulator/Headers/"
    cat > "$BUILD_DIR/StradaApp.xcframework/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>AvailableLibraries</key>
	<array>
		<dict>
			<key>BinaryPath</key>
			<string>libstrada_app.a</string>
			<key>HeadersPath</key>
			<string>Headers</string>
			<key>LibraryIdentifier</key>
			<string>ios-arm64</string>
			<key>LibraryPath</key>
			<string>libstrada_app.a</string>
			<key>SupportedArchitectures</key>
			<array>
				<string>arm64</string>
			</array>
			<key>SupportedPlatform</key>
			<string>ios</string>
		</dict>
		<dict>
			<key>BinaryPath</key>
			<string>libstrada_app.a</string>
			<key>HeadersPath</key>
			<string>Headers</string>
			<key>LibraryIdentifier</key>
			<string>ios-arm64-simulator</string>
			<key>LibraryPath</key>
			<string>libstrada_app.a</string>
			<key>SupportedArchitectures</key>
			<array>
				<string>arm64</string>
			</array>
			<key>SupportedPlatform</key>
			<string>ios</string>
			<key>SupportedPlatformVariant</key>
			<string>simulator</string>
		</dict>
	</array>
	<key>CFBundlePackageType</key>
	<string>XFWK</string>
	<key>XCFrameworkFormatVersion</key>
	<string>1.0</string>
</dict>
</plist>
EOF
fi

echo "==> Verifying SwiftUI + WKWebView app links cleanly against iOS Simulator library..."
SDK_SIM="$(xcrun --sdk iphonesimulator --show-sdk-path)"
xcrun --sdk iphonesimulator swiftc \
    -parse-as-library \
    -target "arm64-apple-ios${IOS_MIN}-simulator" \
    -sdk "$SDK_SIM" \
    -import-objc-header "$SCRIPT_DIR/StradaApp-Bridging-Header.h" \
    -I "$MOBILE_DIR/include" \
    "$SCRIPT_DIR/StradaMobileApp.swift" \
    "$BUILD_DIR/ios-sim/libstrada_app.a" \
    -framework SwiftUI -framework WebKit -framework UIKit \
    -framework Security -framework LocalAuthentication -framework PhotosUI -framework UserNotifications \
    -o "$BUILD_DIR/ios-sim/StradaMobileApp"

echo "✓ Built iOS device + simulator libraries, StradaApp.xcframework, and linked StradaMobileApp!"
