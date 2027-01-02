import AppKit
import Combine
import IOKit.ps

/// 決定現在該顯示哪些圖示，並交給系統執行。
@MainActor
final class BarController: ObservableObject {
    let settings: Settings
    @Published private(set) var reveal = Reveal.none
    @Published private(set) var items: [BarItem] = []
    @Published private(set) var hasFullAccess = ItemScanner.hasAccess()
    /// 沒辦法隱藏時的說明；nil 表示正常。
    @Published private(set) var problem: String?
    @Published private(set) var situation = Situation()
    /// 設定視窗正在調整的情境，選單列先換成那一組讓人看效果。
    @Published var editing: UUID? { didSet { apply() } }

    private var restriction: Restriction?
    private var applied: AllowList?
    private var lastBusy = Date()
    private var hideTimer: Timer?
    private var hoverTimer: Timer?
    private var pendingPress: Task<Void, Never>?
    private var mouseMonitor: Any?
    private var displayTask: Task<Void, Never>?
    private var delayedScan: Task<Void, Never>?
    private var scanTask: Task<Void, Never>?
    private var powerSource: CFRunLoopSource?
    private var subscriptions = Set<AnyCancellable>()

    init(settings: Settings) { self.settings = settings }

    /// 目前使用的情境。
    var activeProfile: Profile {
        func find(_ id: UUID?) -> Profile? { settings.profiles.first { $0.id == id } }
        return find(editing) ?? find(settings.pinnedProfile) ?? settings.profiles.active(in: situation) ?? Profile(name: "")
    }

