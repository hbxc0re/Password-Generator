#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/Password Generator.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

if [[ -z "${DEVELOPER_DIR:-}" && -d "/Applications/Xcode.app/Contents/Developer" ]]; then
    export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
fi

export TMPDIR="${TMPDIR:-/tmp}"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-/tmp/clang-cache}"
mkdir -p "$CLANG_MODULE_CACHE_PATH"

echo "==> Building Go password core (sethvargo/go-password)..."
mkdir -p "$ROOT_DIR/Sources/CGoPassword/include" "$ROOT_DIR/Sources/CGoPassword/lib"
GOCACHE="${GOCACHE:-/tmp/go-build}" \
GOTMPDIR="${GOTMPDIR:-/tmp/go-tmp}" \
CGO_ENABLED=1 \
CGO_CFLAGS="-mmacosx-version-min=14.0" \
CGO_LDFLAGS="-mmacosx-version-min=14.0" \
    go -C "$ROOT_DIR/go-core" build -buildmode=c-archive -o ../Sources/CGoPassword/lib/libgopassword.a .
mv "$ROOT_DIR/Sources/CGoPassword/lib/libgopassword.h" "$ROOT_DIR/Sources/CGoPassword/include/libgopassword.h"

echo "==> Building PasswordGenerator (release)..."
swift build --package-path "$ROOT_DIR" --scratch-path "$ROOT_DIR/.build" --disable-sandbox -c release "$@"

BIN_DIR="$(swift build --package-path "$ROOT_DIR" --scratch-path "$ROOT_DIR/.build" --disable-sandbox -c release "$@" --show-bin-path)"
BIN_PATH="$BIN_DIR/PasswordGenerator"

if [[ ! -x "$BIN_PATH" ]]; then
    echo "Error: compiled binary not found at $BIN_PATH" >&2
    exit 1
fi

echo "==> Packaging Password Generator.app..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$BIN_PATH" "$MACOS_DIR/PasswordGenerator"
cp "$ROOT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

echo "==> Generating AppIcon.icns..."
swift "$ROOT_DIR/scripts/generate_icon.swift" "$RESOURCES_DIR/AppIcon.icns"

echo "==> Ad-hoc code signing Password Generator.app..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "==> Done! App bundle created at:"
echo "    $APP_BUNDLE"
