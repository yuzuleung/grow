import SwiftUI

enum L10n {
    static func key(_ value: String) -> LocalizedStringKey {
        LocalizedStringKey(value)
    }

    static func string(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    static func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: string(key), locale: Locale.current, arguments: arguments)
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
