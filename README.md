<p align="center">
  <img src="docs/screenshots/icon.png" width="128" alt="BarBeQ 烤肉串圖示">
</p>

<h1 align="center">BarBeQ</h1>

<p align="center">
  <strong>Let your bar be cute.</strong><br>
  把擠滿選單列的圖示串成一串，想用時點一下。
</p>

<p align="center">
  <a href="https://github.com/stone5202/BarBeQ/releases/latest/download/BarBeQ.dmg"><strong>下載 BarBeQ.dmg</strong></a>
  · <a href="CHANGELOG.md">更新紀錄</a>
  · <a href="README.en.md">English</a>
</p>

<p align="center">
  <sub>0.2.0 測試版 · macOS 27 以上 · Apple 晶片 · 介面為繁體中文 · 免費、MIT 授權</sub>
</p>

<p align="center">
  <img src="docs/screenshots/items.png" width="700" alt="圖示頁：每個 App 和系統圖示都可以選顯示、收起或隱藏">
</p>

## 為什麼叫 BarBeQ

**Bar**，是 Mac 螢幕最上面那條選單列。**Be Q**，是 *be cute*。

App 越裝越多，選單列就越擠。BarBeQ 把它們像烤肉一樣串起來：平常只留一支烤肉串，其他的先收著，選單列就清爽又可愛。

## 三種熟度，自己決定

每個圖示都可以選一種放法：

| 放法 | 什麼時候看得到 | 適合 |
|---|---|---|
| **顯示** | 一直都在 | 每天會看的，例如電池、Wi‑Fi |
| **收起** | 點一下烤肉串 | 偶爾才用的，例如 VPN、雲端硬碟 |
| **隱藏** | 按住 <kbd>⌥</kbd> 再點烤肉串 | 幾乎不碰，但還是得開著的 |

用完不用收拾，過幾秒會自己收回去。

## 功能

**打開**
- 點一下烤肉串展開，再點一下收起。也可以設快捷鍵，或讓滑鼠停在選單列時自動展開。
- 在烤肉串上按右鍵，直接打開收起來的圖示，不必先展開。
- 5、10 或 30 秒後自動收回，也可以選擇不收回。滑鼠還在選單列上，或有選單開著時，不會收回。

**情境**
- 替不同場合各準備一串：接上外接螢幕、只用筆電螢幕、使用電池、接著電源，或打開某個 App 時，自動換成那一組。
- 也可以從右鍵選單手動切換。

**安心**
- 結束 BarBeQ，所有圖示就會回來。
- 新裝的 App 預設都會顯示，不會一裝好就找不到。
- 沒有帳號、廣告或使用統計，也不記錄你的操作。

<p align="center">
  <img src="docs/screenshots/behavior.png" width="700" alt="展開方式頁：自動收回時間、滑鼠停留展開、快捷鍵與登入時打開">
</p>

### 烤盤

![烤盤與固定圖示](docs/screenshots/grill.png)

按住 ⇧ 點烤肉串，或從右鍵選單選「打開烤盤」。輸入名稱會搜尋全部圖示，按 Return 選第一個結果。右鍵可更改目前情境的圖示位置。「展開方式」可對調單擊與 ⇧ 點擊的功能，或錄製烤盤快捷鍵。

右鍵選「固定在烤盤」，常用圖示會排在最前面，在「已收納」也看得到。將圖示拖到同組的另一個圖示上即可排序。固定與未固定各自排序，每個情境分開保存，不影響 macOS 選單列的排列。

點 App 圖示可在烤盤內操作支援輔助使用的選單和子選單。讀不到標準選單時，BarBeQ 會嘗試展開並按原圖示。也可以右鍵選「打開原生選單」。烤盤開合時竹籤會輕轉，開啟系統「減少動態效果」即可停用。

## 安裝

1. 下載並打開 [BarBeQ.dmg](https://github.com/stone5202/BarBeQ/releases/latest/download/BarBeQ.dmg)，把 BarBeQ 拖到「應用程式」。請不要放在其他資料夾，否則系統會把烤肉串也一起藏起來。
2. 打開 BarBeQ。公開版沒有經過 Apple 公證，第一次會被 macOS 擋下。到「系統設定 → 隱私權與安全性」，在最下方按「仍要打開」。
3. 在 BarBeQ 的「圖示」頁按「允許…」，照下面的步驟給權限。

### 給 BarBeQ 權限

這項權限用來辨識哪些 App 有選單列圖示，以及從右鍵選單替你打開它們。不給也能用，只是清單會列出所有執行中的 App，要自己認。

| macOS | 步驟 |
|---|---|
| **27.3 以上** | 在「隱私權與安全性 → 覆蓋系統與App防護」清單下方按「＋」，從「應用程式」選 BarBeQ，再選「覆蓋系統防護」。 |
| **27.0 到 27.2** | 在「隱私權與安全性 → 輔助使用」打開 BarBeQ。 |

從 27.3 開始，macOS 不再為這項權限跳出提示，所以要自己加入。

## 更新

在烤肉串上按右鍵，選「檢查更新…」，或到「設定 → 關於」打開每日檢查（預設關閉）。你確認後才會下載、核對簽章並重新啟動。

從 0.1.2 或更早的版本更新後，要重新允許一次權限：在系統設定的清單裡移除 BarBeQ，再重新加入。之後的更新會保留權限。從 0.1 升級需要手動下載安裝一次。

## 已知限制

- BarBeQ 使用 macOS 沒有公開的功能。系統更新後可能暫時失效，那時圖示會全部照常顯示。
- 有圖示收著時，「正在播放」這類即時動態也會暫時不見，展開就回來。
- 不在「應用程式」資料夾的 App，只要有圖示收起來，它的圖示也會跟著消失。
- 同一個 App 的多個圖示會一起收。時鐘和控制中心由系統固定顯示。

遇到問題或有想法，歡迎到 [Issues](https://github.com/stone5202/BarBeQ/issues) 告訴我。

<details>
<summary><strong>自己建置</strong></summary>

需要 Xcode 和 macOS 27.3 以上的 SDK。Sparkle 已經放在儲存庫裡。

```sh
git clone https://github.com/stone5202/BarBeQ.git
cd BarBeQ
./build.sh
```

把 `build/BarBeQ.app` 搬到 `/Applications` 再打開。有 Apple Development 憑證時會用它簽章，沒有時使用臨時簽章。

規則測試：

```sh
swiftc -swift-version 5 Sources/Rules.swift Tests/main.swift -o build/rules && ./build/rules
```

`Tests/integration.sh` 會真的改變選單列、截圖，並在 `/Applications` 暫放兩個測試 App。執行前請先結束 BarBeQ。

發布時，先遞增 `Info.plist` 的版本與 build，再執行 `SIGN_IDENTITY="BarBeQ Release Signing" ./build.sh` 和 `python3 -I tools/make-appcast.py`。把 `build/BarBeQ.dmg` 和 `build/appcast.xml` 一起附到最新的 Release。自行分支發布時，請換掉識別碼、簽章憑證、簽署金鑰和更新網址。

</details>

## 授權

[MIT](LICENSE)。更新功能使用 [Sparkle 2.11.1](Vendor/Sparkle/LICENSE)。
