import SwiftUI
import AppKit
import CoreLocation
import UserNotifications

@main
struct WiFiAutoLoginApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuView()
        } label: {
            MenuBarLabel()
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        let d = UserDefaults.standard
        // 舊版測試曾把 testMode 寫進偏好設定，清掉（現在只看啟動參數）
        if d.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "")?["testMode"] != nil {
            d.removeObject(forKey: "testMode")
        }
        Task { @MainActor in
            // 共用核心要用到的：通知、開登入頁視窗
            CaptiveConfig.notify = { title, body, openPortal in Notifier.post(title: title, body: body, openPortal: openPortal) }
            CaptiveConfig.openPortal = { learn, ruleID in Windows.showPortal(learn: learn, ruleID: ruleID) }
            if !CaptiveConfig.testMode {
                Notifier.setup()
                CaptiveWiFi.shared.requestLocationIfNeeded()
            }
            CaptiveLog.shared.add("Wi‑Fi 自動登入 \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "") 啟動")
            CaptiveEngine.shared.start()
            _ = Updates.controller
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        // 正在重開 Wi‑Fi 時結束，要把 Wi‑Fi 打開再走
        MainActor.assumeIsolated { CaptiveWiFi.shared.restoreIfNeeded() }
    }
}

/// 設定與登入頁兩個視窗（選單列 App 用 AppKit 管視窗比較好控制前景）。
@MainActor
enum Windows {
    private static var settingsWindow: NSWindow?
    private static var portalWindow: NSWindow?
    private static var portalModel: PortalWindowModel?

    static func showSettings() {
        if settingsWindow == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
            w.title = "Wi‑Fi 自動登入 設定"
            w.styleMask = [.titled, .closable, .miniaturizable]
            w.isReleasedWhenClosed = false
            w.center()
            settingsWindow = w
        }
        if !settingsWindow!.isVisible { centerOnScreen(settingsWindow!) }
        bringToFront(settingsWindow!)
    }

    /// 已經開著就只帶到前面（不重新載入，免得丟掉你填到一半的表單）；關著時可能換過網路，重新打開或開始教學都要重新載入。
    /// ruleID 是教學要存到的網路。
    static func showPortal(learn: Bool, ruleID: UUID? = nil) {
        if portalWindow == nil {
            let model = PortalWindowModel()
            let w = NSWindow(contentViewController: NSHostingController(rootView: PortalView(model: model)))
            w.title = "登入頁"
            w.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            w.setContentSize(NSSize(width: 860, height: 680))
            w.isReleasedWhenClosed = false
            w.center()
            portalWindow = w
            portalModel = model
        }
        if learn || portalWindow?.isVisible != true { portalModel?.loadPortal() }
        if learn { portalModel?.startLearning(ruleID: ruleID) }
        if !portalWindow!.isVisible { centerOnScreen(portalWindow!) }
        bringToFront(portalWindow!)
    }

    static func requestLocation() {
        let wifi = CaptiveWiFi.shared
        if wifi.locationStatus == .notDetermined {
            NSApp.activate(ignoringOtherApps: true)
            wifi.requestLocationIfNeeded()
        } else if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices") {
            NSWorkspace.shared.open(url)
        }
    }

    /// 放在畫面正中間（NSWindow.center() 會偏上）；用滑鼠所在的螢幕，也就是剛點選單列的那一個。
    private static func centerOnScreen(_ w: NSWindow) {
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main else { return }
        w.layoutIfNeeded()
        let area = screen.visibleFrame
        let size = w.frame.size
        w.setFrameOrigin(NSPoint(x: (area.midX - size.width / 2).rounded(), y: (area.midY - size.height / 2).rounded()))
    }

    private static func bringToFront(_ w: NSWindow) {
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
        w.orderFrontRegardless()
    }
}

// MARK: - 通知

@MainActor
enum Notifier {
    static let delegate = NotificationDelegate()

    static func setup() {
        let c = UNUserNotificationCenter.current()
        c.delegate = delegate
        c.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func post(title: String, body: String, openPortal: Bool = false) {
        if CaptiveConfig.testMode { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        if openPortal { content.userInfo = ["openPortal": true] }
        let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }
}

final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let open = response.notification.request.content.userInfo["openPortal"] as? Bool ?? false
        Task { @MainActor in
            if open { Windows.showPortal(learn: false) }
            completionHandler()
        }
    }
}
