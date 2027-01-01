import SwiftUI
import Sparkle

/// 版本更新：只在使用者打開「自動檢查」或按「立即檢查」時連到 GitHub，確認後才下載安裝。
@MainActor
enum Updates {
    static let controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
}

/// 「設定 → 一般」裡的更新區塊。
struct UpdateSection: View {
    private let updater = Updates.controller.updater
    @State private var canCheck = false
    @State private var automatic = false

    var body: some View {
        Section("更新") {
            LabeledContent("目前版本 \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")") {
                Button("立即檢查") { updater.checkForUpdates() }.disabled(!canCheck)
            }
            Toggle("自動檢查新版本", isOn: Binding(get: { automatic }, set: { updater.automaticallyChecksForUpdates = $0 }))
            Text("開啟後每天向 GitHub 檢查一次。你按下安裝後，才會下載、核對簽章並重新啟動。")
                .font(.caption).foregroundStyle(.secondary)
        }
        .onReceive(updater.publisher(for: \.canCheckForUpdates)) { canCheck = $0 }
        .onReceive(updater.publisher(for: \.automaticallyChecksForUpdates)) { automatic = $0 }
    }
}
