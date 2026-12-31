import SwiftUI

/// The app's colours in light and dark. The keyboard uses system colours instead, to sit next to Apple's.
enum Tone {
    static let ink = pair(light: 0xF2F5FA, dark: 0x090C13)
    static let surface = pair(light: 0xFFFFFF, dark: 0x141925)
    static let raised = pair(light: 0xE8EDF5, dark: 0x202737)
    static let text = pair(light: 0x0B1220, dark: 0xF3F6FC)
    static let muted = pair(light: 0x56617A, dark: 0x9CA8BD)
    /// The brand blue, the same in both. For the logo and filled buttons.
    static let blue = Color(red: 0.039, green: 0.518, blue: 1)
    /// Blue that stays readable as small text.
    static let sky = pair(light: 0x0059C9, dark: 0x99CCFF)

    private static func pair(light: Int, dark: Int) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

private extension UIColor {
    convenience init(hex: Int) {
        self.init(red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}
