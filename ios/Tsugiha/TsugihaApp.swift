import AVFoundation
import SwiftUI
import UserNotifications

/// ツギハ？ for iPhone: the web game bundled inside the app (works offline),
/// with iPhone vibration, the iPhone share sheet and daily notifications added natively.
@main
struct TsugihaApp: App {
    init() {
        // sounds and music follow the silent switch and mix with other apps' audio
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        // the daily notice also shows while the app is open
        UNUserNotificationCenter.current().delegate = NoticePresenter.shared
    }

    var body: some Scene {
        WindowGroup {
            GameView()
                .ignoresSafeArea(.container, edges: .bottom)
                .background(Color(uiColor: .gameBackground).ignoresSafeArea())
        }
    }
}

extension UIColor {
    /// Same background colours as the web page, so nothing flashes white while it loads.
    static let gameBackground = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0x14 / 255, green: 0x1a / 255, blue: 0x21 / 255, alpha: 1)
            : UIColor(red: 0xee / 255, green: 0xf0 / 255, blue: 0xec / 255, alpha: 1)
    }
}

/// Shows the daily notice as a banner even when ツギハ？ is the app on screen.
final class NoticePresenter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NoticePresenter()
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        done([.banner, .list, .sound])
    }
}
