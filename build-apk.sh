#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${UANGKU_BUILD_DIR:-$HOME/uangku-mobile-build}"

if [ ! -f "$ROOT/env_uangku" ]; then
  echo "env_uangku tidak ditemukan di $ROOT" >&2
  exit 1
fi
if [ ! -f "$ROOT/release.keystore" ]; then
  echo "release.keystore tidak ditemukan di $ROOT" >&2
  exit 1
fi

if [ -n "${PREFIX:-}" ] && command -v llvm-strip >/dev/null 2>&1; then
  NDK="$(ls -d "$PREFIX/opt/android-sdk/ndk/"* 2>/dev/null | sort -V | tail -n 1 || true)"
  if [ -n "$NDK" ]; then
    BIN="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin"
    for tool in llvm-strip llvm-objcopy; do
      if [ -e "$BIN/$tool" ] && [ ! -e "$BIN/$tool.x86" ]; then
        mv "$BIN/$tool" "$BIN/$tool.x86"
      fi
      ln -sf "$(command -v "$tool")" "$BIN/$tool"
    done
  fi
fi

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"
tar -C "$ROOT" \
  --exclude=.git \
  --exclude=build \
  --exclude=.dart_tool \
  --exclude='*.apk' \
  --exclude='flutter_*.log' \
  -cf - . | tar -C "$BUILD_DIR" -xf -
chmod +x "$BUILD_DIR/android/gradlew"

if [ -n "${PREFIX:-}" ]; then
  AAPT2="$(ls -d "$PREFIX/opt/android-sdk/build-tools/"*/aapt2 2>/dev/null | sort -V | tail -n 1 || true)"
  if [ -n "$AAPT2" ]; then
    printf '\nandroid.aapt2FromMavenOverride=%s\n' "$AAPT2" >> "$BUILD_DIR/android/gradle.properties"
  fi
fi

set -a
. "$ROOT/env_uangku"
set +a

(
  cd "$BUILD_DIR"
  flutter pub get
  flutter build apk --release --split-per-abi \
    --target-platform android-arm,android-arm64
)

OUT="$BUILD_DIR/build/app/outputs/flutter-apk"
cp "$OUT/app-armeabi-v7a-release.apk" "$ROOT/uangku-arm32-release.apk"
cp "$OUT/app-arm64-v8a-release.apk" "$ROOT/uangku-arm64-release.apk"
rm -f "$ROOT/uangku-release.apk" "$ROOT/uangku-release.apk.sha256"
sha256sum "$ROOT/uangku-arm32-release.apk" | tee "$ROOT/uangku-arm32-release.apk.sha256"
sha256sum "$ROOT/uangku-arm64-release.apk" | tee "$ROOT/uangku-arm64-release.apk.sha256"
echo "APK arm32: $ROOT/uangku-arm32-release.apk"
echo "APK arm64: $ROOT/uangku-arm64-release.apk"
