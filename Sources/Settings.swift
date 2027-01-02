import Foundation

/// 使用者的設定；改了就存檔。
@MainActor
final class Settings: ObservableObject {
    private let defaults: UserDefaults
    @Published var profiles: [Profile] { didSet { save() } }
    /// 手動指定的情境；nil 表示自動判斷。
    @Published var pinnedProfile: UUID? { didSet { defaults.set(pinnedProfile?.uuidString, forKey: "pinnedProfile") } }
    /// 展開後幾秒自動收回；0 表示不收回。
    @Published var autoHideDelay: Int { didSet { defaults.set(autoHideDelay, forKey: "autoHideDelay") } }
    @Published var grillOnClick: Bool { didSet { defaults.set(grillOnClick, forKey: "grillOnClick") } }
    @Published var revealOnHover: Bool { didSet { defaults.set(revealOnHover, forKey: "revealOnHover") } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: ["autoHideDelay": 10])
        pinnedProfile = defaults.string(forKey: "pinnedProfile").flatMap(UUID.init)
        autoHideDelay = max(0, defaults.integer(forKey: "autoHideDelay"))
        grillOnClick = defaults.bool(forKey: "grillOnClick")
        revealOnHover = defaults.bool(forKey: "revealOnHover")
        let data = defaults.data(forKey: "profiles")
        let stored = data.flatMap { try? JSONDecoder().decode([Profile].self, from: $0) } ?? []
        // 讀不懂舊設定時先留一份，不要被預設值蓋掉。
        if let data, stored.isEmpty { defaults.set(data, forKey: "profiles.unreadable") }
        profiles = stored.isEmpty ? [Profile(name: "平常")] : stored
    }

    private func save() {
        if let data = try? JSONEncoder().encode(profiles) { defaults.set(data, forKey: "profiles") }
    }

    func setPlacement(_ placement: Placement, of key: String, in id: UUID) {
        guard let index = profiles.firstIndex(where: { $0.id == id }) else { return }
        profiles[index].placements[key] = placement == .shown ? nil : placement
    }

    func toggleGrillPin(_ key: String, in id: UUID) {
        guard let index = profiles.firstIndex(where: { $0.id == id }) else { return }
        var pins = profiles[index].grillPins ?? []
        if !pins.insert(key).inserted { pins.remove(key) }
        profiles[index].grillPins = pins
    }

    func moveGrillItem(_ source: String, onto target: String, visible: [String], in id: UUID) {
        guard let index = profiles.firstIndex(where: { $0.id == id }) else { return }
        profiles[index].move(source, onto: target, visible: visible)
    }

    func addProfile(copying id: UUID?) -> UUID {
        var new = profiles.first { $0.id == id } ?? Profile(name: "")
        new.id = UUID(); new.name = "情境 \(profiles.count + 1)"; new.condition = .manual
        profiles.append(new)
        return new.id
    }

    func removeProfile(_ id: UUID) {
        guard profiles.count > 1 else { return }
        if pinnedProfile == id { pinnedProfile = nil }
        profiles.removeAll { $0.id == id }
    }
}
