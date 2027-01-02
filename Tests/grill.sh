#!/bin/bash
cd "$(dirname "$0")/.." || exit 1
set -eu
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
mkdir -p build/grill
cp Tests/grill.swift build/grill/main.swift
xcrun clang -fobjc-arc -target arm64-apple-macos27.0 -isysroot "$(xcrun --show-sdk-path)" -c Sources/Restriction.m -o build/grill/r.o
xcrun swiftc -F Vendor/Sparkle -framework Sparkle -Xlinker -rpath -Xlinker "$PWD/Vendor/Sparkle" -swift-version 5 -target arm64-apple-macos27.0 -import-objc-header Sources/Restriction.h -o build/grill/Test Sources/[A-Z]*.swift build/grill/main.swift build/grill/r.o
build/grill/Test build/grill

# 額外的 AX 測試只會操作本次啟動的測試 App，需終端機擁有輔助使用權限。
if [[ "${1:-}" == "--menu" ]]; then
    root="$(mktemp -d)"
    fixture="$(mktemp -d /Applications/BarBeQ-GrillTest.XXXXXX)"
    bundle="$fixture/GrillTarget.app"
    cleanup() {
        if [[ -n "${pid:-}" ]]; then
            kill "$pid" 2>/dev/null || true
            wait "$pid" 2>/dev/null || true
        fi
        rm -rf "$root" "$fixture"
    }
    trap cleanup EXIT
    id="net.yuchenhome.barbeq.fixture.$(uuidgen)"
    mkdir -p "$bundle/Contents/MacOS"
    plist="$bundle/Contents/Info.plist"
    plutil -create xml1 "$plist"
    plutil -insert CFBundleIdentifier -string "$id" -- "$plist"
    plutil -insert CFBundleExecutable -string GrillTarget -- "$plist"
    plutil -insert CFBundlePackageType -string APPL -- "$plist"
    plutil -insert LSUIElement -bool YES -- "$plist"
    xcrun swiftc Tests/grill-target.swift -o "$bundle/Contents/MacOS/GrillTarget"
    codesign -f -s - "$bundle"
    "$bundle/Contents/MacOS/GrillTarget" "$root/result" &
    pid=$!
    sleep 4
    build/grill/Test --menu "$id" "$root/result"
fi
