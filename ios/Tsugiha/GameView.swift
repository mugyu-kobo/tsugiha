import SwiftUI
import WebKit

/// Shows the bundled game (ios/Web, copied from docs/ by tools/sync_ios.py) in a web view.
struct GameView: UIViewRepresentable {
    /// A plain view holding the game and, under it, the ad banner.
    func makeCoordinator() -> AppBridge { AppBridge() }

    func makeUIView(context: Context) -> UIView {
        let config = WKWebViewConfiguration()
        // Pages are served from the app bundle at tsugiha://app/…, so fetch("stations.json") and localStorage work.
        config.setURLSchemeHandler(BundleSchemeHandler(), forURLScheme: BundleSchemeHandler.scheme)
        config.applicationNameForUserAgent = "TsugihaApp/1.0"
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []   // the BGM can start without a tap
        config.websiteDataStore = .default()

        let content = config.userContentController
        content.add(context.coordinator, name: AppBridge.handlerName)
        content.addUserScript(WKUserScript(source: AppBridge.pageShim, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        #if DEBUG
        content.addUserScript(WKUserScript(source: "window.TSUGIHA_DEBUG = true;", injectionTime: .atDocumentStart, forMainFrameOnly: true))
        #endif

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

        let container = UIView()
        container.backgroundColor = .gameBackground
        webView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: container.topAnchor),
            webView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
        ])
        context.coordinator.nativeAd.webView = webView
        context.coordinator.nativeAd.onHeight = { [weak coordinator = context.coordinator] h in coordinator?.send("nativeHeight", ["h": h]) }
        return container
    }

    func updateUIView(_ view: UIView, context: Context) {}
}
