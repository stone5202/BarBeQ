// 以此檔替代 Sources/main.swift 編譯。只用獨立偏好設定，不啟用選單列限制。
import SwiftUI

if CommandLine.arguments.dropFirst().first == "--menu" {
    let bundleID = CommandLine.arguments[2]
    let file = CommandLine.arguments[3]
    NSApplication.shared.setActivationPolicy(.accessory)
    Task {
        let session = GrillMenu(bundleID)
        func check(_ value: Bool, _ label: String) {
            print(value ? "通過" : "失敗", label)
            if !value { exit(1) }
        }
        check(ItemScanner.hasAccess(to: bundleID), "測試 App 授權")
        check(ItemScanner.firstIcon(bundleID) != nil, "取得測試圖示")
        let rows = await session.rows(under: nil)
        check(rows.count == 2 && !rows[0].enabled && rows[1].submenu, "停用與子選單")
        let menuView = await MainActor.run {
            let view = GrillMenuView(item: BarItem(id: bundleID, name: "測試選單"), back: {}, native: {}, close: {})
            let host = NSHostingView(rootView: view.padding(16).frame(width: 410).background(Color(nsColor: .windowBackgroundColor)))
            let window = NSWindow(contentRect: NSRect(origin: .zero, size: host.fittingSize), styleMask: .borderless, backing: .buffered, defer: false)
            window.contentView = host
            window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) - 1)
            window.orderFrontRegardless()
            return window
        }
        try! await Task.sleep(for: .milliseconds(700))
        await MainActor.run {
            let view = menuView.contentView!
            let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
            view.cacheDisplay(in: view.bounds, to: bitmap)
            try! bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "build/grill/menu.png"))
            menuView.orderOut(nil)
        }
        check(await session.choose(rows[0].id) == false, "拒絕停用項目")
        let sub = await session.rows(under: rows[1].id)
        check(sub.first?.checked == true, "讀取勾選")
        try! "".write(toFile: file + ".change", atomically: true, encoding: .utf8)
        try! await Task.sleep(for: .milliseconds(400))
        check(await session.choose(sub[0].id) == false && !FileManager.default.fileExists(atPath: file), "拒絕已變更項目")
        let updated = await session.rows(under: rows[1].id)
        check(updated.first?.title == "變更後", "重新讀取")
        check(await session.choose(updated[0].id), "按下選單指令")
        try! await Task.sleep(for: .milliseconds(250))
        check((try? String(contentsOfFile: file, encoding: .utf8)) == "變更後", "測試 App 收到動作")
        exit(0)
    }
    RunLoop.main.run()
}

MainActor.assumeIsolated {
    let id = "net.yuchenhome.barbeq.grill." + UUID().uuidString
    let defaults = UserDefaults(suiteName: id)!
    defer { defaults.removePersistentDomain(forName: id) }
    let settings = Settings(defaults: defaults)
    precondition(!settings.grillOnClick)
    settings.grillOnClick = true
    let profile = settings.profiles[0].id
    let items = ItemScanner.systemItems
    settings.setPlacement(.collapsed, of: items[0].id, in: profile)
    settings.setPlacement(.hidden, of: items[1].id, in: profile)
    let saved = Settings(defaults: defaults)
    precondition(saved.grillOnClick && saved.profiles == settings.profiles)
    let controller = BarController(settings: settings)
    @MainActor func results(_ query: String, _ tucked: Bool = true) -> [BarItem] {
        GrillView.results(items, in: controller.activeProfile, tuckedOnly: tucked, query: query)
    }
    precondition(results("") == Array(items.prefix(2)))
    precondition(results("  wi") == [items[0]])
    precondition(results("聲音") == [items[2]])
    precondition(results("不存在").isEmpty && results("", false) == items)
    let copy = settings.addProfile(copying: profile)
    settings.setPlacement(.shown, of: items[1].id, in: copy)
    settings.pinnedProfile = copy
    precondition(results("") == [items[0]])
    settings.pinnedProfile = nil
    precondition(results("").count == 2)

    let keys = items.map(\.id)
    settings.toggleGrillPin(keys[2], in: profile)
    precondition(results("").map(\.id) == [keys[2], keys[0], keys[1]])
    settings.moveGrillItem(keys[1], onto: keys[0], visible: keys, in: profile)
    precondition(results("").map(\.id) == [keys[2], keys[1], keys[0]])
    settings.moveGrillItem(keys[0], onto: keys[2], visible: keys, in: profile)
    precondition(results("").map(\.id) == [keys[2], keys[1], keys[0]])
    settings.toggleGrillPin(keys[0], in: profile)
    settings.moveGrillItem(keys[0], onto: keys[2], visible: keys, in: profile)
    precondition(results("").map(\.id) == [keys[0], keys[2], keys[1]])
    let reloaded = Settings(defaults: defaults)
    precondition(reloaded.profiles == settings.profiles && reloaded.profiles[1].grillPins == nil)
    settings.toggleGrillPin(keys[0], in: profile)
    precondition(!controller.activeProfile.isPinned(keys[0]))
    print("烤盤設定、搜尋、情境、固定與排序測試通過")

    guard let output = CommandLine.arguments.dropFirst().first else { return }
    NSApplication.shared.setActivationPolicy(.accessory)
    for item in items { settings.setPlacement(.collapsed, of: item.id, in: profile) }
    settings.setPlacement(.hidden, of: items[1].id, in: profile)
    for dark in [false, true] {
        let view = NSHostingView(rootView: GrillView(settings: settings, controller: controller, close: {}, preferences: {}).background(Color(nsColor: .windowBackgroundColor)))
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: view.fittingSize), styleMask: .borderless, backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        window.contentView = view
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) - 1)
        window.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
        view.cacheDisplay(in: view.bounds, to: bitmap)
        try! bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: output + (dark ? "/dark.png" : "/light.png")))
        if !dark {
            let app = AppDelegate.shared
            let before = Set(NSApp.windows.filter(\.isVisible).map(\.windowNumber))
            app.showGrill(relativeTo: view)
            RunLoop.main.run(until: Date().addingTimeInterval(0.3))
            let opened = NSApp.windows.filter { $0.isVisible && !before.contains($0.windowNumber) }
            precondition(opened.contains { $0.frame.width >= 410 })
            app.toggleGrill()
            RunLoop.main.run(until: Date().addingTimeInterval(0.3))
            precondition(opened.allSatisfy { !$0.isVisible })
            print("浮窗開關通過")
        }
        window.orderOut(nil)
    }
}
