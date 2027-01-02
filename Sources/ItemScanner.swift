import AppKit

/// 一個可以收起來的圖示（同一個 App 的圖示會一起收）。
struct BarItem: Identifiable, Equatable {
    let id: String
    let name: String
    /// SF Symbol 名稱；nil 時用 App 圖示。
    var symbol: String?
    /// 沒裝在「應用程式」資料夾：只要有任何圖示收起來，它也會跟著消失。
    var followsOthers = false
}

/// 找出哪些 App 在選單列有圖示。系統只讓有「輔助使用」權限的 App 查詢。
enum ItemScanner {
    // 27.3 起，未指定目標的檢查即使只授權一個 App 也可能成功。
    static func hasAccess(to bundleID: String? = nil, prompt: Bool = false) -> Bool {
        var options: [String: Any] = [:]
        if #available(macOS 27.3, *) {
            let key = kAXTrustedCheckOptionTargetBundleIdentifier as String
            options[key] = bundleID ?? (kAXTrustedCheckTargetAllApplications as String)
        }
        if prompt { options[kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String] = true }
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    static func requestTrust() {
        // 27.3 起系統不再跳出提示，也不會把 App 加進清單，只能請使用者自己按「＋」（2027-01-01 在 27.3.1 實測）。
        if #unavailable(macOS 27.3) { _ = hasAccess(prompt: true) }
        openPrivacySettings()
    }

    /// 27.3 起，同一個網址會打開「覆蓋系統與App防護」。
    static func openPrivacySettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    static let systemItems: [BarItem] = SystemItem.adjustable.map {
        let (name, symbol) = switch $0 {
        case .wifi: ("Wi‑Fi", "wifi")
        case .battery: ("電池", "battery.75percent")
        case .volume: ("聲音", "speaker.wave.2.fill")
        case .bluetooth: ("藍牙", "dot.radiowaves.left.and.right")
        case .displays: ("顯示器", "display")
        case .keyboard: ("輸入方式", "keyboard")
        default: ("螢幕鏡像輸出", "rectangle.on.rectangle")
        }
        return BarItem(id: $0.key, name: name, symbol: symbol)
    }

    /// 沒有權限時列出所有第三方 App 讓使用者自己認。某個 App 沒回應時最多等 0.3 秒，所以在背景執行。
    static func scan(previous: [BarItem]) async -> [BarItem] {
        let own = Bundle.main.bundleIdentifier
        let apps = NSWorkspace.shared.runningApplications.filter { $0.bundleIdentifier != nil && $0.bundleIdentifier != own && $0.bundleIdentifier != "com.apple.MenuBarAgent" }
        return await Task.detached {
            let known = Set(previous.map(\.id))
            let all = hasAccess()
            let partial = !all && AXIsProcessTrusted()
            var seen = Set<String>()
            return apps.filter { app in
                guard let id = app.bundleIdentifier else { return false }
                if all || (partial && hasAccess(to: id)) {
                    switch extras(of: app.processIdentifier) {
                    case .items(let items): return !items.isEmpty
                    case .timeout: return known.contains(id)
                    case .denied: break
                    }
                }
                // 權限不足或目標拒絕存取時，仍可手動設定第三方 App。
                return app.activationPolicy != .prohibited && !id.hasPrefix("com.apple.")
            }
            .filter { seen.insert($0.bundleIdentifier!).inserted }
            .map { BarItem(id: $0.bundleIdentifier!, name: $0.localizedName ?? $0.bundleIdentifier!, followsOthers: $0.bundleURL.map { !InstallLocation.isKept($0.path) } ?? false) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }.value
    }

    /// 替使用者按一下某個 App 的圖示。選單開著時這個呼叫不會回來，所以在背景執行。
    static func press(_ bundleID: String) {
        Task.detached {
            if let item = firstIcon(bundleID) { AXUIElementPerformAction(item, kAXPressAction as CFString) }
        }
    }

    static func firstIcon(_ bundleID: String) -> AXUIElement? {
        guard hasAccess(to: bundleID) else { return nil }
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: bundleID) {
            if case .items(let items) = extras(of: app.processIdentifier), let item = items.first { return item }
        }
        return nil
    }

    private enum ScanResult { case items([AXUIElement]), timeout, denied }
    private static func extras(of pid: pid_t) -> ScanResult {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.3)
        var bar: CFTypeRef?, children: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(app, "AXExtrasMenuBar" as CFString, &bar)
        if result == .cannotComplete { return .timeout }
        if result == .apiDisabled { return .denied }
        guard result == .success, let bar, CFGetTypeID(bar) == AXUIElementGetTypeID() else { return .items([]) }
        let childResult = AXUIElementCopyAttributeValue(bar as! AXUIElement, kAXChildrenAttribute as CFString, &children)
        if childResult == .cannotComplete { return .timeout }
        if childResult == .apiDisabled { return .denied }
        guard childResult == .success else { return .items([]) }
        return .items(children as? [AXUIElement] ?? [])
    }
}
