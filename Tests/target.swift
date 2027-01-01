// 測試用的選單列圖示，90 秒後自己結束。
import AppKit
let app = NSApplication.shared; app.setActivationPolicy(.accessory)
let item = NSStatusBar.system.statusItem(withLength: 90);
// 純洋紅色方塊，測試用顏色找它，不受位置影響
let picture = NSImage(size: NSSize(width: 60, height: 16), flipped: false) { NSColor(srgbRed: 1, green: 0, blue: 1, alpha: 1).setFill(); $0.fill(); return true }
picture.isTemplate = false; item.button?.image = picture
let menu = NSMenu(); menu.addItem(withTitle: "測試選單", action: nil, keyEquivalent: ""); item.menu = menu
DispatchQueue.main.asyncAfter(deadline: .now() + 90) { exit(0) }
app.run()
