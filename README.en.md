<p align="center">
  <img src="docs/screenshots/icon.png" width="128" alt="BarBeQ skewer icon">
</p>

<h1 align="center">BarBeQ</h1>

<p align="center">
  <strong>Let your bar be cute.</strong><br>
  Put your crowded menu bar on a skewer, and click it when you need something.
</p>

<p align="center">
  <a href="https://github.com/stone5202/BarBeQ/releases/latest/download/BarBeQ.dmg"><strong>Download BarBeQ.dmg</strong></a>
  · <a href="CHANGELOG.en.md">Changelog</a>
  · <a href="README.md">繁體中文</a>
</p>

<p align="center">
  <sub>0.2.0 beta · macOS 27 or later · Apple silicon · Interface in Traditional Chinese · Free, MIT License</sub>
</p>

<p align="center">
  <img src="docs/screenshots/items.png" width="700" alt="Icons pane where every app and system icon can be shown, tucked away or hidden">
</p>

## Why BarBeQ?

**Bar** is the menu bar at the top of your Mac. **Be Q** is *be cute*.

The more apps you install, the more crowded that bar gets. BarBeQ threads them onto a skewer: one little kebab stays out, the rest wait their turn, and your bar looks tidy and cute.

## Pick how well done

Every icon gets one of three settings:

| Setting | When you see it | Good for |
|---|---|---|
| **顯示** (Show) | Always | Things you check daily, like battery and Wi‑Fi |
| **收起** (Tuck away) | Click the skewer | Things you use now and then, like a VPN or cloud drive |
| **隱藏** (Hide) | Hold <kbd>⌥</kbd> and click the skewer | Things you never touch but need running |

No cleaning up afterwards. The icons tuck themselves away after a few seconds.

## Features

**Open**
- Click the skewer to reveal icons, and click again to put them back. You can also set shortcuts or reveal them by resting the pointer on the menu bar.
- Right-click the skewer to open a tucked-away icon directly.
- Icons collapse after 5, 10 or 30 seconds, or stay open if you prefer. They won't collapse while the pointer is on the menu bar or a menu is open.

**Profiles**
- Prepare a skewer for each occasion. BarBeQ can switch when you connect an external display, use only the built-in one, run on battery, plug in, or open a specific app.
- You can also switch by hand from the right-click menu.

**Peace of mind**
- Quit BarBeQ and every icon comes back.
- Newly installed apps are shown by default, so nothing goes missing.
- No accounts, ads or usage statistics, and no record of what you do.

<p align="center">
  <img src="docs/screenshots/behavior.png" width="700" alt="Settings for automatic collapse, reveal on hover, keyboard shortcuts and launch at login">
</p>

### Grill panel

![Grill panel](docs/screenshots/grill.png)

Shift-click the skewer or use its context menu. Type to search all icons and press Return for the first match. Right-click an icon to change its placement in this profile. In settings, swap the primary click or record a shortcut.

Pin favorites from the context menu. They appear first, even in the collected view. Drag one icon onto another in the same group to reorder it. Each profile remembers its own pins and order. This does not rearrange the macOS menu bar.

For apps with accessible menus, browse commands and submenus inside the panel. The original menu remains available from the context menu, and BarBeQ falls back to it for unsupported apps. The skewer turns on opening and closing unless Reduce Motion is on.

## Install

1. Download and open [BarBeQ.dmg](https://github.com/stone5202/BarBeQ/releases/latest/download/BarBeQ.dmg), then drag BarBeQ to Applications. Don't keep it in another folder, or macOS will hide the skewer too.
2. Open BarBeQ. The public build is not notarized by Apple, so macOS blocks it the first time. Go to System Settings → Privacy & Security and click Open Anyway at the bottom.
3. In BarBeQ's 圖示 (Icons) pane, click 允許… (Allow) and follow the steps below.

### Granting access

BarBeQ uses this permission to tell which apps have menu bar icons and to open them for you from the right-click menu. It works without it, but the list then shows every running app and you have to pick out the right ones.

| macOS | Steps |
|---|---|
| **27.3 or later** | In Privacy & Security → System & App Protection Override, click + below the list, choose BarBeQ from Applications, then choose Override System Protections. |
| **27.0 to 27.2** | Turn on BarBeQ in Privacy & Security → Accessibility. |

Starting with 27.3, macOS no longer shows a prompt for this permission, so you need to add the app yourself.

## Updates

Right-click the skewer and choose 檢查更新… (Check for Updates), or turn on daily checks in 設定 → 關於 (Settings → About). Daily checks are off by default. An update is downloaded, verified and installed only after you confirm.

After updating from 0.1.2 or earlier, allow access one more time: remove BarBeQ from the list in System Settings and add it back. Later updates keep the permission. Upgrading from 0.1 requires one manual download.

## Known limitations

- BarBeQ relies on a macOS feature that isn't public. A system update may break it for a while. If that happens, all your icons simply stay visible.
- While icons are tucked away, Live Activities such as Now Playing disappear too. They return when you reveal the icons.
- Icons from apps outside the Applications folder also disappear while anything is tucked away.
- Icons from the same app move together. The clock and Control Center always stay visible.

Found a problem or have an idea? Tell me in [Issues](https://github.com/stone5202/BarBeQ/issues).

<details>
<summary><strong>Build from source</strong></summary>

Requires Xcode with the macOS 27.3 SDK or later. Sparkle is included.

```sh
git clone https://github.com/stone5202/BarBeQ.git
cd BarBeQ
./build.sh
```

Move `build/BarBeQ.app` to `/Applications` before opening it. The build is signed with an Apple Development identity if you have one, or ad hoc otherwise.

Rule tests:

```sh
swiftc -swift-version 5 Sources/Rules.swift Tests/main.swift -o build/rules && ./build/rules
```

`Tests/integration.sh` changes the real menu bar, takes screenshots and places two temporary apps in `/Applications`. Quit BarBeQ before running it.

To publish, increment the version and build in `Info.plist`, then run `SIGN_IDENTITY="BarBeQ Release Signing" ./build.sh` and `python3 -I tools/make-appcast.py`. Attach both `build/BarBeQ.dmg` and `build/appcast.xml` to the latest release. Forks should use their own bundle ID, signing certificate, update key and update URL.

</details>

## License

[MIT](LICENSE). Updates use [Sparkle 2.11.1](Vendor/Sparkle/LICENSE).
