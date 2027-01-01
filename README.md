<p align="center">
  <img src="docs/screenshots/icon.png" width="128" alt="Wi-Fi 自動登入的圖示">
</p>

<h1 align="center">Wi-Fi 自動登入</h1>

<p align="center">
  <strong>公用 Wi‑Fi 又要你按「同意」？讓它替你按。</strong><br>
  住在 Mac 選單列的小工具，被登入頁擋住時，自動按下同意、恢復網路。
</p>

<p align="center">
  <a href="https://github.com/stone5202/WiFiAutoLogin/releases/latest/download/WiFiAutoLogin.dmg"><strong>下載 WiFiAutoLogin.dmg</strong></a>
  · <a href="CHANGELOG.md">更新紀錄</a>
  · <a href="README.en.md">English</a>
</p>

<p align="center">
  <sub>0.1.1 測試版 · macOS 14 以上 · Apple 晶片 · 介面為繁體中文 · 免費、MIT 授權</sub>
</p>

<p align="center">
  <img src="docs/screenshots/menu.png" width="330" alt="選單列小視窗：目前網路、今天自動登入次數與最近動態">
</p>

## 它解決什麼問題

醫院、咖啡店、飯店的 Wi‑Fi 常要先打開網頁按「同意」，過一陣子又把你踢掉。通常要等到網頁打不開、訊息送不出去，你才會發現。

Wi‑Fi 自動登入會定時檢查網路。一被擋住，就在背景打開登入頁、勾選條款、按下同意，再確認網路真的恢復。

## 功能

| | |
|---|---|
| **自動按同意** | 自己找出「同意／確認／連線」按鈕，不用打開瀏覽器。 |
| **教學模式** | 登入頁比較特別、找不到按鈕時，你示範一次，之後照做。 |
| **斷線重連** | 斷線或一直沒有網路時，自動關掉 Wi‑Fi 再打開。可以個別關閉。 |
| **收掉系統視窗** | 登入成功後，關閉 macOS 自己跳出的登入視窗。 |
| **看得到紀錄** | 今天登入幾次、剛剛做了什麼，點一下選單列就知道。 |

## 只在你允許的地方動作

- **只處理清單裡的網路。** 沒加入的網路，它不會碰。
- **新的登入頁會先問你。** 同一個 Wi‑Fi 換了登入頁網域，要你按「允許」才會繼續。
- **不填密碼。** 需要帳號、密碼或付費的頁面，留給你自己處理。
- **憑證不明時會停下來。** 自簽憑證要你確認過才接受，憑證換了會再問一次。

<p align="center">
  <img src="docs/screenshots/networks.png" width="600" alt="自動登入的網路清單，每個網路可以教學、移除或設定斷線重連">
</p>

## 安裝

1. 下載並打開 [WiFiAutoLogin.dmg](https://github.com/stone5202/WiFiAutoLogin/releases/latest/download/WiFiAutoLogin.dmg)，把「Wi-Fi 自動登入」拖到「應用程式」。
2. 打開它。公開版沒有經過 Apple 公證，第一次會被 macOS 擋下。到「系統設定 → 隱私權與安全性」，在最下方按「仍要打開」。
3. 允許定位權限。macOS 規定有這項權限才讀得到 Wi‑Fi 名稱，App 不會讀取或記錄你的位置。
4. 連上要自動登入的 Wi‑Fi，點選單列圖示，按「加入自動登入」。

已經在用 [MyNetBatt](https://github.com/stone5202/MyNetBatt)？它內建同樣的功能，開其中一個就好。

## 更新

到「設定 → 一般 → 更新」按「立即檢查」，或打開「自動檢查新版本」，每天檢查一次。自動檢查預設關閉。你按下安裝後，才會下載、核對簽章並重新啟動。

從 0.1 更新後如果讀不到 Wi‑Fi 名稱，請重新允許一次定位權限。

## 隱私

- 沒有帳號、廣告或使用統計。
- 檢查網路時會連到 `captive.apple.com`，這也是 macOS 自己用的網址。檢查更新時會連到 GitHub。
- 清單和紀錄只存在這台 Mac。紀錄檔在 `~/Library/Application Support/WiFiAutoLogin/events.log`。

## 已知限制

- 只能處理「按一下同意就好」的登入頁。要輸入房號、簡訊驗證碼或帳號密碼的頁面不支援。
- 登入頁改版後可能找不到按鈕，這時用教學模式再示範一次。

遇到問題，請到 [Issues](https://github.com/stone5202/WiFiAutoLogin/issues) 回報，附上紀錄裡「頁面上的按鈕」那一行。貼上前先移除 Wi‑Fi 名稱等個人資料。

<details>
<summary><strong>自己建置</strong></summary>

需要 Xcode。Sparkle 已經放在儲存庫裡。

```sh
git clone https://github.com/stone5202/WiFiAutoLogin.git
cd WiFiAutoLogin
./build.sh                   # 開發版，在 build/
tools/portal-test/run.sh     # 登入頁按鈕判斷與網路狀態測試
```

發布時，先遞增 `Info.plist` 的版本與 build，再執行 `./build.sh --release` 和 `python3 -I tools/make-appcast.py`。把 `build/WiFiAutoLogin.dmg` 和 `build/appcast.xml` 一起附到最新的 Release。自行分支發布時，請換掉識別碼、簽章憑證、簽署金鑰和更新網址。

</details>

## 授權

[MIT](LICENSE)。更新功能使用 [Sparkle 2.11.1](Vendor/Sparkle/LICENSE)。
