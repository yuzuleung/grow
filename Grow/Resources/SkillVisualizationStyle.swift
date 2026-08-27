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

        let semanticLift = skill.level == .subskill && zoom > 2.15 ? 5 : 0
        return base + evidenceLift + semanticLift
    }

    static func opacity(for skill: SkillNode, zoom: CGFloat) -> Double {
        let levelOpacity = semanticOpacity(for: skill.level, zoom: zoom)
        return levelOpacity * stageOpacity(skill.stage)
    }

    static func semanticOpacity(for level: SkillLevel, zoom: CGFloat) -> Double {
        switch level {
        case .domain:
            return 1
        case .skill:
            return smoothStep(edge0: 0.92, edge1: 1.26, value: zoom)
        case .subskill:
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
            return 2.1
        }
        return child.level == .subskill ? 1.0 : 1.45
    }

    static func lineOpacity(to child: SkillNode, zoom: CGFloat) -> Double {
        max(0.10, semanticOpacity(for: child.level, zoom: zoom) * 0.55)
    }

    static func evidenceText(for count: Int) -> String {
        switch count {
        case 0:
            return "还在萌芽"
        case 1...2:
            return "\(count) 条 evidence"
        case 3...5:
            return "\(count) 条 evidence"
        default:
            return "\(count)+ 条 evidence"
        }
    }

    private static func smoothStep(edge0: Double, edge1: Double, value: CGFloat) -> Double {
        let x = min(max((Double(value) - edge0) / (edge1 - edge0), 0), 1)
        return x * x * (3 - 2 * x)
    }
}
