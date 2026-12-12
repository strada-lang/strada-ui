#!/usr/bin/env bash
# Standalone Android NDK cross-compile script (arm64-v8a + x86_64)
# Produces build/android/jniLibs/{arm64-v8a,x86_64}/libstrada_app.so
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MOBILE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
STRADA_SRC="${STRADA_SRC:-$(cd "$MOBILE_DIR/../.." && pwd)/strada-lang}"
STRADAC="${STRADAC:-$STRADA_SRC/stradac}"
STRADA_LIB="${STRADA_LIB:-$STRADA_SRC/lib}"
STRADA_RT="${STRADA_RT:-$STRADA_SRC/runtime}"
API_LEVEL="${ANDROID_API:-24}"

NDK="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
if [ -z "$NDK" ] && [ -d "$HOME/Library/Android/sdk/ndk" ]; then
    NDK="$(ls -d "$HOME/Library/Android/sdk/ndk/"* 2>/dev/null | sort -V | tail -n 1 || true)"
fi
if [ -z "$NDK" ] || [ ! -d "$NDK" ]; then
    echo "Error: Android NDK not found. Set ANDROID_NDK_HOME to your NDK directory." >&2
    exit 1
fi

HOST_TAG="$(uname -s | tr '[:upper:]' '[:lower:]')-$(uname -m)"
TOOLCHAIN="$NDK/toolchains/llvm/prebuilt/$HOST_TAG"
if [ ! -d "$TOOLCHAIN" ]; then
    TOOLCHAIN="$(ls -d "$NDK/toolchains/llvm/prebuilt/"* | head -n 1)"
fi

BUILD_DIR="$MOBILE_DIR/build"
mkdir -p "$BUILD_DIR"

echo "==> Transpiling Strada app to portable C..."
"$STRADAC" -L "$MOBILE_DIR/strada" -L "$STRADA_LIB" \
    "$MOBILE_DIR/strada/app.strada" "$BUILD_DIR/app.c"

build_abi() {
    local abi="$1"
    local triple="$2"
    local cc="$TOOLCHAIN/bin/${triple}${API_LEVEL}-clang"
    local outdir="$BUILD_DIR/android/jniLibs/$abi"
    mkdir -p "$outdir"
    echo "==> Building libstrada_app.so for Android $abi (API $API_LEVEL)..."
    "$cc" -shared -fPIC -O2 -std=c99 \
        -Wno-unused-variable -Wno-unused-function -Wno-return-type -Wno-unused-value \
        -I"$STRADA_RT" -I"$MOBILE_DIR/include" \
        "$BUILD_DIR/app.c" \
        "$STRADA_RT/strada_runtime.c" \
        "$SCRIPT_DIR/jni/strada_jni.c" \
        -lm -ldl -llog \
        -o "$outdir/libstrada_app.so"
}

build_abi "arm64-v8a" "aarch64-linux-android"
build_abi "x86_64"    "x86_64-linux-android"

echo "✓ Built Android JNI shared libraries in $BUILD_DIR/android/jniLibs/"
