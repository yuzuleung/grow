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

/// This preference is intentionally separate from the interface locale.
/// Grow's current interface is Japanese, while a person's records and AI
/// companion can naturally move between the three languages supported by the
/// app. `automatic` follows the language of the current record or message.
enum AIOutputLanguage: String, Codable, CaseIterable, Identifiable {
    case automatic
    case japanese
    case english
    case simplifiedChinese

    var id: String { rawValue }

    var title: String {
        switch self {
        case .automatic: return "入力に合わせる"
        case .japanese: return "日本語"
        case .english: return "English"
        case .simplifiedChinese: return "简体中文"
        }
    }

    var detail: String {
        switch self {
        case .automatic: return "記録・会話の言語を自動で使います"
        case .japanese: return "AIの整理と手紙を日本語で書きます"
        case .english: return "AI writes organization and letters in English"
        case .simplifiedChinese: return "AI 会用简体中文整理记录和写信"
        }
    }

    var languageIdentifier: String? {
        switch self {
        case .automatic: return nil
        case .japanese: return "ja-JP"
        case .english: return "en-US"
        case .simplifiedChinese: return "zh-Hans"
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
