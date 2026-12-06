import Foundation

/// A presentation preference shared by normal and demo worlds.
enum WorldVisualStyle: String, CaseIterable, Identifiable {
    case island
    case constellation

    static let storageKey = "grow.worldVisualStyle.v1"
    var id: String { rawValue }

    var title: String {
        switch self {
        case .island: return "島の世界"
        case .constellation: return "星の世界"
        }
    }

    static func resolve(_ rawValue: String?) -> WorldVisualStyle {
        rawValue.flatMap(Self.init(rawValue:)) ?? .island
    }

    /// An Xcode launch argument is a temporary override; once a person makes
    /// an explicit choice it must no longer mask the persisted preference.
    static func clearLaunchOverride(in defaults: UserDefaults = .standard) {
        var arguments = defaults.volatileDomain(forName: UserDefaults.argumentDomain)
        guard arguments.removeValue(forKey: storageKey) != nil else { return }
        defaults.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain)
    }
}
