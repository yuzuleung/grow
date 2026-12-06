import SwiftUI

struct GrowTheme: Equatable {
    let style: WorldVisualStyle
    var isConstellation: Bool { style == .constellation }
    var background: Color { isConstellation ? Color(red: 0.035, green: 0.065, blue: 0.13) : Color(red: 0.988, green: 0.974, blue: 0.946) }
    var surface: Color { isConstellation ? Color(red: 27/255, green: 39/255, blue: 61/255) : .white }
    var text: Color { isConstellation ? Color(red: 0.90, green: 0.93, blue: 0.97) : Color(red: 0.07, green: 0.27, blue: 0.40) }
    var secondaryText: Color { isConstellation ? Color(red: 0.65, green: 0.72, blue: 0.81) : Color(red: 0.36, green: 0.47, blue: 0.55) }
    var accent: Color { isConstellation ? Color(red: 0.92, green: 0.82, blue: 0.57) : Color(red: 0.33, green: 0.62, blue: 0.78) }
    var border: Color { isConstellation ? Color.white.opacity(0.20) : Color(red: 0.48, green: 0.68, blue: 0.77).opacity(0.24) }
    static var current: GrowTheme { GrowTheme(style: WorldVisualStyle.resolve(UserDefaults.standard.string(forKey: WorldVisualStyle.storageKey))) }
}

private struct GrowThemeKey: EnvironmentKey {
    static let defaultValue = GrowTheme(style: .island)
}
extension EnvironmentValues {
    var growTheme: GrowTheme {
        get { self[GrowThemeKey.self] }
        set { self[GrowThemeKey.self] = newValue }
    }
}

enum GrowColors {
    static var background: Color { GrowTheme.current.background }
    static var surface: Color { GrowTheme.current.isConstellation ? GrowTheme.current.surface : Color.white.opacity(0.76) }
    static var surfaceStrong: Color { GrowTheme.current.isConstellation ? GrowTheme.current.surface : Color(red: 1.0, green: 0.992, blue: 0.972) }
    static var text: Color { GrowTheme.current.text }
    static var seaBlue: Color { GrowTheme.current.accent }
    // Blue is the world-wide accent. Keeping this alias means onboarding,
    // selection, growth and calls to action all share one visual language.
    static var primary: Color { GrowTheme.current.isConstellation ? Color(red: 0.38, green: 0.32, blue: 0.18) : seaBlue }
    // Energy keeps its own established palette. It is feedback about a
    // growing island, not a general app selection/control color.
    static let energyStart = Color(red: 0.49, green: 0.68, blue: 0.48)
    static var secondaryText: Color { GrowTheme.current.secondaryText }
    static var adaptiveWhite: Color { GrowTheme.current.surface }
    static var softBlue: Color { GrowTheme.current.isConstellation ? Color(red: 0.16, green: 0.22, blue: 0.32) : Color(red: 0.86, green: 0.95, blue: 0.99) }
    static var line: Color { GrowTheme.current.border }
    static let lineBlue = Color(red: 0.33, green: 0.62, blue: 0.78).opacity(0.24)
    static var mist: Color { GrowTheme.current.isConstellation ? GrowTheme.current.surface : Color(red: 0.87, green: 0.95, blue: 0.98) }
    static let sand = Color(red: 0.95, green: 0.89, blue: 0.78)
    static let blush = Color(red: 0.98, green: 0.86, blue: 0.82)
    static var warmWhite: Color { GrowTheme.current.isConstellation ? GrowTheme.current.surface : Color(red: 1.0, green: 0.988, blue: 0.964) }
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
    @Environment(\.growTheme) private var theme
    var body: some View {
        Group {
            if theme.isConstellation {
                LinearGradient(colors: [Color(red: 0.07, green: 0.12, blue: 0.22), theme.background], startPoint: .top, endPoint: .bottom)
            } else {
                GeometryReader { proxy in
                    BundlePNGImage(name: "growth_home_sea_bg")
                        .scaledToFill().frame(width: proxy.size.width, height: proxy.size.height).clipped()
                }
            }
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
                    .fill(GrowColors.adaptiveWhite.opacity(opacity))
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
