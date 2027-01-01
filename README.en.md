# BarBeQ 0.1.1

[繁體中文](README.md)

BarBeQ keeps frequently used icons in the macOS menu bar and tucks the rest behind a skewer. The interface is in Traditional Chinese.

| Action | Result |
| --- | --- |
| Click the skewer | Expand or collapse tucked-away icons |
| Option-click | Toggle all icons, including hidden ones |
| Right-click | Open settings or access a tucked-away item |

Set keyboard shortcuts, expand on hover, collapse automatically, or launch at login. Switch profiles manually or based on displays, power source, or a specific app.

[Download 0.1.1](https://github.com/stone5202/BarBeQ/releases/download/v0.1.1/BarBeQ.zip) · [Changelog](CHANGELOG.en.md)

Quit 0.1 if it is running, unzip the download and move BarBeQ to Applications before opening it. The public build is ad hoc signed and has not been notarized by Apple.

## Build and install

Requires Apple silicon, macOS 27.0 or later and Xcode with the macOS 27.3 SDK or later.

```sh
git clone https://github.com/stone5202/BarBeQ.git
cd BarBeQ
./build.sh
```

Move `build/BarBeQ.app` to `/Applications` before opening it. In 圖示 (Icons), click 允許… to request Accessibility access for all apps or click ? for manual instructions. On macOS 27.3 and later, you can grant access to selected apps only. The build script uses an Apple Development identity when available and falls back to ad hoc signing.

## Updates

Enable daily GitHub checks in Settings → About (設定 → 關於). Checks are off by default. To check manually, right-click the skewer and select 檢查更新…. Confirm to download, verify, install and relaunch. Users of 0.1 must upgrade manually once.

Updates use [Sparkle 2.11.1](Vendor/Sparkle/LICENSE). To publish, increment the version and build in Info.plist, run `SIGN_IDENTITY=- ./build.sh` and then `python3 -I tools/make-appcast.py`. Attach both `build/BarBeQ.zip` and `build/appcast.xml` to the matching latest stable GitHub release. Forks should use their own bundle ID, keys and update URLs.

## Known limitations

Version 0.1.1 uses the private `MenuBarClientCore` framework. A macOS update may break it. While restrictions are active, macOS may also hide Now Playing and icons from apps outside `/Applications` and `/System`. Quit BarBeQ to lift the restrictions.

Icons from the same app are grouped together. The clock and Control Center cannot be hidden.

## Rule tests

```sh
mkdir -p build
swiftc -swift-version 5 Sources/Rules.swift Tests/main.swift -o build/rules
./build/rules
```

Review the separate integration script before running it. It captures screenshots, changes the menu bar and temporarily installs two uniquely named test apps in /Applications.

[License](LICENSE)
