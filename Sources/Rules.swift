import Foundation

// 純邏輯，不碰畫面與系統，Tests/main.swift 會單獨測。

/// 一個圖示放在哪裡。
enum Placement: String, Codable, CaseIterable {
    case shown, collapsed, hidden
}

/// 選單列目前展開到哪裡。
enum Reveal: Int, Comparable {
    case none, collapsed, all
    static func < (a: Reveal, b: Reveal) -> Bool { a.rawValue < b.rawValue }
}

/// 系統自己的圖示；編號是 MenuBarClientCore 的 MBSystemItemIdentifier。時鐘與控制中心不給藏。
enum SystemItem: Int, CaseIterable {
    case battery, bluetooth, clock, displays, keyboard, volume, wifi, screenMirroring, controlCenter

    static let prefix = "system:"
    var key: String { "\(Self.prefix)\(rawValue)" }
    static let adjustable: [SystemItem] = [.wifi, .battery, .volume, .bluetooth, .displays, .keyboard, .screenMirroring]
}

/// 什麼時候自動換成這一組。
enum Condition: Codable, Equatable {
    case manual, externalDisplay, builtInOnly, battery, wallPower
    case app(String)
}

struct Situation: Equatable {
    var hasExternalDisplay = false
    var isOnBattery = false
    var frontmostApp: String?
}

struct Profile: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var condition = Condition.manual
    /// 沒列出的圖示一律顯示，新裝的 App 才不會不見。
    var placements: [String: Placement] = [:]

    // 舊版情境沒有這兩個欄位，讀入時沿用預設順序。
    var grillOrder: [String]?
    var grillPins: Set<String>?

    func isPinned(_ key: String) -> Bool { grillPins?.contains(key) == true }

    func orderedKeys(_ keys: [String]) -> [String] {
        var remaining = Set(keys)
        let saved = (grillOrder ?? []).filter { remaining.remove($0) != nil }
        let ordered = saved + keys.filter { remaining.remove($0) != nil }
        return ordered.filter(isPinned) + ordered.filter { !isPinned($0) }
    }

    /// 只調整目前看得見的同組位置，保留未啟動、搜尋未命中的 App 順序。
    mutating func move(_ source: String, onto target: String, visible: [String]) {
        guard source != target, isPinned(source) == isPinned(target) else { return }
        var group = orderedKeys(visible).filter { isPinned($0) == isPinned(source) }
        guard let from = group.firstIndex(of: source), let to = group.firstIndex(of: target) else { return }
        group.remove(at: from)
        group.insert(source, at: to)
        let slots = Set(group)
        var replacement = group.makeIterator()
        grillOrder = orderedKeys((grillOrder ?? []) + visible).map {
            slots.contains($0) ? replacement.next() ?? $0 : $0
        }
    }

    func placement(of key: String) -> Placement { placements[key] ?? .shown }

    func matches(_ now: Situation) -> Bool {
        switch condition {
        case .manual: false
        case .externalDisplay: now.hasExternalDisplay
        case .builtInOnly: !now.hasExternalDisplay
        case .battery: now.isOnBattery
        case .wallPower: !now.isOnBattery
        case .app(let id): now.frontmostApp == id
        }
    }

    func isVisible(_ key: String, reveal: Reveal) -> Bool {
        switch placement(of: key) {
        case .shown: true
        case .collapsed: reveal >= .collapsed
        case .hidden: reveal >= .all
        }
    }
}

extension [Profile] {
    /// 由上往下第一個符合的；指定 App 的比較明確，優先於螢幕和電源。都不符合就用第一組。
    func active(in now: Situation) -> Profile? {
        let matching = filter { $0.matches(now) }
        return matching.first { if case .app = $0.condition { true } else { false } } ?? matching.first ?? first
    }
}

/// 限制生效時，系統只留下裝在這些地方的 App，放在別處的就算在允許清單裡也會消失（2027-01-01 在 27.3.1 實測）。
enum InstallLocation {
    static func isKept(_ path: String) -> Bool { path.hasPrefix("/Applications/") || path.hasPrefix("/System/") }
}

/// 交給系統的允許清單；nil 表示全部都要顯示，不需要限制。
struct AllowList: Equatable {
    var systemItems: [Int]
    var bundleIDs: Set<String>

    /// running：執行中的 App；own：BarBeQ 自己，任何設定都不能把它藏起來，不然沒辦法展開。
    static func make(profile: Profile, reveal: Reveal, running: Set<String>, own: String) -> AllowList? {
        let blocked = Set(profile.placements.keys.filter { $0 != own && !profile.isVisible($0, reveal: reveal) })
        let items = SystemItem.allCases.filter { !SystemItem.adjustable.contains($0) || !blocked.contains($0.key) }
        let bundles = running.subtracting(blocked).union([own])
        guard items.count < SystemItem.allCases.count || !blocked.isDisjoint(with: running) else { return nil }
        return AllowList(systemItems: items.map(\.rawValue), bundleIDs: bundles)
    }
}
