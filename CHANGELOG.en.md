# Changelog

<p>
  <a href="CHANGELOG.md">繁體中文</a> · <strong>English</strong>
</p>

## 0.1.2 — 2027-01-01

Fixes the Allow button doing nothing on macOS 27.3.

- Starting with 27.3, macOS no longer shows a prompt for this permission. The Allow button now opens the right page in System Settings, and BarBeQ shows the steps for adding itself.
- Turning off automatic collapse while icons are revealed no longer hides them right away.

## 0.1.1 — 2027-01-01

Check for updates right from the skewer menu. The Icons pane now walks you through granting Accessibility access.

**Updates and installation**
- Right-click the skewer to check for updates, or enable daily checks in Settings → About. Checks are off by default. BarBeQ downloads, verifies and installs an update only after you confirm.
- Upgrade from 0.1 manually once. Open BarBeQ.dmg, drag BarBeQ to Applications and choose Replace.

**Accessibility**
- On macOS 27.3 or later, the Allow button requests permission to control all apps. If you grant access to selected apps only, you can still manage other third-party icons manually.
- Click the question mark for Accessibility instructions and a shortcut to System Settings. BarBeQ rescans the menu bar after access is granted.

## 0.1 — 2027-01-01

- First open-source version. Show, collapse or hide icons by app. Click the skewer to expand or Option-click to reveal all icons.
- Added shortcuts, hover to expand, automatic collapse, launch at login and profiles triggered by displays, power source or a specific app.
