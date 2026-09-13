import SwiftUI

enum GrowLanguage: String, CaseIterable, Identifiable {
    case japanese = "ja"
    case english = "en"
    case simplifiedChinese = "zh-Hans"

    var id: String { rawValue }
    var identifier: String { rawValue }

    var displayName: String {
        switch self {
        case .japanese:
            return "日本語"
        case .english:
            return "英語"
        case .simplifiedChinese:
            return "中国語"
        }
    }
}

enum GrowLocale {
    static let presentationIdentifier = GrowLanguage.japanese.identifier

    static var presentation: Locale {
        Locale(identifier: presentationIdentifier)
    }

    static var presentationBundle: Bundle {
        guard
            let path = Bundle.main.path(forResource: presentationIdentifier, ofType: "lproj"),
            let bundle = Bundle(path: path)
        else {
            return .main
        }
        return bundle
    }
}

enum L10n {
    static func key(_ value: String) -> LocalizedStringKey {
        LocalizedStringKey(value)
    }

    static func string(_ key: String) -> String {
        NSLocalizedString(key, bundle: GrowLocale.presentationBundle, comment: "")
    }

    static func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: string(key), locale: GrowLocale.presentation, arguments: arguments)
    }
}

struct LocalizedDataText: View {
    let key: String
    var isVerbatim: Bool = false

    var body: some View {
        if isVerbatim {
            Text(verbatim: key)
        } else {
            Text(L10n.key(key))
        }
    }
}
