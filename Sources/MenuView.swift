import SwiftUI

struct MenuBarLabel: View {
    @ObservedObject var engine = CaptiveEngine.shared
    var body: some View {
        Image(nsImage: MenuBarIcon.image(for: engine.status))
    }
}

// MARK: - 共用小元件（風格參考 MyNetBatt 的小視窗）

/// 系統設定風格的圖示底塊：彩色圓角方塊上放白色圖示。
struct IconChip: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 26

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.5, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                LinearGradient(colors: [color.opacity(0.82), color], startPoint: .top, endPoint: .bottom),
                in: RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
            )
            .shadow(color: color.opacity(0.25), radius: 2, y: 1)
    }
}

/// 小視窗裡的卡片：macOS 26 起用玻璃質感，舊系統用控制項底色＋淡陰影。
struct WidgetCard<Content: View>: View {
    var tint: Color? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        let card = VStack(alignment: .leading, spacing: 8) { content() }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
        if #available(macOS 26.0, *), !CommandLine.arguments.contains("-snapshot") {   // 截圖畫不出玻璃，改用一般卡片
            card
                .background(tint.map { $0.opacity(0.10) } ?? .clear, in: shape)
                .glassEffect(.regular, in: .rect(cornerRadius: 16))
        } else {
            card
                .background(Color(nsColor: .controlBackgroundColor), in: shape)
                .background((tint ?? .clear).opacity(0.10), in: shape)
                .overlay(shape.strokeBorder(Color.primary.opacity(0.05), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.04), radius: 1, y: 0.5)
                .shadow(color: .black.opacity(0.06), radius: 8, y: 3)
        }
    }
}

/// 卡片的小標題（彩色粗體 caption，和 MyNetBatt 一樣）。
struct CardCaption: View {
    let text: String
    var color: Color = .accentColor
    var body: some View { Text(text).font(.caption).bold().foregroundStyle(color) }
}

// MARK: - 點選單列圖示跳出來的小視窗

struct MenuView: View {
    @ObservedObject var engine = CaptiveEngine.shared
    @ObservedObject var store = CaptiveStore.shared
    @ObservedObject var log = CaptiveLog.shared
    @ObservedObject var wifi = CaptiveWiFi.shared
    @State private var showDetails = false

    private var statusColor: Color {
        switch engine.status {
        case .online: return .green
        case .loggingIn, .reconnecting, .starting: return .blue
        case .captive, .attention, .offline: return .orange
        case .paused: return .gray
        case .wifiOff, .notConnected: return .secondary
        }
    }

    private var statusSymbol: String {
        switch engine.status {
        case .online: return "checkmark.shield.fill"
        case .loggingIn, .reconnecting, .starting: return "arrow.triangle.2.circlepath"
        case .captive, .attention: return "exclamationmark.shield.fill"
        case .offline: return "wifi.exclamationmark"
        case .paused: return "pause.fill"
        case .wifiOff, .notConnected: return "wifi.slash"
        }
    }

