import SwiftUI

/// ツギハ？ for iPhone: the web game bundled inside the app (works offline),
/// with iPhone vibration, the iPhone share sheet and daily notifications added natively.
@main
struct TsugihaApp: App {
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
            ? UIColor(red: 0x12 / 255, green: 0x16 / 255, blue: 0x1b / 255, alpha: 1)
            : UIColor(red: 0xee / 255, green: 0xf0 / 255, blue: 0xec / 255, alpha: 1)
    }
}
