# BarBeQ

<p align="center">
  <strong>繁體中文</strong> · <a href="README.en.md">English</a>
</p>

<p align="center">
  <img src="docs/screenshots/icon.png" width="128" alt="BarBeQ 烤肉串圖示">
</p>

把常用的圖示留在 Mac 選單列，偶爾用的收進烤肉串。想用時點一下烤肉串，用完讓它自動收回。

> 目前版本 0.1.1（測試版） · 介面語言為繁體中文

[下載 BarBeQ.dmg](https://github.com/stone5202/BarBeQ/releases/download/v0.1.1/BarBeQ.dmg) · [更新紀錄](CHANGELOG.md)

## 畫面

<p align="center">
  <img src="docs/screenshots/items.png" width="80%" alt="依情境設定 App 和系統圖示的顯示方式">
</p>
<p align="center">
  <img src="docs/screenshots/behavior.png" width="80%" alt="展開方式、自動收回時間和快捷鍵">
</p>

## 下載與使用

從 0.1 升級時，請先結束 BarBeQ，再照下方步驟安裝並選「取代」。

1. 從 [Releases](https://github.com/stone5202/BarBeQ/releases/latest) 下載並打開 [BarBeQ.dmg](https://github.com/stone5202/BarBeQ/releases/download/v0.1.1/BarBeQ.dmg)，把 BarBeQ 拖到「應用程式」，再退出 BarBeQ 磁碟。
2. 從「應用程式」打開 BarBeQ。公開版使用臨時簽章，未經 Apple 公證。若 macOS 擋下來，請先確認下載來源，再到「系統設定 → 隱私權與安全性」按「仍要打開」。
3. 在「圖示」頁按「允許…」授予輔助使用權限，讓 BarBeQ 列出選單列裡的 App。按「？」可查看手動授權步驟。

需要 macOS 27.0 以上和 Apple 晶片。

## 功能

**整理選單列**
- 「顯示」讓圖示留在選單列。「收起」的圖示點一下烤肉串就會出現。「隱藏」的圖示要按住 Option 再點烤肉串才會出現。
- 在烤肉串上按右鍵，可以直接打開收起的項目，也可以進入設定。

**展開方式**
- 滑鼠停在選單列就展開，過 5、10 或 30 秒自動收回，也可以選擇不收回。
- 可分別設定「展開／收起」和「顯示全部圖示」的快捷鍵，也能設定登入時自動打開。

**情境**
- 例如平常收起「顯示器」，接上外接螢幕時再讓它出現。
- 可手動切換，也能依螢幕、供電方式或指定的 App 自動切換。

**更新**

在「設定 → 關於」開啟自動檢查後，BarBeQ 每天向 GitHub 檢查一次。預設關閉。也可在烤肉串的右鍵選單選「檢查更新…」。確認後才會下載、驗證、安裝並重新啟動。0.1 沒有更新功能，第一次需手動安裝新版。

## 已知限制

- 0.1.1 使用未公開的 `MenuBarClientCore`，更新 macOS 後可能失效。限制生效時，系統可能一併隱藏「正在播放」和位於 `/Applications`、`/System` 以外的 App 圖示。結束 BarBeQ 可解除限制。
- 同一個 App 的多個圖示會一起收起。時鐘與控制中心無法隱藏。

## 自己建置

需要 Xcode 和 macOS 27.3 以上的 SDK。儲存庫已包含 Sparkle。

```sh
git clone https://github.com/stone5202/BarBeQ.git
cd BarBeQ
./build.sh
```

把 `build/BarBeQ.app` 搬到 `/Applications` 後再開啟。建置時優先使用 Apple Development 憑證，沒有憑證時使用臨時簽章。

更新使用 [Sparkle 2.11.1](Vendor/Sparkle/LICENSE)。發布者需遞增 Info.plist 中的版本與 build，用 `SIGN_IDENTITY=- ./build.sh` 建置，再以 `python3 -I tools/make-appcast.py` 產生簽署檔案。將 `build/BarBeQ.dmg` 和 `build/appcast.xml` 一起附到對應的 GitHub 最新的 Release。自行分支發布時請更換識別碼、金鑰和更新網址。 製作 DMG 時，Finder 可能會要求自動化權限。

### 規則測試

```sh
mkdir -p build
swiftc -swift-version 5 Sources/Rules.swift Tests/main.swift -o build/rules
./build/rules
```

另有整合測試，會截圖、改變選單列，並在 /Applications 暫放兩個名稱含唯一識別碼的測試 App。請先檢查腳本與測試環境。

## 授權

BarBeQ 以 [MIT 授權](LICENSE) 釋出。更新功能使用 [Sparkle 2.11.1](Vendor/Sparkle/LICENSE)。
