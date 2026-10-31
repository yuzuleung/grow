import SwiftUI

enum GrowColors {
    static let background = Color(red: 0.988, green: 0.974, blue: 0.946)
    static let surface = Color.white.opacity(0.76)
    static let surfaceStrong = Color(red: 1.0, green: 0.992, blue: 0.972)
    static let text = Color(red: 0.07, green: 0.27, blue: 0.40)
    static let seaBlue = Color(red: 0.33, green: 0.62, blue: 0.78)
    // Blue is the world-wide accent. Keeping this alias means onboarding,
    // selection, growth and calls to action all share one visual language.
    static let primary = seaBlue
    // Energy keeps its own established palette. It is feedback about a
    // growing island, not a general app selection/control color.
    static let energyStart = Color(red: 0.49, green: 0.68, blue: 0.48)
    static let secondaryText = Color(red: 0.36, green: 0.47, blue: 0.55)
    static let softBlue = Color(red: 0.86, green: 0.95, blue: 0.99)
    static let line = Color(red: 0.48, green: 0.68, blue: 0.77).opacity(0.24)
    static let lineBlue = Color(red: 0.33, green: 0.62, blue: 0.78).opacity(0.24)
    static let mist = Color(red: 0.87, green: 0.95, blue: 0.98)
    static let sand = Color(red: 0.95, green: 0.89, blue: 0.78)
    static let blush = Color(red: 0.98, green: 0.86, blue: 0.82)
    static let warmWhite = Color(red: 1.0, green: 0.988, blue: 0.964)
    static let shadow = Color.black.opacity(0.055)
}

enum GrowMetrics {
    static let pagePadding: CGFloat = 22
    static let cardRadius: CGFloat = 26
    static let compactCardRadius: CGFloat = 20
    static let controlHeight: CGFloat = 48
}

struct GrowBackground: View {
    var body: some View {
        ZStack {
            GrowColors.background.ignoresSafeArea()
            LinearGradient(
                colors: [
                    Color.white.opacity(0.70),
                    GrowColors.mist.opacity(0.42),
                    GrowColors.background.opacity(0.95)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        }
    }
}

struct GrowSeaBackground: View {
    var body: some View {
        GeometryReader { proxy in
            BundlePNGImage(name: "growth_home_sea_bg")
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
                .ignoresSafeArea(.all)
        }
        .ignoresSafeArea(.all)
    }
}

struct GrowCardBackground: ViewModifier {
    var radius: CGFloat = GrowMetrics.cardRadius
    var opacity: Double = 0.78
    var stroke: Color = GrowColors.line
    var shadowOpacity: Double = 0.055

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Color.white.opacity(opacity))
                    .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(stroke))
                    .shadow(color: Color.black.opacity(shadowOpacity), radius: 16, x: 0, y: 7)
            )
    }
}

extension View {
    func growCard(radius: CGFloat = GrowMetrics.cardRadius, opacity: Double = 0.78, stroke: Color = GrowColors.line, shadowOpacity: Double = 0.055) -> some View {
        modifier(GrowCardBackground(radius: radius, opacity: opacity, stroke: stroke, shadowOpacity: shadowOpacity))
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
