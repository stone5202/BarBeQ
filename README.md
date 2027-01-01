# BarBeQ 0.1

[English](README.en.md)

BarBeQ 是 macOS 選單列圖示收納工具。把常用的圖示留在選單列，偶爾用的收進烤肉串，需要時再展開。

| 操作 | 效果 |
| --- | --- |
| 點一下烤肉串 | 展開或收回設為「收起」的圖示 |
| 按住 Option 點一下 | 顯示全部圖示，包含設為「隱藏」的項目 |
| 按右鍵 | 開啟選單，直接操作收起的項目或進入設定 |

可設定滑鼠停留展開、自動收回、快捷鍵和登入時啟動。情境可手動切換，也能依螢幕、供電方式或指定 App 自動切換。

## 從原始碼安裝

需要 Apple Silicon、macOS 27.0 以上和含相應 SDK 的 Xcode。介面為繁體中文。

```sh
git clone --branch v0.1 https://github.com/stone5202/BarBeQ.git
cd BarBeQ
./build.sh
```

將 `build/BarBeQ.app` 搬到 `/Applications` 後開啟。在「系統設定 → 隱私權與安全性 → 輔助使用」允許 BarBeQ 讀取選單列圖示。建置時會優先使用 Apple Development 憑證，沒有憑證時使用臨時簽章。

## 已知限制

0.1 使用未公開的 `MenuBarClientCore`，更新 macOS 後可能失效。限制生效時，系統可能一併隱藏「正在播放」和位於 `/Applications`、`/System` 以外的 App 圖示。結束 BarBeQ 可解除限制。

同一個 App 的多個圖示會一起收起。時鐘與控制中心無法隱藏。

## 規則測試

```sh
mkdir -p build
swiftc -swift-version 5 Sources/Rules.swift Tests/main.swift -o build/rules
./build/rules
```

另有整合測試，會截圖、改變選單列，並刪除及重建 /Applications 下的 BarBeQ-Test.app 與 BarBeQ-Target.app。請先檢查腳本與測試環境。

[授權條款](LICENSE)
