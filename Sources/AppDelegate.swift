import AppKit
import Combine
import SwiftUI
import Sparkle

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    static let shared = AppDelegate()
    let settings = Settings()
    private(set) lazy var controller = BarController(settings: settings)
    private(set) var statusItem: NSStatusItem?
    private var updates: SPUStandardUpdaterController?
    private var window: NSWindow?
    private var subscriptions = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.autosaveName = "BarBeQ"
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        statusItem = item
        controller.$reveal.combineLatest(controller.$problem).sink { [weak item] reveal, problem in
            item?.button?.image = SkewerIcon.image(isOpen: reveal != .none)
            item?.button?.toolTip = problem ?? (reveal == .none ? "按一下展開收起來的圖示" : "按一下收起來")
            item?.button?.setAccessibilityLabel(reveal == .none ? "展開收起來的圖示" : "收起圖示")
        }.store(in: &subscriptions)
        HotKeyManager.shared.onAction = { [weak self] action in
            guard let controller = self?.controller else { return }
            action == .toggle ? controller.toggle() : controller.setReveal(controller.reveal == .all ? .none : .all)
        }
        HotKeyManager.shared.registerAll()
        controller.start()
        // 整合測試的 App 沒有更新來源。
        if Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") != nil {
            updates = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
        }
        // 第一次打開還沒有任何設定，直接讓人選要收哪些。
        if settings.profiles.allSatisfy({ $0.placements.isEmpty }) { showSettings() }
    }

    func applicationWillTerminate(_ notification: Notification) { controller.stop() }

    /// 圖示被瀏海擋住時，再開一次 App 也能進設定。
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { showSettings(); return false }

    @objc private func clicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true { showMenu() }
        else if event?.modifierFlags.contains(.option) == true { controller.setReveal(controller.reveal == .all ? .none : .all) }
        else { controller.toggle() }
    }

    // MARK: 右鍵選單

    private func showMenu() {
        guard let statusItem else { return }
        statusItem.menu = makeMenu()
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    func makeMenu() -> NSMenu {
        let menu = NSMenu()
        if let problem = controller.problem { menu.addItem(withTitle: problem, action: nil, keyEquivalent: ""); menu.addItem(.separator()) }
        add(controller.reveal == .none ? "展開" : "收起", #selector(toggleReveal), to: menu)
        add("顯示全部圖示", #selector(revealAll), to: menu)
        let profile = controller.activeProfile
        let tucked = (ItemScanner.systemItems + controller.listedItems(for: profile)).filter { profile.placement(of: $0.id) != .shown }
        if !tucked.isEmpty {
            menu.addItem(.separator()); menu.addItem(.sectionHeader(title: "收起來的圖示"))
            for item in tucked {
                let entry = add(item.name, #selector(openItem(_:)), to: menu, value: item.id)
                entry.image = item.menuImage
            }
        }
        if settings.profiles.count > 1 {
            let submenu = NSMenu()
            add("自動判斷", #selector(pinProfile(_:)), to: submenu).state = settings.pinnedProfile == nil ? .on : .off
            submenu.addItem(.separator())
            for option in settings.profiles { add(option.name, #selector(pinProfile(_:)), to: submenu, value: option.id).state = settings.pinnedProfile == option.id ? .on : .off }
            let entry = NSMenuItem(title: "情境：\(profile.name)", action: nil, keyEquivalent: ""); entry.submenu = submenu
            menu.addItem(.separator()); menu.addItem(entry)
        }
        menu.addItem(.separator())
        add("設定…", #selector(showSettings), to: menu).keyEquivalent = ","
        if let updates {
            let entry = menu.addItem(withTitle: "檢查更新…", action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)), keyEquivalent: "")
            entry.target = updates
        }
        add("結束 BarBeQ", #selector(quit), to: menu).keyEquivalent = "q"
        return menu
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector, to menu: NSMenu, value: Any? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self; item.representedObject = value
        menu.addItem(item)
        return item
    }

    @objc private func toggleReveal() { controller.toggle() }
    @objc private func revealAll() { controller.setReveal(.all) }
    @objc private func openItem(_ sender: NSMenuItem) { if let key = sender.representedObject as? String { controller.open(key) } }
    @objc private func pinProfile(_ sender: NSMenuItem) { settings.pinnedProfile = sender.representedObject as? UUID }
    @objc private func quit() { NSApp.terminate(nil) }

    // MARK: 設定視窗

    func makeWindow(page: SettingsPage = .items) -> NSWindow {
        let new = NSWindow(contentRect: NSRect(origin: .zero, size: SettingsView.size), styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView], backing: .buffered, defer: false)
        new.title = "BarBeQ 設定"
        new.titlebarAppearsTransparent = true; new.titleVisibility = .hidden
        new.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: SettingsView(settings: settings, controller: controller, updater: updates?.updater, page: page))
        // 標題列不另外留空間，不然視窗底部會多出一條白邊。
        host.safeAreaRegions = []
        new.contentView = host
        return new
    }

    @objc func showSettings() {
        if window == nil {
            let new = makeWindow()
            new.delegate = self
            new.center()
            window = new
        }
        controller.rescan()
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        window?.contentView = nil; window = nil
        // 關掉設定就恢復自動判斷的情境。
        controller.editing = nil
    }

    func windowDidBecomeKey(_ notification: Notification) { controller.rescan() }
}

@MainActor
extension BarItem {
    var menuImage: NSImage? {
        let image = symbol.flatMap { NSImage(systemSymbolName: $0, accessibilityDescription: nil) } ?? appIcon
        if symbol == nil { image.size = NSSize(width: 16, height: 16) }
        return image
    }

    var appIcon: NSImage {
        let icon = BarController.appURL(id).map { NSWorkspace.shared.icon(forFile: $0.path) } ?? NSWorkspace.shared.icon(for: .applicationBundle)
        return icon.copy() as? NSImage ?? icon
    }
}
