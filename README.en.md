# BarBeQ 0.1

[繁體中文](README.md)

BarBeQ keeps frequently used icons in the macOS menu bar and tucks the rest behind a skewer. The interface is in Traditional Chinese.

| Action | Result |
| --- | --- |
| Click the skewer | Expand or collapse tucked-away icons |
| Option-click | Toggle all icons, including hidden ones |
| Right-click | Open settings or access a tucked-away item |

Set keyboard shortcuts, expand on hover, collapse automatically, or launch at login. Switch profiles manually or based on displays, power source, or a specific app.

## Build and install

Requires Apple silicon, macOS 27.0 or later and Xcode with the corresponding SDK.

```sh
git clone --branch v0.1 https://github.com/stone5202/BarBeQ.git
cd BarBeQ
./build.sh
```

Move `build/BarBeQ.app` to `/Applications` before opening it. Grant Accessibility access in System Settings → Privacy & Security so BarBeQ can list menu bar items. The build script uses an Apple Development identity when available and falls back to ad hoc signing.

## Known limitations

Version 0.1 uses the private `MenuBarClientCore` framework. A macOS update may break it. While restrictions are active, macOS may also hide Now Playing and icons from apps outside `/Applications` and `/System`. Quit BarBeQ to lift the restrictions.

Icons from the same app are grouped together. The clock and Control Center cannot be hidden.

## Rule tests

```sh
mkdir -p build
swiftc -swift-version 5 Sources/Rules.swift Tests/main.swift -o build/rules
./build/rules
```

Review the separate integration script before running it. It captures screenshots, changes the menu bar and removes and recreates BarBeQ-Test.app and BarBeQ-Target.app in /Applications.

[License](LICENSE)
