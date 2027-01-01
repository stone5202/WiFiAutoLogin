// 新版程式的接口（舊版比對時改用 baseline 的 adapter）
import WebKit

@MainActor func adapterRun(_ w: WKWebView, _ steps: [LearnedStep], _ done: [Int]) async -> [String: Any] {
    await PortalScript.run(in: w, steps: steps, done: done)
}

@MainActor func adapterRecorderConfig(_ handler: WKScriptMessageHandler) -> WKWebViewConfiguration {
    let c = WKWebViewConfiguration()
    c.userContentController.addUserScript(WKUserScript(source: PortalScript.learnRecorder, injectionTime: .atDocumentEnd,
                                                       forMainFrameOnly: false, in: PortalScript.world))
    c.userContentController.add(handler, contentWorld: PortalScript.world, name: "walLearn")
    return c
}

func adapterConfirm(_ m: String) -> Bool { PortalScript.shouldAcceptConfirm(m) }
func adapterIsCancelled(_ r: CaptiveProbeResult) -> Bool { r == .cancelled }
func adapterIsInconclusive(_ r: CaptiveProbeResult) -> Bool { if case .inconclusive = r { return true }; return false }

/// 【審查高2／中3】網路狀態追蹤
func adapterTrackerTests() -> [(String, Bool)] {
    var out: [(String, Bool)] = []
    let A = UUID(), t0 = Date()
    var tr = NetworkTracker()
    tr.observe(associated: true, ssid: "醫院A", trusted: true, now: t0)
    tr.setPortal(URL(string: "http://portal-a.example/login"))
    tr.observe(associated: true, ssid: "咖啡店B", trusted: false, now: t0)
    out.append(("【審查高2】換到別的網路，上一個網路的登入頁要清掉", tr.portalURL == nil))

    tr = NetworkTracker()
    tr.observe(associated: true, ssid: "醫院A", trusted: true, now: t0)
    tr.observe(associated: true, ssid: "咖啡店B", trusted: false, now: t0.addingTimeInterval(10))
    tr.observe(associated: false, ssid: nil, trusted: false, now: t0.addingTimeInterval(20))
    let t1 = tr.reconnectTarget(associated: false, currentSSID: nil, allows: { _ in true }, now: t0.addingTimeInterval(90))
    out.append(("【審查中3】從不信任的網路斷線，不替之前的醫院網路重開 Wi‑Fi", t1 == nil))

    tr = NetworkTracker()
    tr.observe(associated: true, ssid: "醫院A", trusted: true, now: t0)
    tr.observe(associated: false, ssid: nil, trusted: false, now: t0.addingTimeInterval(10))
    let early = tr.reconnectTarget(associated: false, currentSSID: nil, allows: { _ in true }, now: t0.addingTimeInterval(30))
    let late = tr.reconnectTarget(associated: false, currentSSID: nil, allows: { _ in true }, now: t0.addingTimeInterval(60))
    out.append(("醫院網路斷線 40 秒後才重開 Wi‑Fi", early == nil && late == "醫院A"))

    tr = NetworkTracker()
    tr.observe(associated: true, ssid: "醫院A", trusted: true, now: t0)
    _ = tr.recordFailure(rule: A, message: "要輸入密碼", retryIn: 300, now: t0)
    let waitA = tr.waiting(rule: A, now: t0.addingTimeInterval(5))
    let waitB = tr.waiting(rule: UUID(), now: t0.addingTimeInterval(5))
    tr.observe(associated: true, ssid: "醫院C", trusted: true, now: t0.addingTimeInterval(6))
    let waitAfterSwitch = tr.waiting(rule: A, now: t0.addingTimeInterval(7))
    out.append(("【審查中3】失敗後的等待只套用在同一個網路，換網路就清掉", waitA != nil && waitB == nil && waitAfterSwitch == nil))

    tr = NetworkTracker()
    tr.observe(associated: true, ssid: "醫院A", trusted: true, now: t0)
    tr.recordOffline(); tr.recordOffline()
    let two = tr.reconnectTarget(associated: true, currentSSID: "醫院A", allows: { _ in true }, now: t0)
    tr.recordOffline()
    let three = tr.reconnectTarget(associated: true, currentSSID: "醫院A", allows: { _ in true }, now: t0)
    tr.didReconnect(now: t0)
    tr.recordOffline(); tr.recordOffline(); tr.recordOffline()
    let soon = tr.reconnectTarget(associated: true, currentSSID: "醫院A", allows: { _ in true }, now: t0.addingTimeInterval(60))
    out.append(("連著醫院網路連續 3 次沒網路才重開，重開後 2 分鐘內不再重開", two == nil && three == "醫院A" && soon == nil))
    return out
}
