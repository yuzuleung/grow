import SwiftUI

enum SkillVisualizationStyle {
    static func nodeDiameter(for skill: SkillNode, zoom: CGFloat) -> CGFloat {
        let base: CGFloat
        switch skill.level {
        case .domain:
            base = 76
        case .skill:
            base = 48
        case .subskill:
            base = 31
        }

        let evidenceLift: CGFloat
        switch skill.evidenceCount {
        case 0...2:
            evidenceLift = 0
        case 3...5:
            evidenceLift = 8
        default:
            evidenceLift = 15
        }

        let semanticLift: CGFloat = skill.level == .subskill && zoom > 2.15 ? 5 : 0
        return base + evidenceLift + semanticLift
    }

    static func opacity(for skill: SkillNode, zoom: CGFloat) -> Double {
        let levelOpacity = semanticOpacity(for: skill, zoom: zoom)
        return levelOpacity * stageOpacity(skill.stage)
    }

    static func semanticOpacity(for skill: SkillNode, zoom: CGFloat) -> Double {
        switch skill.level {
        case .domain:
            return 1
        case .skill:
            if skill.isFeaturedOnOverview || skill.isUserPinned || skill.evidenceCount >= 3 || skill.hasRecentGrowth {
                return max(0.56, smoothStep(edge0: 0.72, edge1: 1.02, value: zoom))
            }
            return smoothStep(edge0: 1.05, edge1: 1.36, value: zoom)
        case .subskill:
            if skill.isFeaturedOnOverview || skill.isUserPinned || skill.evidenceCount >= 3 || skill.hasRecentGrowth {
                return max(0.38, smoothStep(edge0: 1.02, edge1: 1.42, value: zoom))
            }
            return smoothStep(edge0: 1.58, edge1: 1.95, value: zoom)
        }
    }

    static func stageOpacity(_ stage: GrowthStage) -> Double {
        switch stage {
        case .touched:
            return 0.48
        case .learning:
            return 0.66
        case .practice:
            return 0.82
        case .independent:
            return 0.94
        case .evidence:
            return 1
        }
    }

    static func lineWidth(from parent: SkillNode, to child: SkillNode) -> CGFloat {
        if parent.level == .domain {
            return 2.8
        }
        return child.level == .subskill ? 1.05 : 1.75
    }

    static func lineOpacity(to child: SkillNode, zoom: CGFloat) -> Double {
        max(0.08, semanticOpacity(for: child, zoom: zoom) * (child.level == .subskill ? 0.42 : 0.58))
    }

    static func evidenceText(for count: Int) -> String {
        switch count {
        case 0:
            return L10n.string("evidence.empty")
        case 1...2:
            return L10n.format("evidence.count", count)
        case 3...5:
            return L10n.format("evidence.count", count)
        default:
            return L10n.format("evidence.countPlus", count)
        }
    }

    private static func smoothStep(edge0: Double, edge1: Double, value: CGFloat) -> Double {
        let x = min(max((Double(value) - edge0) / (edge1 - edge0), 0), 1)
        return x * x * (3 - 2 * x)
    }
}
