# BarBeQ

<p align="center">
  <a href="README.md">繁體中文</a> · <strong>English</strong>
</p>

<p align="center">
  <img src="docs/screenshots/icon.png" width="128" alt="BarBeQ skewer icon">
</p>

Keep the icons you use every day in the Mac menu bar. Tuck the rest behind a skewer, click to reveal them and let BarBeQ put them away again.

> Current version 0.1.1 (beta) · Interface in Traditional Chinese

[Download BarBeQ.dmg](https://github.com/stone5202/BarBeQ/releases/download/v0.1.1/BarBeQ.dmg) · [Changelog](CHANGELOG.en.md)

## Screenshots

<p align="center">
  <img src="docs/screenshots/items.png" width="80%" alt="Icon visibility for apps and system items by profile">
</p>
<p align="center">
  <img src="docs/screenshots/behavior.png" width="80%" alt="Hover, automatic collapse and keyboard shortcuts">
</p>

## Download and use

Upgrading from 0.1? Quit BarBeQ first, then choose Replace when copying the app to Applications.

1. Download [BarBeQ.dmg](https://github.com/stone5202/BarBeQ/releases/download/v0.1.1/BarBeQ.dmg) from [Releases](https://github.com/stone5202/BarBeQ/releases/latest). Open it, drag BarBeQ to Applications, then eject the BarBeQ disk.
2. Open BarBeQ from Applications. The public build is ad hoc signed and has not been notarized by Apple. If macOS blocks it, verify the download source before choosing System Settings → Privacy & Security → Open Anyway.
3. In 圖示 (Icons), click 允許… to grant Accessibility access so BarBeQ can list menu bar apps. Click ? for manual instructions.

Requires macOS 27.0 or later on Apple silicon. The interface is in Traditional Chinese.

## Features

**Organize the menu bar**
- Choose 顯示 to keep an icon visible, 收起 to reveal it with a click on the skewer, or 隱藏 to show it only when you Option-click the skewer.
- Right-click the skewer to open a tucked-away item directly or go to Settings.

**Reveal icons**
- Expand on hover and collapse after 5, 10 or 30 seconds, or keep the icons open.
- Set separate shortcuts for toggling tucked-away icons and showing everything. You can also launch BarBeQ at login.

**Profiles**
- For example, keep Displays tucked away until you connect an external monitor.
- Switch profiles manually or let BarBeQ switch based on the display, power source or a specific app.

**Updates**

Enable daily GitHub checks in Settings → About (設定 → 關於). Checks are off by default. To check manually, right-click the skewer and select 檢查更新…. Confirm to download, verify, install and relaunch. Users of 0.1 must upgrade manually once.

## Known limitations

- Version 0.1.1 uses the private `MenuBarClientCore` framework. A macOS update may break it. While restrictions are active, macOS may also hide Now Playing and icons from apps outside `/Applications` and `/System`. Quit BarBeQ to lift the restrictions.
- Icons from the same app are grouped together. The clock and Control Center cannot be hidden.

## Build from source

Requires Xcode with the macOS 27.3 SDK or later. Sparkle is included.

```sh
git clone https://github.com/stone5202/BarBeQ.git
cd BarBeQ
./build.sh
```

Move `build/BarBeQ.app` to `/Applications` before opening it. The build uses an Apple Development identity when available and falls back to ad hoc signing.

Updates use [Sparkle 2.11.1](Vendor/Sparkle/LICENSE). To publish, increment the version and build in Info.plist, run `SIGN_IDENTITY=- ./build.sh` and then `python3 -I tools/make-appcast.py`. Attach both `build/BarBeQ.dmg` and `build/appcast.xml` to the matching latest GitHub release. Forks should use their own bundle ID, keys and update URLs. Creating the DMG may prompt for permission to control Finder.

### Rule tests

```sh
mkdir -p build
swiftc -swift-version 5 Sources/Rules.swift Tests/main.swift -o build/rules
./build/rules
```

Review the separate integration script before running it. It captures screenshots, changes the menu bar and temporarily installs two uniquely named test apps in /Applications.

## License

BarBeQ is released under the [MIT License](LICENSE). Updates use [Sparkle 2.11.1](Vendor/Sparkle/LICENSE).
