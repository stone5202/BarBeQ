# BarBeQ 0.1.1

[English](README.en.md)

BarBeQ 是 macOS 選單列圖示收納工具。把常用的圖示留在選單列，偶爾用的收進烤肉串，需要時再展開。

| 操作 | 效果 |
| --- | --- |
| 點一下烤肉串 | 展開或收回設為「收起」的圖示 |
| 按住 Option 點一下 | 顯示全部圖示，包含設為「隱藏」的項目 |
| 按右鍵 | 開啟選單，直接操作收起的項目或進入設定 |

可設定滑鼠停留展開、自動收回、快捷鍵和登入時啟動。情境可手動切換，也能依螢幕、供電方式或指定 App 自動切換。

[下載 0.1.1](https://github.com/stone5202/BarBeQ/releases/download/v0.1.1/BarBeQ.zip) · [更新紀錄](CHANGELOG.md)

解壓縮後將 BarBeQ 搬到「應用程式」再開啟。從 0.1 升級時，請先結束舊版。公開版使用臨時簽章，未經 Apple 公證。

## 從原始碼安裝

需要 Apple Silicon、macOS 27.0 以上和含 macOS 27.3 或以上 SDK 的 Xcode。介面為繁體中文。

```sh
git clone https://github.com/stone5202/BarBeQ.git
cd BarBeQ
./build.sh
```

將 `build/BarBeQ.app` 搬到 `/Applications` 後開啟。在「圖示」頁按「允許…」申請輔助使用權限，或按「？」查看手動授權方式。macOS 27.3 起可只允許指定的 App。建置時會優先使用 Apple Development 憑證，沒有憑證時使用臨時簽章。

## 更新

在「設定 → 關於」開啟自動檢查後，BarBeQ 每天向 GitHub 檢查一次。預設關閉。也可在烤肉串的右鍵選單選「檢查更新…」。確認後才會下載、驗證、安裝並重新啟動。0.1 沒有更新功能，第一次需手動安裝新版。

更新使用 [Sparkle 2.11.1](Vendor/Sparkle/LICENSE)。發布者需遞增 Info.plist 中的版本與 build，用 `SIGN_IDENTITY=- ./build.sh` 建置，再以 `python3 -I tools/make-appcast.py` 產生簽署檔案。將 `build/BarBeQ.zip` 和 `build/appcast.xml` 一起附到對應的 GitHub 最新正式版。自行分支發布時請更換識別碼、金鑰和更新網址。

## 已知限制

0.1.1 使用未公開的 `MenuBarClientCore`，更新 macOS 後可能失效。限制生效時，系統可能一併隱藏「正在播放」和位於 `/Applications`、`/System` 以外的 App 圖示。結束 BarBeQ 可解除限制。

同一個 App 的多個圖示會一起收起。時鐘與控制中心無法隱藏。

## 規則測試

```sh
mkdir -p build
swiftc -swift-version 5 Sources/Rules.swift Tests/main.swift -o build/rules
./build/rules
```

另有整合測試，會截圖、改變選單列，並在 /Applications 暫放兩個名稱含唯一識別碼的測試 App。請先檢查腳本與測試環境。

[授權條款](LICENSE)
