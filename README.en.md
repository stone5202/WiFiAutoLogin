<p align="center">
  <img src="docs/screenshots/icon.png" width="128" alt="Wi-Fi Auto Login icon">
</p>

<h1 align="center">Wi-Fi Auto Login</h1>

<p align="center">
  <strong>Public Wi‑Fi asking you to click Agree again? Let your Mac do it.</strong><br>
  A small menu bar app that accepts the login page for you and gets you back online.
</p>

<p align="center">
  <a href="https://github.com/stone5202/WiFiAutoLogin/releases/latest/download/WiFiAutoLogin.dmg"><strong>Download WiFiAutoLogin.dmg</strong></a>
  · <a href="CHANGELOG.en.md">Changelog</a>
  · <a href="README.md">繁體中文</a>
</p>

<p align="center">
  <sub>0.1.1 beta · macOS 14 or later · Apple silicon · Interface in Traditional Chinese · Free, MIT License</sub>
</p>

<p align="center">
  <img src="docs/screenshots/menu.png" width="330" alt="Menu bar panel with the current network, today's automatic logins and recent activity">
</p>

## Why

Wi‑Fi in hospitals, cafés and hotels often makes you open a page and click Agree, then kicks you off again later. You usually find out when a page won't load or a message won't send.

Wi-Fi Auto Login checks the connection at regular intervals. When a login page gets in the way, it opens the page in the background, ticks the terms, clicks Agree and makes sure you are really back online.

## Features

| | |
|---|---|
| **Clicks Agree for you** | Finds the Agree, Confirm or Connect button without opening a browser. |
| **Teach mode** | If a page is unusual, show it once and it repeats your steps. |
| **Reconnects** | Turns Wi‑Fi off and on when the connection drops or stays dead. Can be disabled per network. |
| **Cleans up** | Closes the login window macOS opens on its own once you are online. |
| **Shows its work** | See today's logins and recent activity from the menu bar. |

## It only acts where you allow it

- **Only networks on your list.** It leaves every other network alone.
- **New login pages need your OK.** If the same Wi‑Fi starts using another login domain, nothing happens until you allow it.
- **No passwords.** Pages that want an account, a password or a payment are left to you.
- **Stops at unknown certificates.** Self-signed certificates need your approval, and you are asked again if one changes.

<p align="center">
  <img src="docs/screenshots/networks.png" width="600" alt="List of networks with teach, remove and reconnect options">
</p>

## Install

1. Download and open [WiFiAutoLogin.dmg](https://github.com/stone5202/WiFiAutoLogin/releases/latest/download/WiFiAutoLogin.dmg), then drag the app to Applications.
2. Open it. The public build is not notarized by Apple, so macOS blocks it the first time. Go to System Settings → Privacy & Security and click Open Anyway at the bottom.
3. Allow Location access. macOS requires it for reading the Wi‑Fi name. The app never reads or records your location.
4. Join the Wi‑Fi you want to automate, click the menu bar icon and choose 加入自動登入 (Add to auto login).

Already using [MyNetBatt](https://github.com/stone5202/MyNetBatt)? It has the same feature built in, so you only need one of them.

## Updates

In Settings → 一般 (General) → 更新 (Updates), click 立即檢查 to check now, or turn on 自動檢查新版本 to check once a day. Automatic checks are off by default. An update is downloaded, verified and installed only after you confirm.

If the Wi‑Fi name is missing after updating from 0.1, allow Location access one more time.

## Privacy

- No accounts, ads or usage statistics.
- Connection checks contact `captive.apple.com`, the address macOS itself uses. Update checks contact GitHub.
- Your list and log stay on this Mac. The log is at `~/Library/Application Support/WiFiAutoLogin/events.log`.

## Known limitations

- It only handles pages where clicking Agree is enough. Room numbers, SMS codes and account logins are not supported.
- If a login page is redesigned, the button may not be found. Use teach mode to show it again.

Please report problems in [Issues](https://github.com/stone5202/WiFiAutoLogin/issues) with the log line that starts with 頁面上的按鈕 (buttons on the page). Remove personal details such as Wi‑Fi names first.

<details>
<summary><strong>Build from source</strong></summary>

Requires Xcode. Sparkle is included.

```sh
git clone https://github.com/stone5202/WiFiAutoLogin.git
cd WiFiAutoLogin
./build.sh                   # development build in build/
tools/portal-test/run.sh     # login button and network state tests
```

To publish, increment the version and build in `Info.plist`, then run `./build.sh --release` and `python3 -I tools/make-appcast.py`. Attach both `build/WiFiAutoLogin.dmg` and `build/appcast.xml` to the latest release. Forks should use their own bundle ID, signing certificate, update key and update URL.

</details>

## License

[MIT](LICENSE). Updates use [Sparkle 2.11.1](Vendor/Sparkle/LICENSE).
