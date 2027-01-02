import SwiftUI
import UniformTypeIdentifiers

struct GrillView: View {
    @ObservedObject var settings: Settings
    @ObservedObject var controller: BarController
    let close: () -> Void
    let preferences: () -> Void
    @State private var query = ""
    @State private var tuckedOnly = true
    @FocusState private var searching: Bool
    @State private var selected: BarItem?
    @State private var dragSession = UUID()
    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static func results(_ items: [BarItem], in profile: Profile, tuckedOnly: Bool, query: String) -> [BarItem] {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let lookup = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return profile.orderedKeys(items.map(\.id)).compactMap { lookup[$0] }.filter {
            if !text.isEmpty { return $0.name.localizedStandardContains(text) || $0.id.localizedStandardContains(text) }
            return !tuckedOnly || profile.isPinned($0.id) || profile.placement(of: $0.id) != .shown
        }
    }

    var body: some View {
        let profile = controller.activeProfile
        VStack(spacing: 12) {
            HStack {
                Image(nsImage: SkewerIcon.image(isOpen: false)).foregroundStyle(.orange).accessibilityHidden(true)
                    .rotationEffect(.degrees(appeared || reduceMotion ? 0 : -40))
                Text("BarBeQ").font(.system(size: 18, weight: .bold, design: .rounded))
                Text(profile.name).lineLimit(1).foregroundStyle(.secondary)
                Spacer()
                Button("重新掃描", systemImage: "arrow.clockwise") { controller.rescan() }.help("重新掃描")
                Button("設定", systemImage: "gearshape") { close(); preferences() }.help("設定")
            }.labelStyle(.iconOnly).buttonStyle(.borderless)
            if let selected {
                GrillMenuView(item: selected, back: { self.selected = nil },
                              native: { openNative(selected) }, close: close)
                    .id(selected.id)
            } else {
                grid(profile)
            }
        }
        .padding(16).frame(width: 410).tint(Theme.accent)
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(duration: 0.32, bounce: 0.22)) { appeared = true }
        }
        .onChange(of: profile.id) { selected = nil }
    }

    private func grid(_ profile: Profile) -> some View {
        let items = Self.results(controller.items + ItemScanner.systemItems, in: profile, tuckedOnly: tuckedOnly, query: query)
        let keys = items.map(\.id)
        return VStack(spacing: 12) {
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("搜尋所有圖示", text: $query).textFieldStyle(.plain).focused($searching)
                    .onSubmit { if let first = items.first { open(first) } }
                if query.isEmpty {
                    Picker("範圍", selection: $tuckedOnly) {
                        Text("已收納").tag(true)
                        Text("全部").tag(false)
                    }.labelsHidden().pickerStyle(.segmented).fixedSize()
                } else {
                    Button("清除搜尋", systemImage: "xmark.circle.fill") { query = "" }.labelStyle(.iconOnly).buttonStyle(.plain)
                }
            }.padding(8).cardSurface()
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 5), spacing: 6) {
                    ForEach(items) { item in
                        GrillButton(item: item, placement: profile.placement(of: item.id),
                                    pinned: profile.isPinned(item.id),
                                    pin: { settings.toggleGrillPin(item.id, in: profile.id) },
                                    open: { open(item) }, native: { openNative(item) },
                                    change: { settings.setPlacement($0, of: item.id, in: profile.id) })
                            .draggable(GrillDrag(session: dragSession, profile: profile.id, key: item.id))
                            .modifier(GrillDrop(session: dragSession, target: item.id, profile: profile, keys: keys) { source in
                                settings.moveGrillItem(source, onto: item.id, visible: keys, in: profile.id)
                            })
                    }
                }.padding(.vertical, 3)
                .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: keys)
            }
            .overlay {
                if items.isEmpty {
                    VStack(spacing: 8) {
                        Text(query.isEmpty ? "目前沒有收納中的圖示" : "找不到符合的圖示").foregroundStyle(.secondary)
                        Button("查看全部圖示") { query = ""; tuckedOnly = false }
                    }
                }
            }
            .frame(height: 154)
            HStack {
                if let problem = controller.problem {
                    Text(problem).lineLimit(2).help(problem)
                } else if !controller.hasFullAccess {
                    Button("檢查輔助使用權限") { close(); preferences() }
                } else {
                    Text("同組拖曳排序 · 右鍵固定").foregroundStyle(.secondary)
                }
                Spacer()
                Button(controller.reveal == .none ? "展開" : "收起") { close(); controller.toggle() }
                Button("顯示全部") { close(); controller.setReveal(.all) }
            }.font(.callout)
        }
        .onAppear { searching = true }
        .onExitCommand { if query.isEmpty { close() } else { query = "" } }
    }

    private func open(_ item: BarItem) {
        if item.symbol != nil { openNative(item) }
        else { selected = item }
    }

    private func openNative(_ item: BarItem) {
        close()
        // 已顯示的系統項目無法代按，改讓使用者調整位置。
        if item.symbol != nil && controller.activeProfile.placement(of: item.id) == .shown {
            preferences()
        } else {
            controller.open(item.id)
        }
    }
}

