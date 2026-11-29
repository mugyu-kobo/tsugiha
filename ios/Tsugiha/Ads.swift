import AppTrackingTransparency
import GoogleMobileAds
import UIKit
import WebKit

/// Ad unit IDs. Debug builds use Google's official TEST units (they earn nothing, so testing never makes
/// invalid traffic); Release builds (App Store) use ツギハ？'s own units from AdMob.
enum AdIDs {
    #if DEBUG
    static let native = "ca-app-pub-3940256099942544/3986624511"     // TEST native advanced
    static let rewarded = "ca-app-pub-3940256099942544/1712485313"   // TEST rewarded
    #else
    static let native = "ca-app-pub-1627345074464683/8235649323"     // 結果画面ネイティブ
    static let rewarded = "ca-app-pub-1627345074464683/5910362170"   // ご褒美動画
    #endif

    private static var started = false
    /// Starts the SDK once. The first time, iOS asks whether ads may use the advertising ID;
    /// either answer is fine (without it the ads are simply not personalised).
    static func start(then done: @escaping () -> Void) {
        if started { return done() }
        started = true
        let go = { MobileAds.shared.start(completionHandler: nil); done() }
        var ask = ATTrackingManager.trackingAuthorizationStatus == .notDetermined
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-shotjs") { ask = false }   // screenshot runs: no prompt over the screen
        #endif
        if ask {
            ATTrackingManager.requestTrackingAuthorization { _ in DispatchQueue.main.async(execute: go) }
        } else {
            go()
        }
    }
}

/// A native ad drawn like one of the game's cards, placed over an empty box the page keeps at the bottom
/// of the result. It lives inside the web view's scroll view, so it scrolls with the page.
final class NativeAdSlot: NSObject, NativeAdLoaderDelegate {
    weak var webView: WKWebView?
    /// Tells the page how tall the card is, so the page keeps that much room for it.
    var onHeight: ((CGFloat) -> Void)?
    private var loader: AdLoader?
    private var adView: NativeAdView?
    private var want = false
    private var frame = CGRect.zero
    private var colors = (surface: UIColor.systemBackground, ink: UIColor.label, muted: UIColor.secondaryLabel, line: UIColor.systemGreen, rule: UIColor.separator)

    /// show=false hides the card (no result yet, a dialog is open, or a 応援パック owner).
    func update(show: Bool, x: CGFloat, y: CGFloat, width: CGFloat) {
        want = show
        frame = CGRect(x: x, y: y, width: width, height: 0)
        if show && loader == nil, let root = webView?.window?.rootViewController {
            AdIDs.start {
                let loader = AdLoader(adUnitID: AdIDs.native, rootViewController: root, adTypes: [.native], options: nil)
                loader.delegate = self
                self.loader = loader
                loader.load(Request())
            }
        }
        layout()
    }

    func setColors(_ c: [String: String]) {
        func col(_ k: String, _ d: UIColor) -> UIColor { c[k].flatMap(UIColor.init(css:)) ?? d }
        colors = (col("surface", colors.surface), col("ink", colors.ink), col("muted", colors.muted), col("line", colors.line), col("rule", colors.rule))
        if let ad = adView?.nativeAd { build(ad) }
    }

    func adLoader(_ adLoader: AdLoader, didReceive nativeAd: NativeAd) { build(nativeAd) }
    func adLoader(_ adLoader: AdLoader, didFailToReceiveAdWithError error: Error) { onHeight?(0) }

