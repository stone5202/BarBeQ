#!/bin/bash
# 建置 BarBeQ.app 到 build/。需要 Xcode，只用它的命令列工具。
# 有開發憑證就用它簽，重新建置後「輔助使用」權限才不會失效。
set -euo pipefail
cd "$(dirname "$0")"
if [ -z "${DEVELOPER_DIR:-}" ] && [ -d /Applications/Xcode.app/Contents/Developer ]; then export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer; fi
# 「文件」由 iCloud 管理，會加延伸屬性讓簽章失敗；先在暫存區組好、簽好再搬回來。
STAGE="$(mktemp -d)"; trap 'rm -rf "$STAGE"' EXIT
APP="$STAGE/BarBeQ.app"; TARGET=arm64-apple-macos27.0
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
xcrun clang -O2 -fobjc-arc -target "$TARGET" -isysroot "$(xcrun --show-sdk-path)" -c Sources/Restriction.m -o "$STAGE/Restriction.o"
xcrun swiftc -O -swift-version 5 -target "$TARGET" -file-prefix-map "$PWD=." -module-name BarBeQ -import-objc-header Sources/Restriction.h -o "$APP/Contents/MacOS/BarBeQ" Sources/*.swift "$STAGE/Restriction.o"
cp Info.plist "$APP/Contents/"; cp Resources/AppIcon.icns "$APP/Contents/Resources/"
strip -x "$APP/Contents/MacOS/BarBeQ"; xattr -cr "$APP"
IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning 2>/dev/null | awk '/Apple Development/ {print $2; exit}')}"
codesign --force --sign "${IDENTITY:--}" "$APP" 2>/dev/null
codesign --verify --deep --strict "$APP"
mkdir -p build; rm -rf build/BarBeQ.app; ditto "$APP" build/BarBeQ.app
echo "Built: build/BarBeQ.app"
