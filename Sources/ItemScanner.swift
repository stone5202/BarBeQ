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
    static var isTrusted: Bool { AXIsProcessTrusted() }

    /// 系統的詢問視窗通常只出現一次，之後呼叫只會把 BarBeQ 留在清單裡，所以一律再打開系統設定的那一頁。
    static func requestTrust() {
        AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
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
    static func scan() async -> [BarItem] {
        let trusted = isTrusted, own = Bundle.main.bundleIdentifier
        let apps = NSWorkspace.shared.runningApplications.filter { $0.bundleIdentifier != nil && $0.bundleIdentifier != own && $0.bundleIdentifier != "com.apple.MenuBarAgent" }
        return await Task.detached {
            var seen = Set<String>()
            return apps.filter { app in
                trusted ? !extras(of: app.processIdentifier).isEmpty : app.activationPolicy != .prohibited && !app.bundleIdentifier!.hasPrefix("com.apple.")
            }
            .filter { seen.insert($0.bundleIdentifier!).inserted }
            .map { BarItem(id: $0.bundleIdentifier!, name: $0.localizedName ?? $0.bundleIdentifier!, followsOthers: $0.bundleURL.map { !InstallLocation.isKept($0.path) } ?? false) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }.value
    }

    /// 替使用者按一下某個 App 的圖示。選單開著時這個呼叫不會回來，所以在背景執行。
    static func press(_ bundleID: String) {
        guard isTrusted, let pid = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first?.processIdentifier else { return }
        Task.detached { if let item = extras(of: pid).first { AXUIElementPerformAction(item, kAXPressAction as CFString) } }
    }

    private static func extras(of pid: pid_t) -> [AXUIElement] {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.3)
        var bar: CFTypeRef?, children: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, "AXExtrasMenuBar" as CFString, &bar) == .success, let bar, CFGetTypeID(bar) == AXUIElementGetTypeID(),
              AXUIElementCopyAttributeValue(bar as! AXUIElement, kAXChildrenAttribute as CFString, &children) == .success else { return [] }
        return children as? [AXUIElement] ?? []
    }
}