    /// 目前連著的網路對應到的規則（要在清單裡的才算）
    private var rule: NetworkRule? {
        guard let r = engine.currentRule, store.ruleIndex(id: r.id) != nil else { return nil }
        return r
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            statusCard
            if rule == nil, engine.ssid != nil || engine.portalURL != nil { addCard }
            if !wifi.locationAuthorized { locationCard }
            statsRow
            if rule != nil { togglesCard }
            if !log.entries.isEmpty { activityCard }
            footer
        }
        .padding(16)
        .frame(width: 330)
        .tint(.blue)
    }

    // MARK: 頁首

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                CardCaption(text: "Wi‑Fi 自動登入", color: .blue)
                Text(engine.ssid ?? (wifi.locationAuthorized ? "Wi‑Fi" : "Wi‑Fi（名稱讀不到）"))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.6)
                HStack(spacing: 5) {
                    Circle().fill(statusColor).frame(width: 7, height: 7)
                    Text(engine.status.title).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button { showDetails.toggle() } label: {
                Image(systemName: "ellipsis").font(.title3.bold())
                    .frame(width: 34, height: 28)
                    .background(Color.secondary.opacity(0.08)).clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .help("詳細資料")
            .popover(isPresented: $showDetails, arrowEdge: .top) { DetailsPopover() }
        }
    }

    // MARK: 狀態卡

    private var statusCard: some View {
        WidgetCard(tint: statusColor == .secondary ? nil : statusColor) {
            HStack(alignment: .top, spacing: 12) {
                IconChip(symbol: statusSymbol, color: statusColor == .secondary ? .gray : statusColor, size: 38)
                VStack(alignment: .leading, spacing: 3) {
                    Text(headline).font(.headline)
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            if case .attention = engine.status {
                HStack(spacing: 8) {
                    Button { Windows.showPortal(learn: false) } label: { Label("打開登入頁", systemImage: "safari") }
                    if let pending = engine.pendingApproval {
                        Button { engine.approvePendingHost() } label: { Label("允許「\(pending.host)」", systemImage: "checkmark.shield") }
                    } else {
                        Button { Windows.showPortal(learn: true, ruleID: rule?.id) } label: { Label("教學模式", systemImage: "hand.tap") }
                    }
                }
                .controlSize(.small)
                .padding(.top, 2)
            } else if engine.status == .captive {
                Button { Windows.showPortal(learn: false) } label: { Label("打開登入頁", systemImage: "safari") }
                    .controlSize(.small)
                    .padding(.top, 2)
            }
        }
    }

    private var headline: String {
        switch engine.status {
        case .online: return rule != nil ? "網路正常，隨時待命" : "網路正常"
        case .attention: return engine.pendingApproval == nil ? "沒辦法自動登入" : "新的登入頁需要你確認"
        default: return engine.status.title
        }
    }

    private var detail: String {
        switch engine.status {
        case .online:
            if let rule { return rule.steps.isEmpty ? "被踢時會自動按「同意／確認」" : "被踢時會照教學的 \(rule.steps.count) 個動作自動登入" }
            return "這個網路不在自動登入清單"
        case .attention(let msg): return msg
        case .captive: return "這個網路需要登入，加入清單後就會自動處理"
        case .loggingIn: return "正在背景打開登入頁並按下同意…"
        case .reconnecting: return "關掉 Wi‑Fi 再打開，讓登入頁重新出現"
        case .offline: return "連上了 Wi‑Fi 但連不出去，會持續檢查"
        case .paused: return "暫停中，不會自動登入或重連"
        case .wifiOff: return "打開 Wi‑Fi 後會自動開始檢查"
        case .notConnected: return "連上 Wi‑Fi 後會自動開始檢查"
        case .starting: return "正在檢查網路"
        }
    }

    // MARK: 加入清單／定位權限

    private var addCard: some View {
        WidgetCard {
            CardCaption(text: "自動登入清單")
            Text("「\(engine.ssid ?? engine.portalURL?.host ?? "")」還沒加入，加入後被踢時會自動按同意。")
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                CaptiveStore.shared.addRule(ssid: engine.ssid, portalHost: engine.portalURL?.host)
                CaptiveLog.shared.add("加入自動登入：\(engine.ssid ?? engine.portalURL?.host ?? "")", .success)
                engine.checkNow()
            } label: {
                Label("加入自動登入", systemImage: "plus.circle.fill").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)
        }
    }

    private var locationCard: some View {
        WidgetCard(tint: .orange) {
            HStack(alignment: .top, spacing: 10) {
                IconChip(symbol: "location.fill", color: .orange, size: 26)
                VStack(alignment: .leading, spacing: 4) {
                    Text("需要定位權限").font(.subheadline.bold())
                    Text("macOS 規定有定位權限才讀得到 Wi‑Fi 名稱，App 不會記錄你的位置。")
                        .font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("允許讀取 Wi‑Fi 名稱…") { Windows.requestLocation() }.controlSize(.small)
                }
            }
        }
    }

    // MARK: 統計

    private var statsRow: some View {
        HStack(alignment: .top, spacing: 16) {
            stat(title: "今天自動登入", color: .blue) {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(store.loginsToday)").font(.system(size: 30, weight: .bold, design: .rounded)).monospacedDigit()
                        .contentTransition(.numericText())
                    Text("次").font(.callout.bold()).foregroundStyle(.secondary)
                }
            }
            stat(title: "上次自動登入", color: .green) {
                if let last = store.loginDates.last {
                    Text(last, format: Calendar.current.isDateInToday(last) ? .dateTime.hour().minute() : .dateTime.month().day())
                        .font(.system(size: 30, weight: .bold, design: .rounded)).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.6)
                } else {
                    Text("—").font(.system(size: 30, weight: .bold, design: .rounded)).foregroundStyle(.tertiary)
                }
            }
        }
    }

    private func stat<V: View>(title: String, color: Color, @ViewBuilder value: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).foregroundStyle(color)
            value()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: 開關

    private var togglesCard: some View {
        WidgetCard {
            CardCaption(text: "這個網路")
            HStack(spacing: 18) {
                Toggle("自動登入", isOn: Binding(get: { !store.paused }, set: { engine.setPaused(!$0) }))
                Toggle("斷線重連", isOn: Binding(
                    get: { rule?.autoReconnect ?? false },
                    set: { on in if let id = rule?.id, let i = store.ruleIndex(id: id) { store.rules[i].autoReconnect = on } }))
            }
            .toggleStyle(.switch)
            .controlSize(.mini)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: 最近動態

    private var activityCard: some View {
        WidgetCard {
            HStack {
                CardCaption(text: "最近動態")
                Spacer()
                if let t = engine.lastCheck {
                    Text("檢查於 \(t, format: .dateTime.hour().minute().second())")
                        .font(.caption2.monospacedDigit()).foregroundStyle(.tertiary)
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                ForEach(log.entries.prefix(4)) { e in
                    HStack(alignment: .top, spacing: 7) {
                        Circle().fill(color(e.level)).frame(width: 6, height: 6).padding(.top, 5)
                        Text(e.text).font(.caption).lineLimit(2)
                        Spacer(minLength: 6)
                        Text(e.date, format: .dateTime.hour().minute())
                            .font(.caption2.monospacedDigit()).foregroundStyle(.tertiary)
                    }
                }
            }
        }
    }

    private func color(_ level: CaptiveLogEntry.Level) -> Color {
        switch level {
        case .info: return .secondary
        case .success: return .green
        case .warning: return .orange
        }
    }

    // MARK: 底列

    private var footer: some View {
        VStack(spacing: 10) {
            Divider()
            HStack(spacing: 14) {
                Button("結束程式") { NSApp.terminate(nil) }.controlSize(.small)
                Spacer()
                footerIcon("arrow.clockwise", help: "立即檢查") { engine.checkNow() }
                footerIcon("safari", help: "打開登入頁") { Windows.showPortal(learn: false) }
                footerIcon("gearshape.fill", help: "設定") { Windows.showSettings() }
            }
        }
    }

    private func footerIcon(_ symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 14, weight: .semibold)).foregroundStyle(.secondary)
                .frame(width: 22, height: 22).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
    }
}

// MARK: - 「⋯」詳細資料

struct DetailsPopover: View {
    @ObservedObject var engine = CaptiveEngine.shared
    @ObservedObject var wifi = CaptiveWiFi.shared
    @ObservedObject var store = CaptiveStore.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            line("Wi‑Fi 名稱", engine.ssid ?? "讀不到")
            line("登入頁", engine.portalURL?.host ?? "—")
            line("連網檢查網址", engine.probeURL.absoluteString)
            line("檢查間隔", "每 \(Int(store.checkInterval)) 秒")
            line("定位權限", wifi.locationStatusText)
            if let r = engine.currentRule, store.ruleIndex(id: r.id) != nil {
                line("教學動作", r.steps.isEmpty ? "沒有（自動找按鈕）" : r.steps.map { $0.text.isEmpty ? "（按鈕）" : $0.text }.joined(separator: " → "))
            }
        }
        .padding(16)
        .frame(width: 280)
    }

    private func line(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.callout).textSelection(.enabled).lineLimit(2)
        }
    }
}
