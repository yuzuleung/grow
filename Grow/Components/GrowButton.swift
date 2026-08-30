import SwiftUI

struct GrowButton: View {
    let titleKey: String
    var icon: String = "sparkle"
    var isVerbatim: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                label
                    .fontWeight(.semibold)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .foregroundStyle(Color(red: 0.05, green: 0.08, blue: 0.06))
            .background(
                Capsule()
                    .fill(GrowColors.primary)
                    .shadow(color: GrowColors.primary.opacity(0.35), radius: 18, x: 0, y: 8)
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
    let titleKey: String
    var isSelected: Bool = true
    var color: Color = GrowColors.primary
    var isVerbatim: Bool = false

    var body: some View {
        label
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(isSelected ? GrowColors.text : GrowColors.secondaryText)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(isSelected ? color.opacity(0.20) : Color.white.opacity(0.06))
                    .overlay(
                        Capsule()
                            .stroke(isSelected ? color.opacity(0.50) : Color.white.opacity(0.10), lineWidth: 1)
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
