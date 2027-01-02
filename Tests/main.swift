import Foundation
var failures = 0
func check(_ name: String, _ ok: Bool) { print(ok ? "通過" : "失敗", name); if !ok { failures += 1 } }
let own = "net.yuchenhome.barbeq"
var p = Profile(name: "a", placements: ["x.line": .collapsed, "x.vpn": .hidden, SystemItem.battery.key: .collapsed])
let running: Set<String> = ["x.line", "x.vpn", "x.new", own]
func list(_ r: Reveal) -> AllowList? { .make(profile: p, reveal: r, running: running, own: own) }
check("收起時藏起兩個 App 和電池", list(.none)?.bundleIDs == ["x.new", own] && list(.none)?.systemItems == [1, 2, 3, 4, 5, 6, 7, 8])
check("展開時只剩隱藏的那個不見", list(.collapsed)?.bundleIDs == ["x.line", "x.new", own] && list(.collapsed)?.systemItems.count == 9)
check("全部展開時不需要限制", list(.all) == nil)
check("沒設定過的 App 會顯示", list(.none)!.bundleIDs.contains("x.new"))
p.placements = ["x.gone": .collapsed]; check("要藏的 App 沒在執行就不限制", list(.none) == nil)
p.placements = [own: .hidden]; check("不會藏掉自己", list(.none) == nil)
p.placements = [own: .hidden, "x.line": .hidden]; check("藏別人時自己還在", list(.none)!.bundleIDs.contains(own))
p.placements = [SystemItem.clock.key: .hidden, SystemItem.controlCenter.key: .hidden]; check("時鐘和控制中心不給藏", list(.none) == nil)
let all = [Profile(name: "平常"), Profile(name: "外接", condition: .externalDisplay), Profile(name: "電池", condition: .battery), Profile(name: "簡報", condition: .app("k"))]
check("都不符合用第一組", all.active(in: Situation())?.name == "平常")
check("由上往下第一個符合", all.active(in: Situation(hasExternalDisplay: true, isOnBattery: true))?.name == "外接")
check("指定 App 優先", all.active(in: Situation(hasExternalDisplay: true, frontmostApp: "k"))?.name == "簡報")
check("沒有任何一組", [Profile]().active(in: Situation()) == nil)
check("安裝位置", InstallLocation.isKept("/Applications/Orca.app/Contents/x.app") && InstallLocation.isKept("/System/Library/a.app") && !InstallLocation.isKept("/Users/a/Applications/x.app") && !InstallLocation.isKept("/Applications2/x.app"))
let data = try! JSONEncoder().encode(all); check("存檔再讀回一樣", try! JSONDecoder().decode([Profile].self, from: data) == all)
var order = Profile(name: "測試", grillOrder: ["a", "b", "c", "d"])
order.move("c", onto: "a", visible: ["a", "c"])
check("篩選排序保留未列出的圖示位置", order.grillOrder == ["c", "b", "a", "d"])
order.move("c", onto: "d", visible: ["a", "b", "c", "d"])
check("往後拖到最後一格", order.grillOrder == ["b", "a", "d", "c"])
order.grillPins = ["d"]
check("固定優先且新圖示排在最後", order.orderedKeys(["b", "d", "e", "a"]) == ["d", "b", "a", "e"])
check("舊情境缺少排序與固定欄位仍可讀取", (try? JSONDecoder().decode([Profile].self, from: data))?.first?.orderedKeys(["z", "a"]) == ["z", "a"])
print(failures == 0 ? "全部通過" : "\(failures) 項失敗"); exit(failures == 0 ? 0 : 1)
