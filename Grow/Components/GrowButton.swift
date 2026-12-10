import SwiftUI

struct GrowButton: View {
    @Environment(\.growTheme) private var theme
    let titleKey: String
    var icon: String = "sparkle"
    var isVerbatim: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                label
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .foregroundStyle(Color.white)
            .background(
                Capsule()
                    .fill(theme.primary)
                    .shadow(color: theme.primary.opacity(0.26), radius: 14, x: 0, y: 7)
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var label: some View {
        if isVerbatim {
            Text(verbatim: titleKey)
        } else {
            Text(L10n.key(titleKey))
        }
    }
}

struct SoftChip: View {
    @Environment(\.growTheme) private var theme
    let titleKey: String
    var isSelected: Bool = true
    var color: Color? = nil
    var isVerbatim: Bool = false

    var body: some View {
        label
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(isSelected ? theme.text : theme.secondaryText)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(isSelected ? (color ?? theme.primary).opacity(0.16) : Color.white.opacity(0.55))
                    .overlay(
                        Capsule()
                            .stroke(isSelected ? (color ?? theme.primary).opacity(0.42) : theme.line, lineWidth: 1)
                    )
            )
    }

    @ViewBuilder private var label: some View {
        if isVerbatim {
            Text(verbatim: titleKey)
        } else {
            Text(L10n.key(titleKey))
        }
    }
}

#Preview("Grow controls") {
    ZStack {
        GrowSeaBackground()
        VStack(spacing: 16) {
            GrowButton(titleKey: "phase1.organize", icon: "sparkles") {}
            HStack(spacing: 10) {
                SoftChip(titleKey: "写真", isSelected: true, isVerbatim: true)
                SoftChip(titleKey: "健康", isSelected: false, isVerbatim: true)
            }
        }
        .padding(24)
    }
    .environment(\.locale, GrowLocale.presentation)
}
