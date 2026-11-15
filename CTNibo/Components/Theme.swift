import SwiftUI

enum AppTheme {
    static let background = Color(red: 0.975, green: 0.980, blue: 0.990) // Clean off-white
    static let surface = Color.white
    static let surfaceMuted = Color(red: 0.945, green: 0.953, blue: 0.968) // Light-grey surface
    static let border = Color(red: 0.88, green: 0.90, blue: 0.93)

    static let primaryText = Color(red: 0.13, green: 0.15, blue: 0.19) // Dark charcoal
    static let secondaryText = Color(red: 0.42, green: 0.46, blue: 0.53) // Muted grey

    static let primaryAccent = Color(red: 0.16, green: 0.31, blue: 0.78) // Deep indigo/blue
    static let secondaryAccent = Color(red: 0.08, green: 0.62, blue: 0.60) // Soft teal
    static let danger = Color(red: 0.82, green: 0.22, blue: 0.24)
    static let success = Color(red: 0.13, green: 0.65, blue: 0.36)
}
