// 登入頁按鈕判斷測試：用看不見的 WKWebView 載入各種模擬登入頁，跑 App 用的同一段 JavaScript。
import AppKit
import WebKit

struct Case {
    let name: String
    let html: String
    var steps: [LearnedStep] = []
    var multi = false       // 要連按兩下（教學多步），預期值是「第一下,第二下」
    let expect: String      // 預期按到的元素 id，或 "needsInput"／"none"
}

func page(_ body: String) -> String {
    """
    <!doctype html><html><head><meta charset="utf-8"><title>Portal</title>
    <script>window.__clicked=null; function hit(id){ window.__clicked=id; return false; }</script></head>
    <body>\(body)</body></html>
    """
}

let cases: [Case] = [
    Case(name: "只有同意按鈕＋條款連結",
         html: page(##"<p>歡迎使用本院免費無線網路</p><a href="#" id="terms" onclick="return hit('terms')">使用條款</a><button id="ok" onclick="hit('ok')">同意</button>"##),
         expect: "ok"),
    Case(name: "不同意在前、同意在後",
         html: page(##"<button id="no" onclick="hit('no')">不同意</button> <button id="yes" onclick="hit('yes')">同意</button>"##),
         expect: "yes"),
    Case(name: "要先勾方塊按鈕才能按",
         html: page(##"<label><input type="checkbox" id="cb" onchange="document.getElementById('go').disabled=!this.checked">我已閱讀並同意使用規範</label><br><button id="go" disabled onclick="hit('go')">確認連線</button>"##),
         expect: "go"),
    Case(name: "英文 submit 按鈕＋隱私權連結",
         html: page(##"<form onsubmit="return false"><a href="#" onclick="return hit('privacy')">Privacy policy</a><input type="submit" id="s" value="Accept and Connect" onclick="hit('s')"></form>"##),
         expect: "s"),
    Case(name: "按鈕 1 秒後才由 JavaScript 產生（div.btn）",
         html: page(##"<div id="root">載入中…</div><script>setTimeout(function(){document.getElementById('root').innerHTML='<div class="btn primary" id="late" onclick="hit(\'late\')">開始上網</div>';},1000)</script>"##),
         expect: "late"),
    Case(name: "按鈕在同網域 iframe 裡",
         html: page(##"<iframe id="f" width="400" height="200" srcdoc="<button id='inner' onclick='parent.hit(&quot;inner&quot;)'>我同意</button>"></iframe>"##),
         expect: "inner"),
    Case(name: "帳號密碼登入頁（不能自動）",
         html: page(##"<form onsubmit="return false">帳號 <input name="u"> 密碼 <input type="password" name="p"><button id="login" onclick="hit('login')">登入</button></form>"##),
         expect: "needsInput"),
    Case(name: "沒有可按的按鈕",
         html: page(##"<p>請洽服務台索取上網帳號</p><a href="#">回首頁</a>"##),
         expect: "none"),
    Case(name: "按鈕沒有字，用教學記下的選擇器",
         html: page(##"<div class="row"><span class="ico" id="first" onclick="hit('first')">➜</span><span class="ico" id="second" onclick="hit('second')">➜</span></div>"##),
         steps: [LearnedStep(kind: "click", selector: "#second", text: "➜")],
         expect: "second"),
    Case(name: "OK 按鈕與 Facebook login 連結",
         html: page(##"<a href="#" id="fb" onclick="return hit('fb')">Facebook login</a> <button id="okb" onclick="hit('okb')">OK</button>"##),
         expect: "okb"),
    Case(name: "外層 div.button 包 a（選內層）",
         html: page(##"<div class="button-wrap" style="padding:10px"><a href="#" id="inner-a" onclick="return hit('inner-a')">免費上網</a></div>"##),
         expect: "inner-a"),
    Case(name: "隱藏的 checkbox＋自訂外觀 label",
         html: page(##"<input type="checkbox" id="agree" style="display:none" onchange="document.getElementById('b').disabled=!this.checked"><label for="agree" style="display:inline-block;padding:4px">同意上網使用規範</label><button id="b" disabled onclick="hit('b')">確定</button>"##),
         expect: "b"),
    Case(name: "電子報 checkbox 不要勾",
         html: page(##"<label><input type="checkbox" id="news">訂閱電子報</label><label><input type="checkbox" id="tos">我同意服務條款</label><button id="c" onclick="hit(document.getElementById('news').checked?'news-checked':'c')">連線</button>"##),
         expect: "c"),
    Case(name: "【審查高4】付費按鈕 vs 免費上網連結",
         html: page(##"<button id="paid" onclick="hit('paid')">同意並上網（每次 50 元）</button> <a href="#" id="free" onclick="return hit('free')">免費上網</a>"##),
         expect: "free"),
    Case(name: "【審查高4】「不要接受」不能按",
         html: page(##"<p>是否接受行銷訊息？</p><button id="no" onclick="hit('no')">不要接受</button>"##),
         expect: "none"),
    Case(name: "【審查高4】連到外站的「免費上網」不按",
         html: page(##"<a href="http://ads.example.com/promo" id="ext" onclick="return hit('ext')">免費上網</a>"##),
         expect: "none"),
    Case(name: "【審查高4】唯一方塊是「提供個資給合作夥伴」不要勾",
         html: page(##"<label><input type="checkbox" id="share">提供個人資料給合作夥伴</label><button id="c" onclick="hit(document.getElementById('share').checked?'c-checked':'c-unchecked')">確定</button>"##),
         expect: "c-unchecked"),
    Case(name: "【審查高4】唯一方塊沒有同意字眼不要勾",
         html: page(##"<label><input type="checkbox" id="promo">接收優惠通知</label><button id="c" onclick="hit(document.getElementById('promo').checked?'c-checked':'c-unchecked')">連線</button>"##),
         expect: "c-unchecked"),
    Case(name: "【審查高5】教學按鈕文字變成「登出」就不按",
         html: page(##"<button id="go" onclick="hit('go')">登出</button>"##),
         steps: [LearnedStep(kind: "click", selector: "#go", text: "同意")],
         expect: "none"),
    Case(name: "【審查中5】同一頁兩個教學步驟依序按，不重按第一步",
         html: page(##"<button id="a" onclick="hit('a')">➜</button><button id="b" onclick="hit('b')">✓</button>"##),
         steps: [LearnedStep(kind: "click", selector: "#a", text: "➜"), LearnedStep(kind: "click", selector: "#b", text: "✓")],
         multi: true,
         expect: "a,b"),
    Case(name: "按鈕被隱藏（display:none）的不按",
         html: page(##"<button id="hid" style="display:none" onclick="hit('hid')">同意</button><button id="vis" onclick="hit('vis')">確認</button>"##),
         expect: "vis"),
]

final class Collector: NSObject, WKScriptMessageHandler {
    var messages: [[String: Any]] = []
    func userContentController(_ c: WKUserContentController, didReceive message: WKScriptMessage) {
        if let d = message.body as? [String: Any] { messages.append(d) }
    }
}

@MainActor
final class Runner: NSObject, WKNavigationDelegate {
    let webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 1024, height: 768))
    var loaded = false
    var failures = 0

    override init() { super.init(); webView.navigationDelegate = self }

    /// 教學模式：錄下使用者按的元素，再用錄到的步驟在新載入的同一頁自動重播。
    func testLearnRecorder() async {
        let html = page(##"<div class="box"><label><span>勾我</span><input type="checkbox" name="tos"></label></div><input type="password" id="pw" value="secret123"><div class="row"><span class="ico" onclick="hit('a')"><i>➜</i></span><span class="ico" onclick="window.__clicked=document.querySelector('input[name=tos]').checked?'b':'b-unchecked'"><i>➜</i></span></div>"##)
        let collector = Collector()
        let config = adapterRecorderConfig(collector)
        let rec = WKWebView(frame: NSRect(x: 0, y: 0, width: 1024, height: 768), configuration: config)
        rec.navigationDelegate = self
        loaded = false
        rec.loadHTMLString(html, baseURL: URL(string: "http://portal.test/"))
        for _ in 0..<50 where !loaded { try? await Task.sleep(nanoseconds: 100_000_000) }
        try? await Task.sleep(nanoseconds: 300_000_000)
        // 模擬使用者：點 label 裡的文字、再點第二個箭頭裡的 <i>
        _ = try? await rec.evaluateJavaScript("document.getElementById('pw').click(); document.querySelector('label span').click(); document.querySelectorAll('.ico i')[1].click(); 1")
        try? await Task.sleep(nanoseconds: 300_000_000)
        var steps: [LearnedStep] = []
        for m in collector.messages {
            let step = LearnedStep(kind: m["kind"] as? String ?? "", selector: m["selector"] as? String ?? "", text: m["text"] as? String ?? "")
            if let last = steps.last, last.selector == step.selector, last.kind == step.kind { continue }
            steps.append(step)
        }
        print("     錄到：" + steps.map { "\($0.kind) \($0.selector)「\($0.text)」" }.joined(separator: "；"))
        let leaked = collector.messages.contains { "\($0)".contains("secret123") }
        let recOK = !leaked && steps.count == 2 && steps[0].kind == "check" && steps[1].kind == "click"
        if !recOK { failures += 1 }
        print("\(recOK ? "PASS" : "FAIL") 【審查高5】教學模式錄製（點密碼欄不記、密碼不外洩；方塊＋按鈕各一）\(leaked ? "  ← 密碼被錄下了" : "")")

        // 重播
        loaded = false
        webView.loadHTMLString(html, baseURL: URL(string: "http://portal.test/"))
        for _ in 0..<50 where !loaded { try? await Task.sleep(nanoseconds: 100_000_000) }
        try? await Task.sleep(nanoseconds: 300_000_000)
        var actions: [String] = []
        for _ in 0..<4 {
            let obj = await adapterRun(webView, steps, [])
            let action = obj["action"] as? String ?? "?"
            actions.append(action)
            if action == "clicked" { break }
        }
        let got = (try? await webView.evaluateJavaScript("window.__clicked")) as? String ?? "nil"
        let ok = got == "b"
        if !ok { failures += 1 }
        print("\(ok ? "PASS" : "FAIL") 教學模式重播：得到 \(got)（預期 b）  過程：\(actions.joined(separator: " → "))")
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { loaded = true }

    func run() async {
        // CaptiveProbe.classify
        let base = URL(string: "http://captive.apple.com/hotspot-detect.html")!
        let probeCases: [(String, CaptiveProbeResult)] = [
            ("apple-success", CaptiveProbe.classify(status: 200, location: nil, body: "<HTML><HEAD><TITLE>Success</TITLE></HEAD><BODY>Success</BODY></HTML>", base: base)),
            ("302", CaptiveProbe.classify(status: 302, location: "https://wifi.hospital.example/login?x=1", body: "", base: base)),
            ("meta-refresh", CaptiveProbe.classify(status: 200, location: nil, body: #"<meta http-equiv="refresh" content="0; url=http://1.1.1.1/login.html?a=1&amp;b=2">"#, base: base)),
            ("js-redirect", CaptiveProbe.classify(status: 200, location: nil, body: "<script>window.location.href='/portal/index.html'</script>", base: base)),
            ("511", CaptiveProbe.classify(status: 511, location: nil, body: "", base: base)),
            ("204", CaptiveProbe.classify(status: 204, location: nil, body: "", base: URL(string: "http://connectivitycheck.gstatic.com/generate_204")!)),
            ("407", CaptiveProbe.classify(status: 407, location: nil, body: "Proxy Authentication Required", base: base)),
            ("503", CaptiveProbe.classify(status: 503, location: nil, body: "Service Unavailable", base: base)),
            ("302-js", CaptiveProbe.classify(status: 302, location: "javascript:alert(1)", body: "", base: base)),
        ]
        let expectProbe: [String: CaptiveProbeResult] = [
            "apple-success": .online,
            "302": .captive(URL(string: "https://wifi.hospital.example/login?x=1")),
            "meta-refresh": .captive(URL(string: "http://1.1.1.1/login.html?a=1&b=2")),
            "js-redirect": .captive(URL(string: "http://captive.apple.com/portal/index.html")),
            "511": .captive(nil),
            "204": .online,
        ]
        for (name, got) in probeCases {
            let ok = ["407", "503", "302-js"].contains(name) ? adapterIsInconclusive(got) : got == expectProbe[name]
            if !ok { failures += 1 }
            print("\(ok ? "PASS" : "FAIL") 連網判斷 \(name)：\(got)")
        }
        // 【審查中2】檢查被取消要回「取消」，不能算成沒有網路
        let t = Task { await CaptiveProbe.check(URL(string: "http://192.0.2.1/hotspot-detect.html")!) }
        try? await Task.sleep(nanoseconds: 300_000_000)
        t.cancel()
        let cancelled = await t.value
        let cOK = adapterIsCancelled(cancelled)
        if !cOK { failures += 1 }
        print("\(cOK ? "PASS" : "FAIL") 【審查中2】檢查被取消：\(cancelled)")
        // 【審查高4】confirm 對話框
        for (msg, want) in [("確定同意使用規範並開始上網？", true), ("此服務每小時 30 元，確定購買？", false),
                            ("確定要登出嗎？", false), ("同意將您的資料提供給合作夥伴？", false)] {
            let got = adapterConfirm(msg)
            if got != want { failures += 1 }
            print("\(got == want ? "PASS" : "FAIL") 【審查高4】confirm「\(msg)」→ \(got ? "確定" : "取消")")
        }
        for (name, ok) in adapterTrackerTests() {
            if !ok { failures += 1 }
            print("\(ok ? "PASS" : "FAIL") \(name)")
        }

        for c in cases {
            loaded = false
            webView.loadHTMLString(c.html, baseURL: URL(string: "http://portal.test/"))
            for _ in 0..<50 where !loaded { try? await Task.sleep(nanoseconds: 100_000_000) }
            try? await Task.sleep(nanoseconds: 300_000_000)
            var actions: [String] = []
            var done: [Int] = []
            var clickedSeq: [String] = []
            var final = "none"
            for _ in 0..<5 {
                let obj = await adapterRun(webView, c.steps, done)
                let action = obj["action"] as? String ?? "?"
                actions.append(action + ((obj["text"] as? String).map { "「\($0)」" } ?? ""))
                if action == "ticked" { try? await Task.sleep(nanoseconds: 300_000_000); continue }
                if action == "clicked" {
                    if let st = obj["step"] as? Int { done.append(st) }
                    try? await Task.sleep(nanoseconds: 100_000_000)
                    final = (try? await webView.evaluateJavaScript("window.__clicked")) as? String ?? "(按了但沒觸發)"
                    if c.multi { clickedSeq.append(final); if clickedSeq.count < 2 { continue } else { final = clickedSeq.joined(separator: ","); break } }
                    break
                }
                if action == "needsInput" { final = "needsInput"; break }
                if c.multi, !clickedSeq.isEmpty { final = clickedSeq.joined(separator: ","); break }
                // none：等等看是不是 JavaScript 還沒畫出來
                try? await Task.sleep(nanoseconds: 700_000_000)
            }
            let ok = final == c.expect
            if !ok { failures += 1 }
            print("\(ok ? "PASS" : "FAIL") \(c.name)：得到 \(final)（預期 \(c.expect)）  過程：\(actions.joined(separator: " → "))")
        }
        await testLearnRecorder()
        print(failures == 0 ? "全部通過" : "有 \(failures) 項失敗")
        exit(failures == 0 ? 0 : 1)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
MainActor.assumeIsolated {
    let runner = Runner()
    Task { @MainActor in await runner.run() }
}
app.run()
