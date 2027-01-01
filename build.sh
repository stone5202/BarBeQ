#!/bin/bash
# 建置 BarBeQ.app 到 build/。需要 Xcode，只用它的命令列工具。
# 有開發憑證就用它簽，重新建置後「輔助使用」權限才不會失效。
# 公開版用固定的自簽憑證，更新後權限才會保留：SIGN_IDENTITY="BarBeQ Release Signing" ./build.sh
set -euo pipefail
cd "$(dirname "$0")"
if [ -z "${DEVELOPER_DIR:-}" ] && [ -d /Applications/Xcode.app/Contents/Developer ]; then export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer; fi
# 「文件」由 iCloud 管理，會加延伸屬性讓簽章失敗；先在暫存區組好、簽好再搬回來。
STAGE="$(mktemp -d)"; trap 'rm -rf "$STAGE"' EXIT
APP="$STAGE/BarBeQ.app"; TARGET=arm64-apple-macos27.0
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
xcrun clang -O2 -fobjc-arc -target "$TARGET" -isysroot "$(xcrun --show-sdk-path)" -c Sources/Restriction.m -o "$STAGE/Restriction.o"
# 更新用的 Sparkle：只留 Apple 晶片、用得到的語言；App 不在沙盒裡，不需要它的 XPC 服務。
SPARKLE="$APP/Contents/Frameworks/Sparkle.framework"
mkdir -p "$APP/Contents/Frameworks"
ditto --norsrc --noextattr Vendor/Sparkle/Sparkle.framework "$SPARKLE"
rm -rf "$SPARKLE"/{Headers,PrivateHeaders,Modules,XPCServices} "$SPARKLE"/Versions/B/{Headers,PrivateHeaders,Modules,XPCServices}
find "$SPARKLE/Versions/B" -name '*.lproj' ! -name Base.lproj ! -name en.lproj ! -name zh_TW.lproj -prune -exec rm -rf {} +
for file in "$SPARKLE/Versions/B/"{Sparkle,Autoupdate,Updater.app/Contents/MacOS/Updater}; do lipo "$file" -thin arm64 -output "$file"; done
cp Vendor/Sparkle/LICENSE "$APP/Contents/Resources/Sparkle-License.txt"
xcrun swiftc -F Vendor/Sparkle -framework Sparkle -Xlinker -rpath -Xlinker @executable_path/../Frameworks -O -swift-version 5 -target "$TARGET" -file-prefix-map "$PWD=." -module-name BarBeQ -import-objc-header Sources/Restriction.h -o "$APP/Contents/MacOS/BarBeQ" Sources/*.swift "$STAGE/Restriction.o"
cp Info.plist "$APP/Contents/"; cp Resources/AppIcon.icns "$APP/Contents/Resources/"
strip -x "$APP/Contents/MacOS/BarBeQ"; xattr -cr "$APP"
IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning 2>/dev/null | awk '/Apple Development/ {print $2; exit}')}"
IDENTITY="${IDENTITY:--}"
codesign --force --sign "$IDENTITY" "$SPARKLE/Versions/B/Autoupdate" "$SPARKLE/Versions/B/Updater.app" "$SPARKLE" 2>/dev/null
codesign --force --sign "$IDENTITY" "$APP" 2>/dev/null
codesign --verify --deep --strict "$APP"
mkdir -p build; rm -rf build/BarBeQ.app; ditto "$APP" build/BarBeQ.app
echo "Built: build/BarBeQ.app"
