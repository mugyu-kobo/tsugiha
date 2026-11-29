import UIKit
import UserNotifications
import WebKit
import WidgetKit

/// Connects the web page to the iPhone: vibration, the share sheet, daily notifications,
/// and opening outside links (X, Google Forms, calendars) in Safari.
final class AppBridge: NSObject, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
    static let handlerName = "tsugiha"
    weak var webView: WKWebView?
    /// The native ad card at the bottom of the result, and "watch a video to …" rewards (AdMob).
    let nativeAd = NativeAdSlot()
    let rewarded = RewardedVideo()
    private lazy var store = SupportStore { [weak self] on in self?.send("supporter", ["on": on]) }

    /// Runs before the page's own script. The page checks window.TSUGIHA_APP to offer app-only options.
    static let pageShim = """
    (function () {
      const post = m => { try { window.webkit.messageHandlers.\(handlerName).postMessage(m); } catch (e) {} };
      const define = (obj, name, fn) => { try { Object.defineProperty(obj, name, { value: fn, configurable: true, writable: true }); } catch (e) { obj[name] = fn; } };
      window.TSUGIHA_APP = { version: "1.0" };
      window.__errs = [];
      addEventListener("error", e => {
        window.__errs.push(e.message + " @" + e.lineno + ":" + e.colno);
        if (!window.TSUGIHA_DEBUG) return;
        const box = document.createElement("pre");
        box.style.cssText = "position:fixed;left:0;right:0;top:60px;z-index:99999;background:#c00;color:#fff;font:12px monospace;white-space:pre-wrap;padding:8px;margin:0";
        box.textContent = window.__errs.join(" | ");
        (document.body || document.documentElement).appendChild(box);
      });
      define(Navigator.prototype, "vibrate", function (p) { post({ type: "haptic", pattern: Array.isArray(p) ? p : [p] }); return true; });
      const toDataURL = f => new Promise((ok, ng) => { const r = new FileReader(); r.onload = () => ok(r.result); r.onerror = ng; r.readAsDataURL(f); });
      define(Navigator.prototype, "canShare", function () { return true; });
      define(Navigator.prototype, "share", async function (d) {
        d = d || {};
        const files = d.files ? await Promise.all(Array.from(d.files).map(toDataURL)) : [];
        post({ type: "share", text: d.text || "", url: d.url || "", files });
      });
      window.tsugihaApp = {
        remind: (time, on, text) => new Promise(ok => { window.__tsugihaRemindDone = ok; post({ type: "remind", time, on, title: (text && text.title) || "", body: (text && text.body) || "" }); }),
        native: d => post({ type: "native", ...d }),
        backup: json => post({ type: "backup", json }),
        reward: kind => post({ type: "reward", kind }),
        store: d => post({ type: "store", ...d }),
        status: d => post({ type: "status", json: JSON.stringify(d) }),
      };
    })();
    """

    // MARK: messages from the page

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        // accept messages only from the game's own page (tsugiha://), never from anything else that might load
        guard message.frameInfo.isMainFrame, message.frameInfo.securityOrigin.protocol == BundleSchemeHandler.scheme,
              let body = message.body as? [String: Any], let type = body["type"] as? String else { return }
        switch type {
        case "haptic": haptic(body["pattern"] as? [Double] ?? [])
        case "share": share(text: body["text"] as? String ?? "", url: body["url"] as? String ?? "", files: body["files"] as? [String] ?? [])
        case "remind": remind(time: body["time"] as? String ?? "0800", on: body["on"] as? Bool ?? true,
                              title: body["title"] as? String ?? "", text: body["body"] as? String ?? "")
        case "native":
            if let colors = body["colors"] as? [String: String] { nativeAd.setColors(colors) }
            nativeAd.update(show: body["show"] as? Bool ?? false, x: body["x"] as? CGFloat ?? 0, y: body["y"] as? CGFloat ?? 0, width: body["w"] as? CGFloat ?? 0)
        case "reward":
            let kind = body["kind"] as? String ?? ""
            guard let root = topViewController() else { return send("reward", ["ok": false, "kind": kind, "reason": "noview"]) }
            rewarded.show(from: root) { ok, reason in self.send("reward", ["ok": ok, "kind": kind, "reason": reason]) }
        case "status": saveStatus(body["json"] as? String ?? "")
        case "backup":
            // the player's record in their own iCloud (key-value store); comes back on a new iPhone
            if let json = body["json"] as? String, json.utf8.count < 900_000 {
                NSUbiquitousKeyValueStore.default.set(json, forKey: "data")
                NSUbiquitousKeyValueStore.default.synchronize()
            }
        case "store": storeAction(body["action"] as? String ?? "", kind: body["kind"] as? String ?? "")
        default: break
        }
    }

    /// The web game's vibration patterns become matching iPhone haptics.
    private func haptic(_ pattern: [Double]) {
        let first = pattern.first ?? 20
        switch (pattern.count, first) {
        case (3, 30), (5, _): UINotificationFeedbackGenerator().notificationOccurred(.success)   // hit, win
        case (7, _): UINotificationFeedbackGenerator().notificationOccurred(.success)             // fanfare
        case (1, 120): UINotificationFeedbackGenerator().notificationOccurred(.error)             // miss
        case (1, 200): UINotificationFeedbackGenerator().notificationOccurred(.warning)           // lost the puzzle
        default: UIImpactFeedbackGenerator(style: .light).impactOccurred()                        // near, stamp
        }
    }

    private func share(text: String, url: String, files: [String]) {
        var items: [Any] = []
        for dataURL in files {
            if let comma = dataURL.firstIndex(of: ","), let data = Data(base64Encoded: String(dataURL[dataURL.index(after: comma)...])), let image = UIImage(data: data) {
                items.append(image)
            }
        }
        if !text.isEmpty { items.append(text) }
        if let link = URL(string: url), !url.isEmpty { items.append(link) }
        guard !items.isEmpty, let host = topViewController() else { return }
        let sheet = UIActivityViewController(activityItems: items, applicationActivities: nil)
        // iPad shows the sheet as a popover: centre it on the screen instead of the top-left corner
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = host.view
            pop.sourceRect = CGRect(x: host.view.bounds.midX, y: host.view.bounds.midY, width: 0, height: 0)
            pop.permittedArrowDirections = []
        }
        // the share sheet can pause the page's music; tell the page when it closes so the music comes back
        sheet.completionWithItemsHandler = { [weak self] _, _, _, _ in self?.send("shareDone", [:]) }
        host.present(sheet, animated: true)
    }

    /// One repeating notification at the chosen time ("0800" = 8:00). on=false removes it.
    private func remind(time: String, on: Bool, title: String, text: String) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["daily"])
        guard on else { return reply(["ok": true, "on": false]) }
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return self.reply(["ok": false, "reason": "denied"]) }
            let digits = time.filter(\.isNumber)
            var when = DateComponents()
            when.hour = Int(digits.prefix(2)) ?? 8
            when.minute = Int(digits.suffix(2)) ?? 0
            let content = UNMutableNotificationContent()
            // words come from the page, in the player's language (Japanese if the page sent none)
            content.title = title.isEmpty ? "ツギハ？ 今日の駅" : String(title.prefix(60))
            content.body = text.isEmpty ? "新しい問題が出ています。6回以内に当てよう！" : String(text.prefix(160))
            content.sound = .default
            let request = UNNotificationRequest(identifier: "daily", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true))
            center.add(request) { error in self.reply(["ok": error == nil, "on": true]) }
        }
    }

    private func reply(_ result: [String: Any]) {
        guard let json = try? JSONSerialization.data(withJSONObject: result), let text = String(data: json, encoding: .utf8) else { return }
        DispatchQueue.main.async {
            self.webView?.evaluateJavaScript("window.__tsugihaRemindDone && window.__tsugihaRemindDone(\(text))")
        }
    }

    // MARK: home-screen widget

    private var lastStatus = ""
    /// The day's progress for the widget (shared App Group), then a widget refresh when it changed.
    private func saveStatus(_ json: String) {
        guard json != lastStatus, let data = json.data(using: .utf8) else { return }
        lastStatus = json
        UserDefaults(suiteName: "group.com.mugyukobo.tsugiha")?.set(data, forKey: "status")
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: 応援パック (one-time purchase)

    private func storeAction(_ action: String, kind: String) {
        Task { @MainActor in
            switch action {
            case "status":
                send("supporter", ["on": await store.isSupporter()])
            case "product":
                send("product", await store.prices())
            case "tip":
                let result = await store.tip(kind)
                send("tip", ["ok": result.ok, "reason": result.reason, "kind": kind])
            case "buy":
                let result = await store.buy()
                send("purchase", ["ok": result.ok, "reason": result.reason])
                send("supporter", ["on": await store.isSupporter()])
            case "restore":
                let on = await store.restore()
                send("purchase", ["ok": on, "reason": on ? "restored" : "restored_none"])
                send("supporter", ["on": on])
            default: break
            }
        }
    }

    /// Calls window.__tsugihaEvent(name, data) in the page.
    func send(_ name: String, _ data: [String: Any]) {
        guard let json = try? JSONSerialization.data(withJSONObject: data), let text = String(data: json, encoding: .utf8) else { return }
        DispatchQueue.main.async {
            self.webView?.evaluateJavaScript("window.__tsugihaEvent && window.__tsugihaEvent(\"\(name)\", \(text))")
        }
    }

    // MARK: screenshots (Debug only): `-shotjs "<script>"` runs a script once the page has loaded
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        NSUbiquitousKeyValueStore.default.synchronize()
        if let json = NSUbiquitousKeyValueStore.default.string(forKey: "data") { send("cloud", ["json": json]) }
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-shotjs"), i + 1 < args.count {
            let js = args[i + 1]
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                webView.evaluateJavaScript(js) { result, error in NSLog("SHOTJS result=%@ error=%@", String(describing: result), String(describing: error)) }
            }
        }
        #endif
    }

    // MARK: links

    /// Pages of the game stay in the app; every other link opens in Safari (or the X app).
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { return decisionHandler(.cancel) }
        // only the game's own pages load inside the app (they are the only ones the bridge trusts)
        if url.scheme == BundleSchemeHandler.scheme || url.absoluteString == "about:blank" {
            return decisionHandler(.allow)
        }
        // web links leave the app for Safari (or the X app); a user tap is needed, so a script can't bounce people out
        if action.targetFrame?.isMainFrame ?? true, action.navigationType == .linkActivated {
            Self.openOutside(url)
        }
        decisionHandler(.cancel)   // everything else (frames, data:, blob:, automatic redirects) stays out
    }

    /// window.open and target="_blank" links.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url { Self.openOutside(url) }
        return nil
    }

    /// Only ordinary web and mail links are handed to iOS; other schemes (tel:, app links …) are ignored.
    static func openOutside(_ url: URL) {
        guard let s = url.scheme?.lowercased(), ["https", "http", "mailto"].contains(s) else { return }
        UIApplication.shared.open(url)
    }

    private func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var top = scene?.windows.first(where: \.isKeyWindow)?.rootViewController
        while let next = top?.presentedViewController { top = next }
        return top
    }
}
