import ServiceManagement
import SwiftUI
import Sparkle
import UniformTypeIdentifiers

// 卡片與圖示方塊的樣子沿用 MyNetBatt、小壓縮。

enum Theme {
    /// 深橘色，按鈕上的白字才看得清楚。
    static let accent = Color(red: 0.78, green: 0.29, blue: 0.10)
}

struct IconChip: View {
    let symbol: String
    var color: Color = Theme.accent
    var size: CGFloat = 26
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.5, weight: .semibold)).foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color.gradient, in: RoundedRectangle(cornerRadius: size * 0.27, style: .continuous))
            .accessibilityHidden(true)
    }
}

extension View {
    func cardSurface() -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return background(Color.secondary.opacity(0.08), in: shape).overlay(shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5))
    }
}

enum SettingsPage: String, CaseIterable, Identifiable {
    case items, behavior, profiles, about
    var id: String { rawValue }
    var title: String { switch self { case .items: "圖示"; case .behavior: "展開方式"; case .profiles: "情境"; case .about: "關於" } }
    var symbol: String { switch self { case .items: "menubar.rectangle"; case .behavior: "cursorarrow.click.2"; case .profiles: "rectangle.2.swap"; case .about: "info" } }
    var color: Color { switch self { case .items: Theme.accent; case .behavior: .blue; case .profiles: .purple; case .about: .gray } }
}

