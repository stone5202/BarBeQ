import AppKit
import Combine
import SwiftUI
import Sparkle

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSPopoverDelegate {
    private let grill = NSPopover()
    private var skewerMotion: Task<Void, Never>?
    private var dismissedAt: TimeInterval = -1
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
        controller.$reveal.combineLatest(controller.$problem, settings.$grillOnClick).sink { [weak item] reveal, problem, primary in
            item?.button?.image = SkewerIcon.image(isOpen: reveal != .none)
            let toggle = reveal == .none ? "展開收起來的圖示" : "收起圖示"
            let title = primary ? "打開烤盤" : toggle
            item?.button?.toolTip = problem ?? "\(title) · ⇧ 點擊\(primary ? toggle : "打開烤盤")"
            item?.button?.setAccessibilityLabel(title)
        }.store(in: &subscriptions)
        HotKeyManager.shared.onAction = { [weak self] action in
            guard let controller = self?.controller else { return }
            if action == .grill { self?.toggleGrill(); return }
            self?.grill.close()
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
        let flags = event?.modifierFlags ?? []
        if event?.type == .rightMouseUp || flags.contains(.control) { grill.close(); showMenu() }
        else if flags.contains(.option) { grill.close(); controller.setReveal(controller.reveal == .all ? .none : .all) }
        else if flags.contains(.shift) != settings.grillOnClick {
            // 點回狀態列時 transient 可能在 mouseDown 就已關閉。
            if (event?.timestamp ?? 0) - dismissedAt > 0.3 { toggleGrill() }
        } else { grill.close(); controller.toggle() }
    }

    @objc func toggleGrill() {
        if grill.isShown { grill.close(); return }
        guard let button = statusItem?.button else { return }
        controller.rescan()
        showGrill(relativeTo: button)
    }

    func showGrill(relativeTo button: NSView) {
        grill.behavior = .transient
        grill.animates = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        grill.delegate = self
        grill.contentViewController = NSHostingController(rootView: GrillView(
            settings: settings, controller: controller,
            close: { [weak self] in self?.grill.close() },
            preferences: { [weak self] in self?.showSettings() }))
        grill.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        grill.contentViewController?.view.window?.makeKey()
        turnSkewer(opening: true)
    }

    func popoverWillClose(_ notification: Notification) {
        if let event = NSApp.currentEvent, event.type == .leftMouseDown { dismissedAt = event.timestamp }
        turnSkewer(opening: false)
    }

    func popoverDidClose(_ notification: Notification) {
        grill.contentViewController = nil
    }

    // 開合烤盤時竹籤往相反方向輕轉再回正。只在動作期間更新圖示。
    private func turnSkewer(opening: Bool) {
        skewerMotion?.cancel()
        guard let button = statusItem?.button else { return }
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            button.image = SkewerIcon.image(isOpen: controller.reveal != .none)
            return
        }
        skewerMotion = Task { [weak button, weak self] in
            for step in 0...14 {
                guard !Task.isCancelled, let self, let button else { return }
                let t = CGFloat(step) / 14
                let tilt = (opening ? 0.42 : -0.42) * sin(t * .pi * 2) * (1 - t)
                button.image = SkewerIcon.image(isOpen: controller.reveal != .none, tilt: tilt)
                try? await Task.sleep(for: .milliseconds(16))
            }
        }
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
        add("打開烤盤", #selector(toggleGrill), to: menu)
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
