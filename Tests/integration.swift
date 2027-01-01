// 用真正的 AppDelegate 測試；只會藏測試圖示，約 40 秒。由 Tests/integration.sh 執行。
import AppKit
import SwiftUI
setvbuf(stdout, nil, _IONBF, 0)
let out = CommandLine.arguments[1], targetApp = CommandLine.arguments[2], target = CommandLine.arguments[3]
_ = MainActor.assumeIsolated { NSApplication.shared.setActivationPolicy(.accessory) }
func wait(_ seconds: Double) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
var failures = 0
func check(_ name: String, _ ok: Bool, _ detail: Any = "") { print(ok ? "通過" : "失敗", name, detail); if !ok { failures += 1 } }
/// 選單列右半邊的畫面（RGBA）。
func shot() -> [UInt8] {
    let path = NSTemporaryDirectory() + "barbeq-shot.png", task = Process()
    task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); task.arguments = ["-x", "-R700,0,1220,30", path]
    try! task.run(); task.waitUntilExit()
    let image = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: path)))!, w = 1220, h = 30
    var pixels = [UInt8](repeating: 0, count: w * h * 4)
    let context = CGContext(data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.draw(image.cgImage!, in: CGRect(x: 0, y: 0, width: w, height: h))
    return pixels
}
/// 測試圖示的洋紅色點數，完整顯示時約 960 點。選單列在非使用中的螢幕會變暗，所以比紅、藍和綠的差距，不看亮度。
func magenta() -> Int { let p = shot(); return stride(from: 0, to: p.count, by: 4).filter { Int(p[$0]) - Int(p[$0 + 1]) > 50 && Int(p[$0 + 2]) - Int(p[$0 + 1]) > 50 }.count }
func visible() -> Bool { magenta() > 400 }
func absent() -> Bool { magenta() < 20 }
func openTarget() { let task = Process(); task.executableURL = URL(fileURLWithPath: "/usr/bin/open"); task.arguments = ["-g", targetApp]; try! task.run(); task.waitUntilExit(); wait(2) }
func closeTarget() { NSRunningApplication.runningApplications(withBundleIdentifier: target).forEach { $0.forceTerminate() }; wait(1) }

func capture(_ name: String) { let bar = Process(); bar.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); bar.arguments = ["-x", "-R900,0,1020,30", "\(out)/\(name).png"]; try! bar.run(); bar.waitUntilExit() }

@MainActor func run() {
    let app = AppDelegate.shared, settings = app.settings, controller = app.controller
    openTarget()
    app.applicationDidFinishLaunching(Notification(name: NSApplication.didFinishLaunchingNotification)); wait(2)
    check("系統支援、有輔助使用權限", controller.problem == nil && ItemScanner.hasAccess(to: target))
    // 執行中的 App 多時，第一次掃描會超過 2 秒。
    for _ in 0..<16 where !controller.items.contains(where: { $0.id == target }) { wait(0.5) }
    check("掃描到測試圖示", controller.items.contains { $0.id == target }, controller.items.map(\.name))
    let count = magenta(); check("一開始看得到測試圖示", count > 400, count)
    let first = settings.profiles[0].id
    settings.autoHideDelay = 0
    settings.setPlacement(.collapsed, of: target, in: first); wait(1.2)
    check("設成收起後從選單列消失", absent(), magenta())
    // 拿掉自己的圖示後畫面有變，代表收起時它真的在上面。只比左半邊，避開會動的圖示。
    func left() -> [UInt8] { let p = shot(); return (0..<30).flatMap { Array(p[($0 * 1220 * 4)..<(($0 * 1220 + 560) * 4)]) } }
    let with = left(); app.statusItem?.isVisible = false; wait(1); let without = left(); app.statusItem?.isVisible = true; wait(1)
    let changed = zip(with, without).filter { abs(Int($0) - Int($1)) > 40 }.count
    check("收起時烤肉串自己還在", changed > 150, changed)
    capture("bar-closed")
    controller.toggle(); wait(1.2); capture("bar-open"); check("按一下展開", visible())
    controller.toggle(); wait(1.2); check("再按一下收起", absent())
    settings.setPlacement(.hidden, of: target, in: first); controller.toggle(); wait(1.2); check("隱藏的圖示，一般展開不會出現", absent())
    controller.setReveal(.all); wait(1.2); check("顯示全部時會出現", visible())
    settings.autoHideDelay = 2; controller.setReveal(.all); wait(1); let early = controller.reveal; wait(2.5)
    check("時間到自動收回", early == .all && controller.reveal == .none && absent())
    controller.setReveal(.all); wait(0.6); settings.autoHideDelay = 0; wait(1.2)
    check("展開時改成不收回，不會馬上收起來", controller.reveal == .all); controller.setReveal(.none)
    settings.autoHideDelay = 0
    // 沒設定過的 App 後來才開，不能被擋住
    settings.setPlacement(.shown, of: target, in: first); settings.setPlacement(.collapsed, of: SystemItem.screenMirroring.key, in: first); wait(0.5)
    closeTarget(); openTarget(); wait(1)
    check("限制生效時才開的新 App 照常出現", visible())
    // 情境
    settings.setPlacement(.shown, of: SystemItem.screenMirroring.key, in: first)
    let second = settings.addProfile(copying: first); settings.setPlacement(.collapsed, of: target, in: second); wait(1.2)
    check("新情境不影響目前的", visible())
    controller.editing = second; wait(1.2); check("調整另一個情境時先換過去", absent())
    controller.editing = nil; wait(1.2); check("離開後恢復", visible())
    settings.pinnedProfile = second; wait(1.2); check("手動切換情境", absent())
    let menu = app.makeMenu(); check("右鍵選單列出收起來的圖示與情境", menu.items.contains { $0.representedObject as? String == target && $0.image != nil } && menu.items.contains { $0.submenu?.items.count == 4 }, menu.items.map(\.title))
    settings.removeProfile(second); wait(1.2); check("刪除使用中的情境後回到第一個", visible() && settings.pinnedProfile == nil)
    // 設定讀回
    let again = Settings(); check("設定有存檔", again.profiles == settings.profiles && again.autoHideDelay == 0)
    // 設定視窗畫面
    settings.setPlacement(.collapsed, of: target, in: first); _ = settings.addProfile(copying: first); settings.profiles[1].condition = .externalDisplay; controller.rescan(); wait(1)
    for dark in [false, true] { for page in SettingsPage.allCases where !dark || page == .items {
        let window = app.makeWindow(page: page)
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) - 1)
        window.setFrameOrigin(NSPoint(x: 40, y: 200)); window.orderFrontRegardless(); wait(0.8)
        let task = Process(); task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); task.arguments = ["-x", "-o", "-l", "\(window.windowNumber)", "\(out)/\(page.rawValue)\(dark ? "-dark" : "").png"]
        try! task.run(); task.waitUntilExit(); window.orderOut(nil)
    } }
    controller.stop(); wait(1.2); check("結束時全部還原", visible())
    closeTarget()
}
MainActor.assumeIsolated { run() }
print(failures == 0 ? "全部通過" : "\(failures) 項失敗"); exit(failures == 0 ? 0 : 1)