    private func layout() {
        guard let view = adView else { return }
        view.isHidden = !want || frame.width < 10
        guard !view.isHidden else { return }
        let size = view.systemLayoutSizeFitting(CGSize(width: frame.width, height: UIView.layoutFittingCompressedSize.height),
                                                withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel)
        view.frame = CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: ceil(size.height))
        if webView?.scrollView !== view.superview { webView?.scrollView.addSubview(view) }
        onHeight?(view.frame.height)
    }

    /// The card: 広告 label, icon + headline, body, picture/video, and the button.
    private func build(_ ad: NativeAd) {
        adView?.removeFromSuperview()
        let v = NativeAdView()
        v.backgroundColor = colors.surface
        v.layer.cornerRadius = 8
        v.layer.borderWidth = 1
        v.layer.borderColor = colors.rule.cgColor
        v.clipsToBounds = true

        let tag = UILabel()
        tag.text = " 広告 "
        tag.font = .systemFont(ofSize: 11, weight: .bold)
        tag.textColor = colors.surface
        tag.backgroundColor = colors.muted
        tag.layer.cornerRadius = 3
        tag.clipsToBounds = true

        let icon = UIImageView(image: ad.icon?.image)
        icon.isHidden = ad.icon == nil
        icon.layer.cornerRadius = 6
        icon.clipsToBounds = true
        icon.widthAnchor.constraint(equalToConstant: 40).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 40).isActive = true

        let headline = UILabel()
        headline.text = ad.headline
        headline.font = .systemFont(ofSize: 16, weight: .bold)
        headline.textColor = colors.ink
        headline.numberOfLines = 2

        let advertiser = UILabel()
        advertiser.text = ad.advertiser
        advertiser.isHidden = ad.advertiser == nil
        advertiser.font = .systemFont(ofSize: 12)
        advertiser.textColor = colors.muted

        let titles = UIStackView(arrangedSubviews: [headline, advertiser])
        titles.axis = .vertical
        titles.spacing = 2
        let top = UIStackView(arrangedSubviews: [icon, titles])
        top.spacing = 10
        top.alignment = .center

        let body = UILabel()
        body.text = ad.body
        body.isHidden = ad.body == nil
        body.font = .systemFont(ofSize: 13)
        body.textColor = colors.muted
        body.numberOfLines = 3

        let media = MediaView()
        media.mediaContent = ad.mediaContent
        media.contentMode = .scaleAspectFill
        media.clipsToBounds = true
        media.layer.cornerRadius = 6
        let ratio = ad.mediaContent.aspectRatio > 0 ? ad.mediaContent.aspectRatio : 16.0 / 9.0
        let keepRatio = media.heightAnchor.constraint(equalTo: media.widthAnchor, multiplier: 1 / ratio)
        keepRatio.priority = .defaultHigh   // the picture keeps its shape, but never taller than 180pt
        NSLayoutConstraint.activate([keepRatio, media.heightAnchor.constraint(lessThanOrEqualToConstant: 180)])

        let cta = UIButton(type: .system)
        cta.setTitle(ad.callToAction ?? "詳しく見る", for: .normal)
        cta.titleLabel?.font = .systemFont(ofSize: 15, weight: .bold)
        cta.setTitleColor(.white, for: .normal)
        cta.backgroundColor = colors.line
        cta.layer.cornerRadius = 6
        cta.heightAnchor.constraint(equalToConstant: 42).isActive = true
        cta.isUserInteractionEnabled = false   // the SDK handles the tap
        cta.isHidden = ad.callToAction == nil

        let tagRow = UIStackView(arrangedSubviews: [tag, UIView()])
        let stack = UIStackView(arrangedSubviews: [tagRow, top, body, media, cta])
        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: v.topAnchor, constant: 12),
            stack.bottomAnchor.constraint(equalTo: v.bottomAnchor, constant: -12),
            stack.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -12),
        ])
        v.headlineView = headline
        v.iconView = icon
        v.bodyView = body
        v.advertiserView = advertiser
        v.mediaView = media
        v.callToActionView = cta
        v.nativeAd = ad
        adView = v
        layout()
    }
}

/// "Watch a video to …" — only when the player chooses it. The reward is given only for a finished video.
final class RewardedVideo {
    private var ad: RewardedAd?
    private var loading = false

    func preload() {
        guard ad == nil, !loading else { return }
        loading = true
        AdIDs.start {
            RewardedAd.load(with: AdIDs.rewarded, request: Request()) { ad, _ in
                self.loading = false
                self.ad = ad
            }
        }
    }

    /// done(true) when the video was watched to the end.
    func show(from root: UIViewController, done: @escaping (Bool, String) -> Void) {
        let present = { (ad: RewardedAd) in
            var earned = false
            ad.present(from: root) { earned = true }
            self.ad = nil
            // the reward handler runs before the ad closes; report a little later so the page is back on screen
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.watch(earned: { earned }, done: done) }
        }
        if let ad { return present(ad) }
        AdIDs.start {
            RewardedAd.load(with: AdIDs.rewarded, request: Request()) { ad, error in
                guard let ad else { return done(false, "noad") }
                present(ad)
            }
        }
    }

    /// Waits until the video screen is closed, then reports whether the reward was earned.
    private func watch(earned: @escaping () -> Bool, done: @escaping (Bool, String) -> Void) {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let presented = scene?.windows.first(where: \.isKeyWindow)?.rootViewController?.presentedViewController
        if presented != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.watch(earned: earned, done: done) }
        } else {
            done(earned(), earned() ? "earned" : "closed")
            preload()
        }
    }
}

extension UIColor {
    /// "#1b232c" or "rgb(27, 35, 44)" from the page's CSS.
    convenience init?(css: String) {
        let s = css.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#"), s.count == 7, let v = Int(s.dropFirst(), radix: 16) {
            self.init(red: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
            return
        }
        let nums = s.components(separatedBy: CharacterSet(charactersIn: "0123456789.").inverted).compactMap(Double.init)
        guard s.hasPrefix("rgb"), nums.count >= 3 else { return nil }
        self.init(red: nums[0] / 255, green: nums[1] / 255, blue: nums[2] / 255, alpha: 1)
    }
}
