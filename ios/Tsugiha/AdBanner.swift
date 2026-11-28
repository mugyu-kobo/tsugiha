import AppTrackingTransparency
import GoogleMobileAds
import UIKit

/// One banner pinned to the bottom of the screen, shown only on the result screen
/// (the page asks for it) and never for 応援パック owners.
///
/// Debug builds use Google's official TEST unit ("Test Ad", earns nothing) so testing never makes invalid clicks;
/// Release builds (App Store) use the real unit 「結果画面バナー」 from AdMob.
final class AdBanner {
    #if DEBUG
    static let adUnitID = "ca-app-pub-3940256099942544/2934735716"   // TEST banner unit
    #else
    static let adUnitID = "ca-app-pub-1627345074464683/5518645782"   // 結果画面バナー
    #endif
    private static var started = false
    private let banner: BannerView
    private var loaded = false

    init(in container: UIView) {
        if !Self.started { MobileAds.shared.start(completionHandler: nil); Self.started = true }
        banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = Self.adUnitID
        banner.translatesAutoresizingMaskIntoConstraints = false
        banner.isHidden = true
        container.addSubview(banner)
        NSLayoutConstraint.activate([
            banner.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            banner.bottomAnchor.constraint(equalTo: container.safeAreaLayoutGuide.bottomAnchor),
        ])
    }

    func setVisible(_ show: Bool) {
        DispatchQueue.main.async {
            guard show else { self.banner.isHidden = true; return }
            if self.loaded { self.banner.isHidden = false; return }
            self.loaded = true
            // The first time an ad would appear (after the first finished game), iOS asks once whether ads may use
            // the advertising ID. Either answer is fine: without it the ads are simply not personalised.
            let load = {
                self.banner.rootViewController = self.banner.window?.rootViewController
                self.banner.load(Request())
                self.banner.isHidden = false
            }
            if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
                ATTrackingManager.requestTrackingAuthorization { _ in DispatchQueue.main.async(execute: load) }
            } else {
                load()
            }
        }
    }
}
