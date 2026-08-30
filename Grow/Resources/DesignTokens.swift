import SwiftUI

enum GrowColors {
    static let background = Color(red: 0.045, green: 0.055, blue: 0.065)
    static let surface = Color.white.opacity(0.08)
    static let surfaceStrong = Color.white.opacity(0.14)
    static let text = Color(red: 0.94, green: 0.96, blue: 0.93)
    static let secondaryText = Color(red: 0.68, green: 0.73, blue: 0.70)
    static let primary = Color(red: 0.72, green: 0.95, blue: 0.72)
    static let line = Color.white.opacity(0.16)
}

struct GrowBackground: View {
    var body: some View {
        ZStack {
            GrowColors.background.ignoresSafeArea()
            LinearGradient(
                colors: [
                    Color(red: 0.12, green: 0.23, blue: 0.20).opacity(0.65),
                    Color(red: 0.10, green: 0.09, blue: 0.16).opacity(0.35),
                    GrowColors.background
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        }
    }
}

extension Date {
    var monthDayText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.setLocalizedDateFormatFromTemplate("Md")
        return formatter.string(from: self)
    }
}
