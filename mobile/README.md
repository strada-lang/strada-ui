# Strada Mobile (iOS & Android)

Cross-compile Strada applications AOT to native `arm64` C libraries for **iPhone/iPad (iOS)** and **Android**, hosted inside a native WebView (`WKWebView` on iOS, `android.webkit.WebView` on Android) with a shared JSON-RPC bridge.

- **100% App Store compliant on iOS:** Strada compiles AOT to native `arm64` machine code via Apple Clang — no JIT, no `system`/`fork`/`popen`.
- **Single Strada codebase:** [strada/app.strada](strada/app.strada) + [strada/MobileBridge.strada](strada/MobileBridge.strada) compile to the exact same C ABI ([include/strada_mobile.h](include/strada_mobile.h)) used on iOS, Android, and desktop tests.

## Architecture

```
WebView JS:  await window.stradaCall("addNote", "Buy milk", "Today")
                 │                              │
                 ▼ (iOS)                        ▼ (Android)
   Swift WKScriptMessageHandler        Kotlin @JavascriptInterface + JNI
                 │                              │
                 └──────────► C ABI ◄───────────┘
                     strada_mobile_rpc(method, args_json)
                                │
                                ▼
                   Compiled Strada (app.c + strada_runtime.c)
```

## Quick Start

```bash
# Run the native C host test suite (exercises init, HTML, and all JSON-RPC calls)
make host-test

# Build iOS device + simulator arm64 static libraries, StradaApp.xcframework,
# and verify linking StradaMobileApp.swift against the iOS Simulator SDK (macOS + Xcode)
make ios

# Build Android arm64-v8a + x86_64 JNI shared libraries (requires Android NDK)
ANDROID_NDK_HOME=/path/to/ndk make android
```

## Using in Xcode (iOS)

1. Run `make ios` to generate `build/StradaApp.xcframework`.
2. Create an iOS App project in Xcode (SwiftUI lifecycle).
3. Drag `build/StradaApp.xcframework` into **Frameworks, Libraries, and Embedded Content** (set to *Do Not Embed* — it is a static library).
4. Add [ios/StradaMobileApp.swift](ios/StradaMobileApp.swift) and set **Objective-C Bridging Header** to `ios/StradaApp-Bridging-Header.h` (with `include/` in **Header Search Paths**).
5. Run on iOS Simulator or a physical iPhone!

## Using in Android Studio (Android)

1. Run `make transpile` to generate `build/app.c` (or run `make android` to build standalone `libstrada_app.so` binaries into `build/android/jniLibs/`).
2. Open [android/](android/) in Android Studio (Gradle invokes [android/jni/CMakeLists.txt](android/jni/CMakeLists.txt) to compile `app.c`, `strada_runtime.c`, and `strada_jni.c` into `libstrada_app.so`).
3. Run on an Android Emulator or device!

## Writing Your Own Mobile App in Strada

Edit [strada/app.strada](strada/app.strada):

```strada
package MobileApp;

func setup() void {
    MobileBridge::register("greet", func (scalar $args) scalar {
        return { "msg" => "Hello, " . $args->[0] . "!" };
    });

    MobileBridge::set_html("<!doctype html>...");
}
```
