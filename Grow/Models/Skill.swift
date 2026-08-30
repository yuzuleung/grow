import SwiftUI

struct SkillNode: Identifiable {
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
    var isFeaturedOnOverview: Bool = false
    var isUserPinned: Bool = false
    var isUserDefined: Bool = false
    var isNewToday: Bool = false

    var name: String { title }
    var domain: SkillCluster { cluster }
    var localizedTitle: String {
        isUserDefined ? title : L10n.string(title)
    }

    var hasRecentGrowth: Bool {
        guard let lastUpdated else { return false }
        return Calendar.current.dateComponents([.day], from: lastUpdated, to: Date()).day.map { $0 <= 7 } ?? false
    }
}

struct SkillCluster: Hashable, Identifiable {
    let id: String
    let name: String
    let colorID: String
    let color: Color

    var rawValue: String { name }

    var localizedName: String {
        L10n.string(name)
    }

    static let product = SkillCluster(id: "product", name: "domain.product", colorID: "sky", color: Color(red: 0.35, green: 0.68, blue: 0.96))
    static let ai = SkillCluster(id: "ai", name: "domain.ai", colorID: "sprout", color: Color(red: 0.65, green: 0.88, blue: 0.63))
    static let design = SkillCluster(id: "design", name: "domain.design", colorID: "rose", color: Color(red: 0.95, green: 0.58, blue: 0.70))
    static let engineering = SkillCluster(id: "engineering", name: "domain.engineering", colorID: "sun", color: Color(red: 0.98, green: 0.74, blue: 0.38))
    static let photography = SkillCluster(id: "photography", name: "domain.photography", colorID: "periwinkle", color: Color(red: 0.67, green: 0.77, blue: 0.98))
    static let fitness = SkillCluster(id: "fitness", name: "domain.fitness", colorID: "coral", color: Color(red: 0.98, green: 0.54, blue: 0.42))
    static let english = SkillCluster(id: "english", name: "domain.english", colorID: "lavender", color: Color(red: 0.76, green: 0.64, blue: 0.98))
    static let communication = SkillCluster(id: "communication", name: "domain.communication", colorID: "amber", color: Color(red: 0.98, green: 0.82, blue: 0.48))
    static let health = SkillCluster(id: "health", name: "domain.health", colorID: "sage", color: Color(red: 0.64, green: 0.78, blue: 0.58))
    static let projects = SkillCluster(id: "projects", name: "domain.projects", colorID: "wood", color: Color(red: 0.74, green: 0.62, blue: 0.47))
    static let mind = SkillCluster(id: "mind", name: "domain.mind", colorID: "mist", color: Color(red: 0.58, green: 0.73, blue: 0.80))
    static let relationships = SkillCluster(id: "relationships", name: "domain.relationships", colorID: "blush", color: Color(red: 0.92, green: 0.68, blue: 0.64))

    static func custom(id: String, name: String, color: Color) -> SkillCluster {
        SkillCluster(id: id, name: name, colorID: id, color: color)
    }

    static func == (lhs: SkillCluster, rhs: SkillCluster) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

enum SkillLevel: String, CaseIterable, Hashable {
    case domain = "skill.level.domain"
    case skill = "skill.level.skill"
    case subskill = "skill.level.subskill"

    var minZoom: CGFloat {
        switch self {
        case .domain: return 0.70
        case .skill: return 1.05
        case .subskill: return 1.72
        }
    }
}

enum GrowthStage: String, CaseIterable, Hashable {
    case touched = "growth.stage.touched"
    case learning = "growth.stage.learning"
    case practice = "growth.stage.practice"
    case independent = "growth.stage.independent"
    case evidence = "growth.stage.evidence"
}

enum GrowthCategory: String, CaseIterable, Hashable, Identifiable {
    case learning = "growth.category.learning"
    case work = "growth.category.work"
    case project = "growth.category.project"
    case reading = "growth.category.reading"
    case course = "growth.category.course"
    case output = "growth.category.output"
    case helping = "growth.category.helping"
    case other = "growth.category.other"

    var id: String { rawValue }
}
