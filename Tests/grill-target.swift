// 只提供本機測試選單，唯一的動作是在測試目錄寫入結果。
import AppKit

final class Target: NSObject {
    @objc func choose(_ sender: NSMenuItem) {
        try! sender.title.write(toFile: CommandLine.arguments[1], atomically: true, encoding: .utf8)
    }
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let target = Target()
let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
item.button?.title = "測"
let menu = NSMenu()
menu.autoenablesItems = false
let disabled = menu.addItem(withTitle: "停用", action: nil, keyEquivalent: "")
disabled.isEnabled = false
let group = menu.addItem(withTitle: "更多", action: nil, keyEquivalent: "")
let submenu = NSMenu()
let entry = submenu.addItem(withTitle: "測試動作", action: #selector(Target.choose(_:)), keyEquivalent: "")
entry.target = target
entry.state = .on
group.submenu = submenu
item.menu = menu
Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
    if FileManager.default.fileExists(atPath: CommandLine.arguments[1] + ".change") {
        entry.title = "變更後"
    }
}
DispatchQueue.main.asyncAfter(deadline: .now() + 25) { app.terminate(nil) }
app.run()
