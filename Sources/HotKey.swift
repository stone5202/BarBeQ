import AppKit
import Carbon.HIToolbox
import SwiftUI

// 改自 MyNetBatt 的 HotKeys.swift：以 Carbon 註冊，不需要輔助使用權限。

struct HotKeyBinding: Codable, Equatable {
    var keyCode: UInt32
    var modifiers: UInt32
    var display: String
}

enum HotKeyAction: UInt32, CaseIterable {
    case toggle = 1, showAll, grill
    var title: String {
        switch self { case .toggle: "展開／收起"; case .showAll: "顯示全部圖示"; case .grill: "打開／關閉烤盤" }
    }
    var defaultsKey: String { "hotKey.\(rawValue)" }
}

@MainActor
final class HotKeyManager {
    static let shared = HotKeyManager()
    var onAction: ((HotKeyAction) -> Void)?
    private var refs: [HotKeyAction: EventHotKeyRef] = [:]
    private var handlerInstalled = false

    func binding(for action: HotKeyAction) -> HotKeyBinding? {
        UserDefaults.standard.data(forKey: action.defaultsKey).flatMap { try? JSONDecoder().decode(HotKeyBinding.self, from: $0) }
    }

    /// 組合鍵被佔用時回傳 false，並恢復原本的。
    func setBinding(_ binding: HotKeyBinding?, for action: HotKeyAction) -> Bool {
        let previous = self.binding(for: action)
        if let ref = refs.removeValue(forKey: action) { UnregisterEventHotKey(ref) }
        guard let binding else { UserDefaults.standard.removeObject(forKey: action.defaultsKey); return true }
        guard register(binding, for: action) else {
            if let previous { _ = register(previous, for: action) }
            return false
        }
        if let data = try? JSONEncoder().encode(binding) { UserDefaults.standard.set(data, forKey: action.defaultsKey) }
        return true
    }

    func registerAll() {
        for action in HotKeyAction.allCases { if let binding = binding(for: action) { _ = register(binding, for: action) } }
    }

    private func register(_ binding: HotKeyBinding, for action: HotKeyAction) -> Bool {
        if !handlerInstalled {
            handlerInstalled = true
            var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
                var id = EventHotKeyID()
                let status = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
                guard status == noErr, let action = HotKeyAction(rawValue: id.id) else { return status }
                Task { @MainActor in HotKeyManager.shared.onAction?(action) }
                return noErr
            }, 1, &type, nil, nil)
        }
        var ref: EventHotKeyRef?
        let id = EventHotKeyID(signature: 0x4242_5121, id: action.rawValue)
        guard RegisterEventHotKey(binding.keyCode, binding.modifiers, id, GetApplicationEventTarget(), 0, &ref) == noErr, let ref else { return false }
        refs[action] = ref
        return true
    }
}

/// 按一下開始錄製，接著按下組合鍵；Esc 取消。
struct ShortcutRecorder: View {
    let action: HotKeyAction
    @State private var binding: HotKeyBinding?
    @State private var failed = false
    @State private var monitor: Any?

    var body: some View {
        HStack(spacing: 8) {
            if failed { Text("這組按鍵不能用").font(.caption).foregroundStyle(.red) }
            Button { monitor == nil ? start() : stop() } label: {
                Text(monitor != nil ? "請按下組合鍵…" : binding?.display ?? "按一下錄製").frame(minWidth: 104)
            }
            .accessibilityLabel("\(action.title)的快捷鍵")
            if binding != nil, monitor == nil {
                Button { _ = HotKeyManager.shared.setBinding(nil, for: action); binding = nil } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                    .buttonStyle(.plain).accessibilityLabel("清除\(action.title)的快捷鍵")
            }
        }
        .onAppear { binding = HotKeyManager.shared.binding(for: action) }
        .onDisappear(perform: stop)
    }

    private func start() {
        failed = false
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == UInt16(kVK_Escape) { stop(); return nil }
            let flags = event.modifierFlags
            var modifiers: UInt32 = 0, display = ""
            for (flag, carbon, symbol) in [(NSEvent.ModifierFlags.control, controlKey, "⌃"), (.option, optionKey, "⌥"), (.shift, shiftKey, "⇧"), (.command, cmdKey, "⌘")] where flags.contains(flag) {
                modifiers |= UInt32(carbon); display += symbol
            }
            // 一定要有 ⌃、⌥ 或 ⌘，不然會攔走平常打字的按鍵。
            guard !flags.intersection([.control, .option, .command]).isEmpty else { NSSound.beep(); return nil }
            let names: [Int: String] = [kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫", kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓"]
            display += names[Int(event.keyCode)] ?? event.charactersIgnoringModifiers?.uppercased() ?? "?"
            let new = HotKeyBinding(keyCode: UInt32(event.keyCode), modifiers: modifiers, display: display)
            if HotKeyManager.shared.setBinding(new, for: action) { binding = new } else { failed = true }
            stop()
            return nil
        }
    }

    private func stop() { if let monitor { NSEvent.removeMonitor(monitor) }; monitor = nil }
}
