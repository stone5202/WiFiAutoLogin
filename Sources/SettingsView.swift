import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @State var tab: Int = UserDefaults.standard.integer(forKey: "settingsTab")

    var body: some View {
        TabView(selection: $tab) {
            CaptiveNetworksView().padding(12).tabItem { Label("網路", systemImage: "wifi") }.tag(0)
            GeneralTab().tabItem { Label("一般", systemImage: "gearshape") }.tag(1)
            CaptiveLogView().padding(12).tabItem { Label("紀錄", systemImage: "list.bullet.rectangle") }.tag(2)
        }
        .padding(16)
        .frame(width: 600, height: 460)
    }
}

// MARK: - 一般

struct GeneralTab: View {
    /// 已啟用或等待系統核准都算「開」（等待核准時不能因為畫面同步就取消登記）
    static var loginItemOn: Bool {
        let st = SMAppService.mainApp.status
        return st == .enabled || st == .requiresApproval
    }

    @ObservedObject var store = CaptiveStore.shared
    @ObservedObject var wifi = CaptiveWiFi.shared
    @State private var launchAtLogin = GeneralTab.loginItemOn
    @State private var loginError: String?

    var body: some View {
        Form {
            Section {
                Toggle("登入時自動開啟", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, on in
                        do {
                            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                            loginError = nil
                        } catch {
                            loginError = error.localizedDescription
                            launchAtLogin = GeneralTab.loginItemOn
                        }
                    }
                if let loginError { Text(loginError).font(.caption).foregroundStyle(.red) }
                if SMAppService.mainApp.status == .requiresApproval {
                    HStack {
                        Text("需要在系統設定的「登入項目」裡允許").font(.caption).foregroundStyle(.orange)
                        Button("打開登入項目…") { SMAppService.openSystemSettingsLoginItems() }.controlSize(.small)
                    }
                }
                Picker("多久檢查一次網路", selection: $store.checkInterval) {
                    Text("10 秒").tag(10.0)
                    Text("20 秒").tag(20.0)
                    Text("30 秒").tag(30.0)
                    Text("1 分鐘").tag(60.0)
                }
                .onChange(of: store.checkInterval) { _, _ in CaptiveEngine.shared.restartTimer() }
                Toggle("自動登入成功時通知我", isOn: $store.notifyOnSuccess)
                Toggle("登入成功後關閉系統跳出的登入視窗", isOn: $store.closeSystemWindow)
            }
            Section("權限") {
                LabeledContent("定位（讀取 Wi‑Fi 名稱）") {
                    HStack {
                        Text(wifi.locationStatusText).foregroundStyle(wifi.locationAuthorized ? .green : .orange)
                        if !wifi.locationAuthorized {
                            Button("設定…") { Windows.requestLocation() }
                        }
                    }
                }
                Text("macOS 規定要有定位權限才讀得到 Wi‑Fi 名稱。App 不會讀取或記錄你的位置；沒有權限時，仍可用登入頁網域辨認網路。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            UpdateSection()
            Section("說明") {
                Text("每隔一段時間連一次 captive.apple.com 檢查能不能上網。被登入頁攔下時，在背景打開登入頁，自動勾選同意並按下「同意／確認／連線」，接著確認網路已恢復。只會按同意，不會幫你填密碼。")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onAppear { launchAtLogin = GeneralTab.loginItemOn }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            launchAtLogin = GeneralTab.loginItemOn
        }
    }
}

