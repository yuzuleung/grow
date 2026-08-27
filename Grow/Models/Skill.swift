import SwiftUI

struct SkillNode: Identifiable, Hashable {
    let id: String
    var title: String
    var level: SkillLevel = .skill
    var parentSkillID: String?
    var cluster: SkillCluster
    var stage: GrowthStage
    var evidenceCount: Int = 1
    var lastUpdated: Date?
    var strength: CGFloat
    var position: CGPoint
    var connections: [String]
    var relatedSkills: [String] = []
    var isNewToday: Bool = false

    var name: String { title }
    var domain: SkillCluster { cluster }
    var hasRecentGrowth: Bool {
        guard let lastUpdated else { return false }
        return Calendar.current.dateComponents([.day], from: lastUpdated, to: Date()).day.map { $0 <= 7 } ?? false
    }
}

enum SkillCluster: String, CaseIterable, Hashable {
    case product = "Product"
    case ai = "AI"
    case design = "Design"
    case engineering = "Engineering"

    var color: Color {
        switch self {
        case .product: return Color(red: 0.35, green: 0.68, blue: 0.96)
        case .ai: return Color(red: 0.65, green: 0.88, blue: 0.63)
        case .design: return Color(red: 0.95, green: 0.58, blue: 0.70)
        case .engineering: return Color(red: 0.98, green: 0.74, blue: 0.38)
        }
    }
}

enum SkillLevel: String, CaseIterable, Hashable {
    case domain = "Domain"
    case skill = "Skill"
    case subskill = "Subskill"

    var minZoom: CGFloat {
        switch self {
        case .domain: return 0.70
        case .skill: return 1.05
        case .subskill: return 1.72
        }
    }
}

enum GrowthStage: String, CaseIterable, Hashable {
    case touched = "开始接触"
    case learning = "学习中"
    case practice = "实践中"
    case independent = "可以独立使用"
    case evidence = "有作品 / 证据"
}

enum GrowthCategory: String, CaseIterable, Hashable, Identifiable {
    case learning = "学习"
    case work = "工作实践"
    case project = "项目"
    case reading = "阅读"
    case course = "课程"
    case output = "输出"
    case helping = "帮助别人"
    case other = "其他"

    var id: String { rawValue }
}