    func start() {
        guard Restriction.isAvailable else {
            problem = "這個版本的 macOS 沒有 BarBeQ 需要的功能，圖示會全部照常顯示。"
            return
        }
        // 自己也會被系統藏掉的話，收起來就沒有東西可以按了。
        guard InstallLocation.isKept(Bundle.main.bundlePath) else {
            problem = "請先把 BarBeQ 移到「應用程式」資料夾再打開。放在其他地方時，系統會把 BarBeQ 的圖示也一起藏起來。"
            return
        }
        situation = Situation(hasExternalDisplay: Self.hasExternalDisplay, isOnBattery: Self.isOnBattery, frontmostApp: NSWorkspace.shared.frontmostApplication?.bundleIdentifier)
        // 常駐在選單列的 App 不會發出「App 已啟動」通知，要看這份清單的變化；新開的 App 不在允許清單裡就不會出現。
        NSWorkspace.shared.publisher(for: \.runningApplications).receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.apply(); self?.rescanSoon() }.store(in: &subscriptions)
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.publisher(for: NSWorkspace.didActivateApplicationNotification).sink { [weak self] note in
            let id = (note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier
            // 打開 BarBeQ 的設定時，沿用前一個 App 的情境。
            if let id, id != Bundle.main.bundleIdentifier { self?.situation.frontmostApp = id; self?.apply() }
        }.store(in: &subscriptions)
        // 睡眠期間系統可能放掉限制，醒來重新要求一次。
        workspace.publisher(for: NSWorkspace.didWakeNotification).sink { [weak self] _ in self?.applied = nil; self?.apply() }.store(in: &subscriptions)
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification).sink { [weak self] _ in self?.displaysChanged() }.store(in: &subscriptions)
        settings.objectWillChange.receive(on: DispatchQueue.main).sink { [weak self] _ in self?.apply(); self?.updateHoverMonitor() }.store(in: &subscriptions)
        let context = Unmanaged.passUnretained(self).toOpaque()
        powerSource = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let controller = Unmanaged<BarController>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { controller.situation.isOnBattery = BarController.isOnBattery; controller.apply() }
        }, context)?.takeRetainedValue()
        if let powerSource { CFRunLoopAddSource(CFRunLoopGetMain(), powerSource, .defaultMode) }
        updateHoverMonitor()
        apply()
        rescan()
    }

    /// 結束前把圖示全部還回去。
    func stop() { pendingPress?.cancel(); delayedScan?.cancel(); scanTask?.cancel(); restriction?.stop(); restriction = nil; applied = nil }

    func rescan() {
        hasFullAccess = ItemScanner.hasAccess()
        scanTask?.cancel()
        scanTask = Task { [weak self] in
            let result = await ItemScanner.scan(previous: self?.items ?? [])
            guard !Task.isCancelled else { return }
            self?.items = result
        }
    }

    /// 剛打開的 App 要等一下才會放上圖示；連續打開好幾個時只掃描一次。
    private func rescanSoon() {
        delayedScan?.cancel()
        delayedScan = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { self?.rescan() }
        }
    }

    /// 執行中的，加上設定過但現在沒開的 App，這樣才改得回來。
    func listedItems(for profile: Profile) -> [BarItem] {
        let known = Set(items.map(\.id))
        let missing = profile.placements.keys.filter { !$0.hasPrefix(SystemItem.prefix) && !known.contains($0) }.sorted()
        return items + missing.map { BarItem(id: $0, name: Self.appURL($0).map { FileManager.default.displayName(atPath: $0.path) } ?? $0) }
    }

    static func appURL(_ bundleID: String) -> URL? { NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) }

    // MARK: 展開與收回

    func setReveal(_ value: Reveal) {
        pendingPress?.cancel()
        reveal = value
        apply()
        hideTimer?.invalidate(); hideTimer = nil
        guard value != .none, settings.autoHideDelay > 0 else { return }
        lastBusy = Date()
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.hideIfIdle() } }
        RunLoop.main.add(timer, forMode: .common); hideTimer = timer
    }

    func toggle() { setReveal(reveal == .none ? .collapsed : .none) }

    /// 展開後替使用者打開某個 App 的選單；沒有權限時只展開。
    func open(_ key: String) {
        pendingPress?.cancel()
        let placement = activeProfile.placement(of: key)
        if placement != .shown {
            setReveal(placement == .hidden ? .all : max(reveal, .collapsed))
        }
        guard !key.hasPrefix(SystemItem.prefix) else { return }
        // 等圖示回到選單列才按得到。
        pendingPress = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled, let self, activeProfile.isVisible(key, reveal: reveal) else { return }
            ItemScanner.press(key)
        }
    }

    private func hideIfIdle() {
        // 展開時才改成「不收回」，已經在跑的計時也要停。
        guard settings.autoHideDelay > 0 else { hideTimer?.invalidate(); hideTimer = nil; return }
        if Self.isMouseInMenuBar || Self.isMenuOpen { lastBusy = Date() }
        else if Date().timeIntervalSince(lastBusy) >= Double(settings.autoHideDelay) { setReveal(.none) }
    }

    private func updateHoverMonitor() {
        if !settings.revealOnHover {
            if let mouseMonitor { NSEvent.removeMonitor(mouseMonitor) }
            mouseMonitor = nil; hoverTimer?.invalidate(); hoverTimer = nil
        } else if mouseMonitor == nil {
            mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in MainActor.assumeIsolated { self?.mouseMoved() } }
        }
    }

    private func mouseMoved() {
        guard reveal == .none, Self.isMouseInMenuBar else { hoverTimer?.invalidate(); hoverTimer = nil; return }
        guard hoverTimer == nil else { return }
        // 停一下才展開，只是經過不算。
        hoverTimer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.hoverTimer = nil
                if let self, self.reveal == .none, Self.isMouseInMenuBar { self.setReveal(.collapsed) }
            }
        }
    }

    // MARK: 套用

    private func apply() {
        guard problem == nil else { return }
        let running = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
        let list = AllowList.make(profile: activeProfile, reveal: reveal, running: running, own: Bundle.main.bundleIdentifier ?? "")
        guard list != applied || (list != nil) != (restriction != nil) else { return }
        let old = restriction
        applied = list
        restriction = nil
        if let list {
            restriction = Restriction.start(withSystemItems: list.systemItems.map { NSNumber(value: $0) }, bundleIDs: Array(list.bundleIDs)) { [weak self] error in
                guard let self, let error else { return }
                NSLog("BarBeQ：系統拒絕隱藏圖示：%@", error.localizedDescription)
                self.fail()
            }
            if restriction == nil { fail() }
        }
        // 新的生效後才放掉舊的，切換時其他圖示不會閃一下。
        if let old { DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { old.stop() } }
    }

    private func fail() {
        stop()
        problem = "系統拒絕隱藏圖示，圖示會全部照常顯示。重新打開 BarBeQ 會再試一次。"
    }

    // MARK: 目前狀況

    private func displaysChanged() {
        displayTask?.cancel()
        // 接上螢幕時會連續變動幾次，穩定後才換。
        displayTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled, let self else { return }
            self.situation.hasExternalDisplay = Self.hasExternalDisplay
            self.apply()
        }
    }

    private static var hasExternalDisplay: Bool {
        NSScreen.screens.contains { screen in
            (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID).map { CGDisplayIsBuiltin($0) == 0 } ?? false
        }
    }

    private static var isOnBattery: Bool {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else { return false }
        return IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String? == kIOPMBatteryPowerKey
    }

    private static var isMouseInMenuBar: Bool {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.contains { screen in
            guard NSMouseInRect(mouse, screen.frame, false) else { return false }
            let height = max(screen.safeAreaInsets.top, screen.frame.maxY - screen.visibleFrame.maxY, 24)
            return mouse.y > screen.frame.maxY - height
        }
    }

    /// 有任何選單開著時不收回，不然正在看的選單會跟著消失。
    private static var isMenuOpen: Bool {
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        return windows.contains { $0[kCGWindowLayer as String] as? Int == Int(CGWindowLevelForKey(.popUpMenuWindow)) }
    }
}
