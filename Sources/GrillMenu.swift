import SwiftUI

/// AX 物件只留在這次開啟的選單裡。畫面只收到文字與一次性的識別碼。
actor GrillMenu {
    struct Row: Identifiable {
        let id = UUID()
        let title: String
        let enabled: Bool
        let checked: Bool
        let submenu: Bool
    }

    private let bundleID: String
    private var root: AXUIElement?
    private struct Entry {
        let element: AXUIElement
        let parent: UUID?
        let row: Row
    }
    private var entries: [UUID: Entry] = [:]

    init(_ bundleID: String) { self.bundleID = bundleID }

    private func attribute(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, key as CFString, &value) == .success else { return nil }
        return value
    }

    private func children(_ element: AXUIElement) -> [AXUIElement] {
        attribute(element, kAXChildrenAttribute) as? [AXUIElement] ?? []
    }

    private func menu(of element: AXUIElement) -> AXUIElement? {
        children(element).first { attribute($0, kAXRoleAttribute) as? String == kAXMenuRole }
    }

    private func validElement(_ id: UUID) -> AXUIElement? {
        guard let icon = ItemScanner.firstIcon(bundleID), let root, CFEqual(root, icon) else { return nil }
        var current: UUID? = id
        while let key = current {
            guard !Task.isCancelled, let entry = entries[key], entry.row.enabled else { return nil }
            let owner = if let parentID = entry.parent { entries[parentID]?.element } else { Optional(icon) }
            guard let owner, let parent = menu(of: owner),
                  children(parent).contains(where: { CFEqual($0, entry.element) }),
                  attribute(entry.element, kAXRoleAttribute) as? String == kAXMenuItemRole,
                  attribute(entry.element, kAXTitleAttribute) as? String == entry.row.title,
                  attribute(entry.element, kAXEnabledAttribute) as? Bool == true else { return nil }
            current = entry.parent
        }
        return entries[id]?.element
    }

    // 一次只讀一層。讀不到標準選單就交還原 App，不猜測自訂控制項。
    func rows(under id: UUID?) -> [Row] {
        guard !Task.isCancelled else { return [] }
        let icon: AXUIElement?
        if let id { icon = validElement(id) } else { icon = ItemScanner.firstIcon(bundleID); root = icon }
        guard let icon, let parent = menu(of: icon) else { return [] }
        var ancestors = [UUID: Entry]()
        var current = id
        while let key = current, let entry = entries[key] {
            guard ancestors.count < 12 else { return [] }
            ancestors[key] = entry
            current = entry.parent
        }
        entries = ancestors
        let deadline = ContinuousClock.now + .seconds(2)
        var rows: [Row] = []
        let nodes = children(parent)
        guard nodes.count <= 250 else { return [] }
        for node in nodes {
            guard !Task.isCancelled, ContinuousClock.now < deadline else { return [] }
            guard attribute(node, kAXRoleAttribute) as? String == kAXMenuItemRole else { continue }
            let title = attribute(node, kAXTitleAttribute) as? String ?? ""
            if title.isEmpty && (rows.last?.title.isEmpty ?? true) { continue }
            let row = Row(title: title, enabled: attribute(node, kAXEnabledAttribute) as? Bool == true,
                          checked: !(attribute(node, kAXMenuItemMarkCharAttribute) as? String ?? "").isEmpty,
                          submenu: menu(of: node) != nil)
            entries[row.id] = Entry(element: node, parent: id, row: row)
            rows.append(row)
        }
        if rows.last?.title.isEmpty == true { rows.removeLast() }
        return rows
    }

    func choose(_ id: UUID) -> Bool {
        guard let element = validElement(id), !Task.isCancelled,
              entries[id]?.row.submenu == false, menu(of: element) == nil else { return false }
        var actions: CFArray?
        guard AXUIElementCopyActionNames(element, &actions) == .success,
              (actions as? [String])?.contains(kAXPressAction) == true, !Task.isCancelled else { return false }
        entries.removeAll()
        return AXUIElementPerformAction(element, kAXPressAction as CFString) == .success
    }
}

struct GrillMenuView: View {
    let item: BarItem
    let back: () -> Void
    let native: () -> Void
    let close: () -> Void
    @State private var session: GrillMenu
    @State private var path: [GrillMenu.Row] = []
    @State private var rows: [GrillMenu.Row] = []
    @State private var loading = true
    @State private var selection: UUID?
    @State private var failed = false
    @State private var leaving = false

    init(item: BarItem, back: @escaping () -> Void, native: @escaping () -> Void, close: @escaping () -> Void) {
        self.item = item
        self.back = back
        self.native = native
        self.close = close
        _session = State(initialValue: GrillMenu(item.id))
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Button("返回", systemImage: "chevron.left", action: goBack)
                Text(path.last?.title ?? item.name).font(.headline).lineLimit(1)
                Spacer()
                Button("原生選單") { leaving = true; native() }.disabled(selection != nil)
            }
            Divider()
            if loading {
                Spacer()
                ProgressView("讀取選單…").controlSize(.small)
                Spacer()
            } else if failed || rows.isEmpty {
                Spacer()
                Text(failed ? "無法確認操作結果，請查看原 App。" : "請使用原生選單。").foregroundStyle(.secondary)
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 1) {
                        ForEach(rows) { row in
                            if row.title.isEmpty { Divider().padding(.vertical, 3) }
                            else {
                                Button {
                                    if row.submenu { loading = true; path.append(row) }
                                    else { selection = row.id }
                                } label: {
                                    HStack {
                                        Image(systemName: "checkmark").opacity(row.checked ? 1 : 0)
                                        Text(row.title).lineLimit(1).truncationMode(.middle)
                                        Spacer()
                                        if row.submenu { Image(systemName: "chevron.right") }
                                        if selection == row.id { ProgressView().controlSize(.mini) }
                                    }.padding(.horizontal, 8).frame(height: 28).contentShape(Rectangle())
                                }
                                .buttonStyle(.borderless).disabled(!row.enabled || selection != nil)
                                .help(row.title)
                                .accessibilityLabel(row.title)
                                .accessibilityValue((row.checked ? "已勾選" : "") + (row.submenu ? "子選單" : ""))
                            }
                        }
                    }
                }.id(path.last?.id)
            }
        }
        .frame(height: 231)
        .onExitCommand(perform: goBack)
        .task(id: path.last?.id) {
            let result = await session.rows(under: path.last?.id)
            guard !Task.isCancelled, !leaving else { return }
            if result.isEmpty && path.isEmpty { native(); return }
            rows = result
            loading = false
        }
        .task(id: selection) {
            guard let selection else { return }
            let done = await session.choose(selection)
            guard !Task.isCancelled, !leaving else { return }
            if done { close() } else { failed = true; self.selection = nil }
        }
    }

    private func goBack() {
        if path.isEmpty || selection != nil { leaving = true; back() }
        else { failed = false; loading = true; path.removeLast() }
    }
}
