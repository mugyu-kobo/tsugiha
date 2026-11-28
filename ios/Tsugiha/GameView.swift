import SwiftUI
import WebKit

/// Shows the bundled game (ios/Web, copied from docs/ by tools/sync_ios.py) in a web view.
struct GameView: UIViewRepresentable {
    func makeCoordinator() -> AppBridge { AppBridge() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        // Pages are served from the app bundle at tsugiha://app/…, so fetch("stations.json") and localStorage work.
        config.setURLSchemeHandler(BundleSchemeHandler(), forURLScheme: BundleSchemeHandler.scheme)
        config.applicationNameForUserAgent = "TsugihaApp/1.0"
        config.allowsInlineMediaPlayback = true
        config.websiteDataStore = .default()

        let content = config.userContentController
        content.add(context.coordinator, name: AppBridge.handlerName)
        content.addUserScript(WKUserScript(source: AppBridge.pageShim, injectionTime: .atDocumentStart, forMainFrameOnly: true))

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .gameBackground
        webView.scrollView.backgroundColor = .gameBackground
        webView.allowsBackForwardNavigationGestures = false
        #if DEBUG
        if #available(iOS 16.4, *) { webView.isInspectable = true }
        #endif
        context.coordinator.webView = webView
        webView.load(URLRequest(url: BundleSchemeHandler.startURL))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}
}
