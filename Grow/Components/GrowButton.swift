import SwiftUI

struct GrowButton: View {
    let title: String
    var icon: String = "sparkle"
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                Text(title)
                    .fontWeight(.semibold)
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
}

struct SoftChip: View {
    let title: String
    var isSelected: Bool = true
    var color: Color = GrowColors.primary

    var body: some View {
        Text(title)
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
}