private struct GrillButton: View {
    let item: BarItem
    let placement: Placement
    let pinned: Bool
    let pin: () -> Void
    let open: () -> Void
    let native: () -> Void
    let change: (Placement) -> Void
    @State private var hovering = false

    private var chipColor: Color {
        switch item.id {
        case SystemItem.battery.key: .green
        case SystemItem.wifi.key, SystemItem.bluetooth.key: .blue
        case SystemItem.displays.key, SystemItem.screenMirroring.key: .indigo
        default: .gray
        }
    }

    var body: some View {
        let label = placement == .hidden ? "隱藏" : placement == .collapsed ? "收起" : "顯示"
        let action = item.symbol == nil ? "嘗試開啟選單" : placement == .shown ? "打開 BarBeQ 設定" : "在選單列顯示"
        Button(action: open) {
            VStack(spacing: 5) {
                Group {
                    if let symbol = item.symbol { IconChip(symbol: symbol, color: chipColor, size: 32) }
                    else { Image(nsImage: item.appIcon).resizable() }
                }.frame(width: 36, height: 36)
                .overlay(alignment: .topLeading) {
                    if pinned {
                        Image(systemName: "pin.fill").font(.caption2).foregroundStyle(.white)
                            .padding(4).background(Theme.accent, in: Circle()).offset(x: -6, y: -3)
                    }
                }
                .overlay(alignment: .bottomTrailing) {
                    if placement == .hidden {
                        Image(systemName: "eye.slash.fill").font(.caption2).padding(3).background(.regularMaterial, in: Circle())
                    }
                }
                Text(item.name).font(.caption).lineLimit(1).truncationMode(.middle)
            }.frame(maxWidth: .infinity).frame(height: 70)
            .background(.orange.opacity(hovering ? 0.13 : 0), in: RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).onHover { hovering = $0 }
        .help("\(item.name) · \(label) · " + action)
        .accessibilityLabel(item.name).accessibilityValue(pinned ? "已固定，" + label : label).accessibilityHint(action)
        .accessibilityAction(named: pinned ? "取消固定" : "固定在烤盤") { pin() }
        .contextMenu {
            Button(pinned ? "取消固定" : "固定在烤盤", systemImage: pinned ? "pin.slash" : "pin", action: pin)
            if item.symbol == nil { Button("打開原生選單", systemImage: "menubar.rectangle", action: native) }
            Divider()
            Picker("圖示位置", selection: Binding(get: { placement }, set: change)) {
                Text("顯示").tag(Placement.shown)
                Text("收起").tag(Placement.collapsed)
                Text("隱藏").tag(Placement.hidden)
            }.pickerStyle(.inline)
        }
    }
}

private struct GrillDrag: Codable, Transferable {
    let session: UUID
    let profile: UUID
    let key: String
    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .init(exportedAs: "net.yuchenhome.barbeq.grill-item"))
            .visibility(.ownProcess)
    }
}

private struct GrillDrop: ViewModifier {
    let session: UUID
    let target: String
    let profile: Profile
    let keys: [String]
    let move: (String) -> Void
    @State private var targeted = false

    func body(content: Content) -> some View {
        content.overlay {
            if targeted { RoundedRectangle(cornerRadius: 12).stroke(Theme.accent, lineWidth: 2).allowsHitTesting(false) }
        }
        .dropDestination(for: GrillDrag.self) { values, _ in
            guard values.count == 1, let value = values.first, value.session == session, value.profile == profile.id else { return false }
            let source = value.key
            guard keys.contains(source), source != target, profile.isPinned(source) == profile.isPinned(target) else { return false }
            move(source)
            return true
        } isTargeted: { targeted = $0 }
        .accessibilityAdjustableAction { direction in
            let group = keys.filter { profile.isPinned($0) == profile.isPinned(target) }
            guard let index = group.firstIndex(of: target) else { return }
            let neighbor = index + (direction == .increment ? 1 : -1)
            if group.indices.contains(neighbor) { move(group[neighbor]) }
        }
    }
}
