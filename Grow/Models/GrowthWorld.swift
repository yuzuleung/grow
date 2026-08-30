import SwiftUI

struct GrowthWorld {
    var domains: [GrowthDomain]
    var evidence: [GrowthEvidence]

    func domain(id: String) -> GrowthDomain? {
        domains.first { $0.id == id }
    }

    func skill(id: String) -> GrowthSkill? {
        domains.flatMap(\.skills).first { $0.id == id }
    }
}

struct GrowthDomain: Identifiable {
    let id: String
    var title: String
    var subtitle: String
    var color: Color
    var position: CGPoint
    var scale: CGFloat
    var skills: [GrowthSkill]

    var localizedTitle: String { L10n.string(title) }
    var localizedSubtitle: String { L10n.string(subtitle) }
    var evidenceCount: Int { skills.reduce(0) { $0 + $1.evidenceCount } }
}

struct GrowthSkill: Identifiable, Hashable {
    let id: String
    var title: String
    var stage: GrowthStage
    var subskills: [GrowthSubskill]
    var evidenceCount: Int

    var localizedTitle: String { L10n.string(title) }
}

struct GrowthSubskill: Identifiable, Hashable {
    let id: String
    var title: String
    var stage: GrowthStage
    var evidenceCount: Int

    var localizedTitle: String { L10n.string(title) }
}

struct GrowthEvidence: Identifiable, Hashable {
    let id: String
    let domainID: String
    let skillID: String
    let date: Date
    let title: String
    let category: GrowthCategory

    var localizedTitle: String { L10n.string(title) }
}

struct MockAIStructure {
    let domainTitle: String
    let skillTitle: String
    let subskillTitle: String
    let type: GrowthCategory
    let duplicateSkillTitle: String
    let proposedDomainTitle: String
}
