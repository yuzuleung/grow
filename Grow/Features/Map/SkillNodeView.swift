import SwiftUI

struct SkillNodeView: View {
    let node: SkillNode
    let zoom: CGFloat
    let isHighlighted: Bool
    let isDimmed: Bool
    let isRevealed: Bool

    var body: some View {
        let diameter = SkillVisualizationStyle.nodeDiameter(for: node, zoom: zoom)
        let opacity = SkillVisualizationStyle.opacity(for: node, zoom: zoom)
        VStack(spacing: node.level == .domain ? 8 : 5) {
            ZStack {
                if node.hasRecentGrowth || node.isNewToday {
                    Circle()
                        .fill(node.domain.color.opacity(0.14))
                        .frame(width: diameter + 24, height: diameter + 24)
                        .scaleEffect(isRevealed ? 1.08 : 0.82)
                        .animation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: isRevealed)
                }

                Circle()
                    .fill(node.domain.color.opacity(0.16 + min(Double(node.evidenceCount) * 0.035, 0.28)))
                    .frame(width: diameter + 10, height: diameter + 10)
                    .blur(radius: isHighlighted || node.hasRecentGrowth ? 2 : 0)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                node.domain.color.opacity(0.95),
                                node.domain.color.opacity(0.28)
                            ],
                            center: .topLeading,
                            startRadius: 2,
                            endRadius: diameter
                        )
                    )
                    .frame(width: diameter, height: diameter)
                    .overlay(Circle().stroke(Color.white.opacity(node.level == .domain ? 0.38 : 0.24), lineWidth: node.level == .domain ? 1.4 : 1))
                    .shadow(color: node.domain.color.opacity(isHighlighted || node.hasRecentGrowth ? 0.62 : 0.22), radius: isHighlighted || node.hasRecentGrowth ? 18 : 7)
            }

            label
        }
        .opacity(isDimmed ? opacity * 0.34 : opacity)
        .scaleEffect((isHighlighted ? 1.10 : 1) * (isRevealed ? 1 : (node.isNewToday ? 0.56 : 0.74)))
        .animation(.spring(response: 0.46, dampingFraction: 0.78), value: zoom)
        .animation(.spring(response: node.isNewToday ? 0.72 : 0.46, dampingFraction: 0.76).delay(node.isNewToday ? 0.32 : 0), value: isRevealed)
        .allowsHitTesting(opacity > 0.28)
        .zIndex(zIndex)
    }

    private var label: some View {
        VStack(spacing: 3) {
            LocalizedDataText(key: node.title, isVerbatim: node.isUserDefined)
                    .font(labelFont)
                    .foregroundStyle(node.level == .domain ? GrowColors.text : GrowColors.text.opacity(0.94))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .frame(width: labelWidth)
                    .minimumScaleFactor(0.72)

            if zoom > 2.18 && node.level != .domain {
                Text(L10n.format("map.node.detail", L10n.string(node.stage.rawValue), SkillVisualizationStyle.evidenceText(for: node.evidenceCount)))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(GrowColors.secondaryText)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .frame(width: 122)
                    .transition(.opacity)
            }
        }
    }

    private var labelFont: Font {
        switch node.level {
        case .domain:
            return .system(size: 17, weight: .bold)
        case .skill:
            return .system(size: zoom > 1.25 ? 13 : 11, weight: .semibold)
        case .subskill:
            return .system(size: zoom > 1.95 ? 12 : 10, weight: .medium)
        }
    }

    private var labelWidth: CGFloat {
        switch node.level {
        case .domain:
            return 126
        case .skill:
            return 112
        case .subskill:
            return zoom > 2.18 ? 120 : 86
        }
    }

    private var zIndex: Double {
        switch node.level {
        case .domain:
            return 3
        case .skill:
            return 2
        case .subskill:
            return 1
        }
    }
}