struct SettingsView: View {
    static let size = CGSize(width: 700, height: 560)
    @ObservedObject var settings: Settings
    @ObservedObject var controller: BarController
    let updater: SPUUpdater?
    @State var page = SettingsPage.items
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginProblem: String?
    @State private var showingPermissionHelp = false
    @State private var permissionRequest = 0
    @State private var deleting: Profile?

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(SettingsPage.allCases) { item in
                    Button { page = item } label: {
                        HStack(spacing: 9) { IconChip(symbol: item.symbol, color: item.color, size: 22); Text(item.title); Spacer(minLength: 0) }
                            .padding(.horizontal, 8).frame(height: 34)
                            .background(Theme.accent.opacity(page == item ? 0.16 : 0), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).accessibilityAddTraits(page == item ? .isSelected : [])
                }
                Spacer()
            }
            .padding(10).padding(.top, 28).frame(width: 160).background(Color.secondary.opacity(0.06))
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(page.title).font(.system(size: 20, weight: .bold)).accessibilityAddTraits(.isHeader)
                    if let problem = controller.problem { banner(problem) }
                    switch page { case .items: itemsPage; case .behavior: behaviorPage; case .profiles: profilesPage; case .about: aboutPage }
                }
                .padding(20).padding(.top, 10).frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .tint(Theme.accent)
        // 只有在「圖示」頁選了某個情境時，選單列才先換成那一組。
        .onChange(of: page) { controller.editing = nil }
    }

    private func banner(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle.fill").font(.callout).symbolRenderingMode(.multicolor)
            .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12).padding(.vertical, 9)
            .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func row(_ title: String, @ViewBuilder _ control: () -> some View) -> some View {
        HStack { Text(title); Spacer(minLength: 12); control() }.padding(.horizontal, 14).frame(minHeight: 42)
    }

    private func note(_ text: String) -> some View { Text(text).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }

    // MARK: 圖示

    @ViewBuilder private var itemsPage: some View {
        let profile = controller.activeProfile
        if settings.profiles.count > 1 {
            Picker("調整哪個情境", selection: Binding(get: { profile.id }, set: { controller.editing = $0 })) {
                ForEach(settings.profiles) { Text($0.name).tag($0.id) }
            }
            .pickerStyle(.segmented).labelsHidden()
        }
        note("收起：展開時才出現。隱藏：按住 ⌥ 再按烤肉串才出現。同一個 App 的圖示會一起收；時鐘和控制中心由系統固定顯示。有圖示收著時，「正在播放」這類即時動態也會暫時不見，展開就回來。")
        if !controller.hasFullAccess {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text("輔助使用權限")
                    Button {
                        showingPermissionHelp.toggle()
                    } label: {
                        Image(systemName: "questionmark.circle").font(.title3)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("輔助使用權限說明")
                    .help("輔助使用權限說明")
                    .popover(isPresented: $showingPermissionHelp) { permissionHelp }
                    Spacer()
                    Button("允許…") {
                        ItemScanner.requestTrust()
                        permissionRequest += 1
                    }
                }
                // 27.3 起要自己加入，按下之後才顯示步驟。
                if permissionRequest > 0, #available(macOS 27.3, *) { note(Self.addSteps) }
            }
            .padding(12).cardSurface()
            .task(id: permissionRequest) {
                guard permissionRequest > 0 else { return }
                // 在系統設定加入 App、輸入密碼要一點時間。只在按下按鈕後檢查兩分鐘。
                for _ in 0..<120 {
                    do { try await Task.sleep(for: .seconds(1)) } catch { return }
                    if ItemScanner.hasAccess() { controller.rescan(); return }
                }
                controller.rescan()
            }
        }
        placementCard("App", controller.listedItems(for: profile), profile)
        placementCard("系統", ItemScanner.systemItems, profile)
    }

    private static let addSteps = "按「允許…」打開系統設定，在「覆蓋系統與App防護」清單下方按「＋」，從「應用程式」選 BarBeQ，再選「覆蓋系統防護」。"

    private var permissionHelp: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("為什麼需要輔助使用？").font(.headline)
            Text("BarBeQ 用這項權限辨識並點開選單列圖示。即使不授權，你仍可手動收起圖示。")
            if #available(macOS 27.3, *) {
                Text("macOS 27.3 起，這項權限改名為「覆蓋系統與App防護」，系統不會跳出提示，要自己加入。")
                Text(Self.addSteps)
                Text("只想開放部分 App 時，最後一步改選「選擇App」。")
            } else {
                Text("到「隱私權與安全性 → 輔助使用」開啟 BarBeQ。若清單中沒有，按「＋」從「應用程式」加入。")
            }
            Button("打開系統設定") {
                showingPermissionHelp = false
                ItemScanner.openPrivacySettings()
            }
        }
        .fixedSize(horizontal: false, vertical: true).frame(width: 300).padding(16)
    }

    private func placementCard(_ title: String, _ items: [BarItem], _ profile: Profile) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline)
            VStack(spacing: 0) {
                if items.isEmpty { Text("目前沒有其他 App 的圖示").foregroundStyle(.secondary).frame(maxWidth: .infinity, minHeight: 42) }
                ForEach(items) { item in
                    if item != items.first { Divider().padding(.leading, 46) }
                    HStack(spacing: 10) {
                        if let symbol = item.symbol { IconChip(symbol: symbol, color: .gray, size: 22) }
                        else { Image(nsImage: item.appIcon).resizable().frame(width: 22, height: 22).accessibilityHidden(true) }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.name).lineLimit(1).truncationMode(.middle).help(item.name)
                            if item.followsOthers { note("不在「應用程式」資料夾，收起任何圖示時也會消失") }
                        }
                        Spacer(minLength: 12)
                        Picker(item.name, selection: Binding(get: { profile.placement(of: item.id) }, set: { settings.setPlacement($0, of: item.id, in: profile.id) })) {
                            Text("顯示").tag(Placement.shown); Text("收起").tag(Placement.collapsed); Text("隱藏").tag(Placement.hidden)
                        }
                        .pickerStyle(.segmented).labelsHidden().fixedSize()
                    }
                    .padding(.horizontal, 14).frame(minHeight: 42)
                }
            }
            .cardSurface()
        }
    }

    // MARK: 展開方式

    @ViewBuilder private var behaviorPage: some View {
        VStack(spacing: 0) {
            row("點一下烤肉串") {
                Picker("點一下烤肉串", selection: $settings.grillOnClick) {
                    Text("展開／收起").tag(false)
                    Text("打開烤盤").tag(true)
                }.pickerStyle(.segmented).labelsHidden().fixedSize()
            }
            Divider().padding(.leading, 14)
            row("展開後自動收回") {
                Picker("展開後自動收回", selection: $settings.autoHideDelay) {
                    Text("5 秒").tag(5); Text("10 秒").tag(10); Text("30 秒").tag(30); Text("不收回").tag(0)
                }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
            }
            Divider().padding(.leading, 14)
            row("滑鼠停在選單列時展開") { Toggle("滑鼠停在選單列時展開", isOn: $settings.revealOnHover).labelsHidden().toggleStyle(.switch) }
        }
        .cardSurface()
        note(settings.grillOnClick ? "⇧ 點擊可展開或收起圖示。" : "⇧ 點擊可打開烤盤，搜尋圖示或調整收納位置。")
        note("滑鼠還在選單列上，或有選單開著時，不會收回。")
        Text("快捷鍵").font(.headline)
        VStack(spacing: 0) {
            ForEach(HotKeyAction.allCases, id: \.self) { action in
                if action != .toggle { Divider().padding(.leading, 14) }
                row(action.title) { ShortcutRecorder(action: action) }
            }
        }
        .cardSurface()
        Text("啟動").font(.headline)
        row("登入時自動打開") { Toggle("登入時自動打開", isOn: Binding(get: { launchAtLogin }, set: setLaunchAtLogin)).labelsHidden().toggleStyle(.switch) }.cardSurface()
        if let loginProblem { banner(loginProblem) }
    }

    private func setLaunchAtLogin(_ on: Bool) {
        do { on ? try SMAppService.mainApp.register() : try SMAppService.mainApp.unregister(); loginProblem = nil }
        catch { loginProblem = "沒辦法更改：\(error.localizedDescription)" }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    // MARK: 情境

    @ViewBuilder private var profilesPage: some View {
        note("每個情境各自記住哪些圖示要收起來，符合條件時自動換過去。同時符合好幾個時，指定 App 的優先，其餘由上往下；都不符合就用第一個。")
        ForEach($settings.profiles) { $profile in
            VStack(spacing: 0) {
                HStack {
                    TextField("名稱", text: $profile.name).textFieldStyle(.plain).font(.headline)
                    if profile.id == controller.activeProfile.id { Text("使用中").font(.caption).foregroundStyle(Theme.accent) }
                    if settings.profiles.count > 1 {
                        Button { deleting = profile } label: { Image(systemName: "trash") }.buttonStyle(.borderless).accessibilityLabel("刪除\(profile.name)")
                    }
                }
                .padding(.horizontal, 14).frame(minHeight: 42)
                Divider().padding(.leading, 14)
                row(profile.id == settings.profiles.first?.id ? "什麼時候使用（都不符合時也用這個）" : "什麼時候使用") { conditionPicker($profile.condition) }
            }
            .cardSurface()
        }
        Button { _ = settings.addProfile(copying: controller.activeProfile.id) } label: { Label("新增情境", systemImage: "plus") }
        note("新的情境會先照抄目前的圖示設定，再到「圖示」頁調整。")
            .confirmationDialog("刪除「\(deleting?.name ?? "")」？", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), presenting: deleting) { profile in
                Button("刪除", role: .destructive) { settings.removeProfile(profile.id) }
            } message: { _ in Text("這個情境的圖示設定會一起刪掉。") }
    }

    private func conditionPicker(_ condition: Binding<Condition>) -> some View {
        Menu(Self.title(of: condition.wrappedValue)) {
            ForEach([Condition.manual, .externalDisplay, .builtInOnly, .battery, .wallPower], id: \.title) { option in
                Button(Self.title(of: option)) { condition.wrappedValue = option }
            }
            Divider()
            Button("使用指定的 App 時…") { chooseApp { condition.wrappedValue = .app($0) } }
        }
        .fixedSize()
    }

    private static func title(of condition: Condition) -> String {
        if case .app(let id) = condition { return "使用 \(BarController.appURL(id).map { FileManager.default.displayName(atPath: $0.path) } ?? id) 時" }
        return condition.title
    }

    private func chooseApp(_ done: @escaping (String) -> Void) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]; panel.directoryURL = URL(fileURLWithPath: "/Applications"); panel.prompt = "選擇"
        panel.begin { if $0 == .OK, let id = panel.url.flatMap(Bundle.init(url:))?.bundleIdentifier { done(id) } }
    }

    // MARK: 關於

    private var aboutPage: some View {
        VStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 112, height: 112).accessibilityHidden(true)
            Text("BarBeQ").font(.title.bold())
            Text("版本 \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")").foregroundStyle(.secondary)
            if let updater { UpdateControls(updater: updater) }
            note("BarBeQ 不記錄你的操作。\n隱藏圖示用的是 macOS 沒有公開的功能，系統更新後可能暫時失效；那時圖示會全部照常顯示。")
                .multilineTextAlignment(.center).frame(maxWidth: 380)
        }
        .frame(maxWidth: .infinity).padding(.top, 30)
    }
}

private struct UpdateControls: View {
    let updater: SPUUpdater
    @State private var canCheck = false
    @State private var automatic = false

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 20) {
                Toggle("自動檢查新版本", isOn: Binding(
                    get: { automatic },
                    set: { updater.automaticallyChecksForUpdates = $0 }
                )).toggleStyle(.switch)
                Button("立即檢查") { updater.checkForUpdates() }.disabled(!canCheck)
            }
            Text("開啟後每天向 GitHub 檢查一次，確認更新後才會下載安裝。")
                .font(.callout).foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
        .onReceive(updater.publisher(for: \.canCheckForUpdates)) { canCheck = $0 }
        .onReceive(updater.publisher(for: \.automaticallyChecksForUpdates)) { automatic = $0 }
    }
}

extension Condition {
    var title: String {
        switch self {
        case .manual: "只用手動切換"
        case .externalDisplay: "接著外接螢幕時"
        case .builtInOnly: "只有內建螢幕時"
        case .battery: "使用電池時"
        case .wallPower: "接著電源時"
        case .app(let id): id
        }
    }
}
