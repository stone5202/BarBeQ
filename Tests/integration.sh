#!/bin/bash
# 整合測試：Tests/integration.sh <輸出資料夾>。從有「輔助使用」權限的終端機執行，選單列要在主螢幕。
set -euo pipefail
cd "$(dirname "$0")/.."; OUT="${1:?要給輸出資料夾}"; mkdir -p "$OUT"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
# 兩份同時管選單列時，要兩邊都不允許才會藏，截圖判斷會全部失準。
! pgrep -x BarBeQ >/dev/null || { echo "請先結束 BarBeQ 再測試。" >&2; exit 1; }
T="$(mktemp -d)"; RUN=$(uuidgen); ID=net.yuchenhome.barbeq.test.$RUN; TARGET=arm64-apple-macos27.0
# 系統只留下「應用程式」資料夾裡的 App，所以測試用的兩個 App 要暫時放進去。
A=/Applications/BarBeQ-Test-$RUN.app B=/Applications/BarBeQ-Target-$RUN.app
trap 'pkill -f "$B" || true; defaults delete $ID >/dev/null 2>&1 || true; /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$A" "$B" >/dev/null 2>&1 || true; rm -rf "$T" "$A" "$B"' EXIT
for name in Test Target; do
    mkdir -p "$T/$name.app/Contents/MacOS"
    plutil -create xml1 "$T/$name.app/Contents/Info.plist"
    plutil -insert CFBundleExecutable -string $name -- "$T/$name.app/Contents/Info.plist"; plutil -insert CFBundlePackageType -string APPL -- "$T/$name.app/Contents/Info.plist"; plutil -insert LSUIElement -bool YES -- "$T/$name.app/Contents/Info.plist"
done
plutil -insert CFBundleIdentifier -string $ID -- "$T/Test.app/Contents/Info.plist"; plutil -insert CFBundleIdentifier -string $ID.target -- "$T/Target.app/Contents/Info.plist"
mkdir "$T/src"; cp Sources/*.swift "$T/src/"; cp Tests/integration.swift "$T/src/main.swift"
xcrun clang -fobjc-arc -target $TARGET -isysroot "$(xcrun --show-sdk-path)" -c Sources/Restriction.m -o "$T/r.o"
xcrun swiftc Tests/target.swift -o "$T/Target.app/Contents/MacOS/Target" &
xcrun swiftc -Onone -F Vendor/Sparkle -framework Sparkle -Xlinker -rpath -Xlinker "$PWD/Vendor/Sparkle" -swift-version 5 -target $TARGET -import-objc-header Sources/Restriction.h -o "$T/Test.app/Contents/MacOS/Test" "$T"/src/*.swift "$T/r.o"; wait
codesign -f -s - "$T/Target.app" 2>/dev/null; codesign -f -s - "$T/Test.app" 2>/dev/null
mv "$T/Test.app" "$A"; mv "$T/Target.app" "$B"
"$A/Contents/MacOS/Test" "$OUT" "$B" "$ID.target"
