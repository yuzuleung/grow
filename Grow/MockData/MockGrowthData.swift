import SwiftUI

enum MockGrowthData {
    static let initialSkills: [SkillNode] = augustSkillsBeforeToday

    static let augustSkillsBeforeToday: [SkillNode] = [
        domain("domain-product", "domain.product", .product, .independent, 7, "2026-08-18", CGPoint(x: 0.24, y: 0.28)),
        domain("domain-ai", "domain.ai", .ai, .practice, 5, "2026-08-22", CGPoint(x: 0.54, y: 0.22)),
        domain("domain-photography", "domain.photography", .photography, .learning, 4, "2026-08-20", CGPoint(x: 0.78, y: 0.35)),
        domain("domain-fitness", "domain.fitness", .fitness, .learning, 3, "2026-08-16", CGPoint(x: 0.26, y: 0.70)),
        domain("domain-english", "domain.english", .english, .practice, 4, "2026-08-21", CGPoint(x: 0.56, y: 0.74)),
        domain("domain-design", "domain.design", .design, .evidence, 6, "2026-08-19", CGPoint(x: 0.78, y: 0.70)),

        skill("product-management", "skill.productManagement", .product, "domain-product", .independent, 5, "2026-08-18", CGPoint(x: 0.12, y: 0.38)),
        skill("research", "skill.research", .product, "domain-product", .practice, 4, "2026-08-18", CGPoint(x: 0.28, y: 0.14)),
        skill("strategy", "skill.strategy", .product, "domain-product", .practice, 3, "2026-08-11", CGPoint(x: 0.13, y: 0.20)),
        skill("ai-product-design", "skill.aiProductDesign", .ai, "domain-ai", .practice, 4, "2026-08-22", CGPoint(x: 0.45, y: 0.35)),
        skill("llm-basics", "skill.llmBasics", .ai, "domain-ai", .learning, 2, "2026-07-18", CGPoint(x: 0.65, y: 0.11)),
        skill("film-photography", "skill.filmPhotography", .photography, "domain-photography", .learning, 3, "2026-08-20", CGPoint(x: 0.90, y: 0.24)),
        skill("composition", "skill.composition", .photography, "domain-photography", .learning, 2, "2026-08-12", CGPoint(x: 0.68, y: 0.46)),
        skill("editing", "skill.editing", .photography, "domain-photography", .learning, 2, "2026-08-13", CGPoint(x: 0.91, y: 0.47)),
        skill("running", "skill.running", .fitness, "domain-fitness", .learning, 3, "2026-08-16", CGPoint(x: 0.12, y: 0.78)),
        skill("strength", "skill.strength", .fitness, "domain-fitness", .touched, 1, "2026-07-28", CGPoint(x: 0.36, y: 0.86)),
        skill("speaking", "skill.speaking", .english, "domain-english", .practice, 3, "2026-08-21", CGPoint(x: 0.50, y: 0.90)),
        skill("presentation", "skill.presentation", .english, "domain-english", .learning, 2, "2026-08-15", CGPoint(x: 0.68, y: 0.84)),
        skill("ux-design", "skill.uxDesign", .design, "domain-design", .evidence, 5, "2026-08-19", CGPoint(x: 0.88, y: 0.61)),
        skill("visual-prototyping", "skill.visualPrototyping", .design, "domain-design", .evidence, 5, "2026-08-08", CGPoint(x: 0.70, y: 0.83)),

        subskill("user-interview", "skill.userInterview", .product, "research", .practice, 3, "2026-08-18", CGPoint(x: 0.35, y: 0.05)),
        subskill("prompt-design", "skill.promptDesign", .ai, "ai-product-design", .practice, 3, "2026-08-22", CGPoint(x: 0.38, y: 0.46)),
        subskill("llm-evaluation", "skill.llmEvaluation", .ai, "ai-product-design", .learning, 2, "2026-08-22", CGPoint(x: 0.55, y: 0.43)),
        subskill("film-stock", "skill.filmStock", .photography, "film-photography", .learning, 2, "2026-08-20", CGPoint(x: 0.97, y: 0.13)),
        subskill("exposure", "skill.exposure", .photography, "film-photography", .touched, 1, "2026-08-20", CGPoint(x: 0.86, y: 0.08)),
        subskill("pace", "skill.pace", .fitness, "running", .learning, 2, "2026-08-16", CGPoint(x: 0.06, y: 0.89)),
        subskill("endurance", "skill.endurance", .fitness, "running", .learning, 2, "2026-08-16", CGPoint(x: 0.08, y: 0.67)),
        subskill("recovery", "skill.recovery", .fitness, "running", .touched, 1, "2026-08-10", CGPoint(x: 0.20, y: 0.94)),
        subskill("storytelling", "skill.storytelling", .english, "presentation", .learning, 2, "2026-08-15", CGPoint(x: 0.75, y: 0.93)),
        subskill("prototyping", "skill.prototyping", .design, "visual-prototyping", .evidence, 5, "2026-08-08", CGPoint(x: 0.63, y: 0.94))
    ]

    static let augustSkillsAfterToday: [SkillNode] = {
        var skills = augustSkillsBeforeToday
        update(&skills, "film-photography", stage: .practice, evidence: 4, date: "2026-08-27", isNew: true)
        update(&skills, "exposure", stage: .learning, evidence: 2, date: "2026-08-27", isNew: true)
        update(&skills, "domain-photography", stage: .practice, evidence: 6, date: "2026-08-27", isNew: true)
        update(&skills, "composition", stage: .practice, evidence: 3, date: "2026-08-27", isNew: false)
        skills.append(subskill("night-photography", "skill.nightPhotography", .photography, "film-photography", .learning, 1, "2026-08-27", CGPoint(x: 0.98, y: 0.28), true))
        skills.append(subskill("metering", "skill.metering", .photography, "film-photography", .touched, 1, "2026-08-27", CGPoint(x: 0.82, y: 0.18), true))
        return skills
    }()

    static let juneSkills: [SkillNode] = [
        domain("domain-product", "domain.product", .product, .practice, 4, "2026-06-24", CGPoint(x: 0.30, y: 0.30)),
        domain("domain-design", "domain.design", .design, .practice, 3, "2026-06-18", CGPoint(x: 0.70, y: 0.33)),
        domain("domain-english", "domain.english", .english, .touched, 1, "2026-06-28", CGPoint(x: 0.48, y: 0.70)),
        skill("product-management", "skill.productManagement", .product, "domain-product", .practice, 3, "2026-06-24", CGPoint(x: 0.16, y: 0.42)),
        skill("ux-design", "skill.uxDesign", .design, "domain-design", .practice, 3, "2026-06-18", CGPoint(x: 0.82, y: 0.45)),
        skill("speaking", "skill.speaking", .english, "domain-english", .touched, 1, "2026-06-28", CGPoint(x: 0.56, y: 0.84))
    ]

    static let julySkills: [SkillNode] = [
        domain("domain-product", "domain.product", .product, .practice, 5, "2026-07-29", CGPoint(x: 0.24, y: 0.28)),
        domain("domain-ai", "domain.ai", .ai, .learning, 3, "2026-07-18", CGPoint(x: 0.54, y: 0.22)),
        domain("domain-photography", "domain.photography", .photography, .touched, 1, "2026-07-30", CGPoint(x: 0.78, y: 0.35)),
        domain("domain-fitness", "domain.fitness", .fitness, .touched, 1, "2026-07-28", CGPoint(x: 0.28, y: 0.72)),
        domain("domain-english", "domain.english", .english, .learning, 2, "2026-07-20", CGPoint(x: 0.58, y: 0.76)),
        skill("product-management", "skill.productManagement", .product, "domain-product", .practice, 4, "2026-07-29", CGPoint(x: 0.12, y: 0.38)),
        skill("ai-product-design", "skill.aiProductDesign", .ai, "domain-ai", .learning, 2, "2026-07-16", CGPoint(x: 0.45, y: 0.35)),
        skill("film-photography", "skill.filmPhotography", .photography, "domain-photography", .touched, 1, "2026-07-30", CGPoint(x: 0.90, y: 0.24)),
        skill("running", "skill.running", .fitness, "domain-fitness", .touched, 1, "2026-07-28", CGPoint(x: 0.12, y: 0.80)),
        skill("speaking", "skill.speaking", .english, "domain-english", .learning, 2, "2026-07-20", CGPoint(x: 0.50, y: 0.90)),
        subskill("prompt-design", "skill.promptDesign", .ai, "ai-product-design", .learning, 1, "2026-07-18", CGPoint(x: 0.38, y: 0.46))
    ]

    static let extractedSkills: [SkillNode] = [
        skill("film-photography", "skill.filmPhotography", .photography, "domain-photography", .practice, 4, "2026-08-27", CGPoint(x: 0.90, y: 0.24), true),
        subskill("exposure", "skill.exposure", .photography, "film-photography", .learning, 2, "2026-08-27", CGPoint(x: 0.86, y: 0.08), true),
        subskill("night-photography", "skill.nightPhotography", .photography, "film-photography", .learning, 1, "2026-08-27", CGPoint(x: 0.98, y: 0.28), true),
        subskill("metering", "skill.metering", .photography, "film-photography", .touched, 1, "2026-08-27", CGPoint(x: 0.82, y: 0.18), true)
    ]

    static let initialRecords: [GrowthRecord] = [
        record("r1", "film-photography", "2026-07-30", "record.film.load.title", .project, "record.film.load.note"),
        record("r2", "film-photography", "2026-08-20", "record.film.gold.title", .learning, "record.film.gold.note"),
        record("r3", "speaking", "2026-08-21", "record.english.share.title", .output, "record.english.share.note"),
        record("r4", "running", "2026-08-16", "record.running.3k.title", .other, "record.running.3k.note"),
        record("r5", "ai-product-design", "2026-07-16", "record.ai.flow.title", .project, "record.ai.flow.note"),
        record("r6", "prototyping", "2026-08-08", "record.prototype.path.title", .project, "record.prototype.path.note")
    ]

    static let todayRecords: [GrowthRecord] = [
        record("today-film", "film-photography", "2026-08-27", "record.today.film.title", .project, "record.today.film.note"),
        record("today-exposure", "exposure", "2026-08-27", "record.today.exposure.title", .learning, "record.today.exposure.note"),
        record("today-night", "night-photography", "2026-08-27", "record.today.night.title", .project, "record.today.night.note"),
        record("today-metering", "metering", "2026-08-27", "record.today.metering.title", .learning, "record.today.metering.note")
    ]

    static func pathText(for skill: SkillNode) -> String {
        guard let parentID = skill.parentSkillID, let parent = augustSkillsAfterToday.first(where: { $0.id == parentID }) else {
            return skill.domain.localizedName
        }
        if let grandID = parent.parentSkillID, let grand = augustSkillsAfterToday.first(where: { $0.id == grandID }) {
            return L10n.format("map.path.three", grand.localizedTitle, parent.localizedTitle, skill.localizedTitle)
        }
        return L10n.format("map.path.two", parent.localizedTitle, skill.localizedTitle)
    }

    private static func domain(_ id: String, _ title: String, _ domain: SkillCluster, _ stage: GrowthStage, _ evidence: Int, _ date: String, _ position: CGPoint, _ isNew: Bool = false) -> SkillNode {
        SkillNode(id: id, title: title, level: .domain, parentSkillID: nil, cluster: domain, stage: stage, evidenceCount: evidence, lastUpdated: dateValue(date), strength: CGFloat(evidence) / 8, position: position, connections: [], isNewToday: isNew)
    }

    private static func skill(_ id: String, _ title: String, _ domain: SkillCluster, _ parent: String, _ stage: GrowthStage, _ evidence: Int, _ date: String, _ position: CGPoint, _ isNew: Bool = false) -> SkillNode {
        SkillNode(id: id, title: title, level: .skill, parentSkillID: parent, cluster: domain, stage: stage, evidenceCount: evidence, lastUpdated: dateValue(date), strength: CGFloat(evidence) / 8, position: position, connections: [parent], isNewToday: isNew)
    }

    private static func subskill(_ id: String, _ title: String, _ domain: SkillCluster, _ parent: String, _ stage: GrowthStage, _ evidence: Int, _ date: String, _ position: CGPoint, _ isNew: Bool = false) -> SkillNode {
        SkillNode(id: id, title: title, level: .subskill, parentSkillID: parent, cluster: domain, stage: stage, evidenceCount: evidence, lastUpdated: dateValue(date), strength: CGFloat(evidence) / 8, position: position, connections: [parent], isNewToday: isNew)
    }

    private static func update(_ skills: inout [SkillNode], _ id: String, stage: GrowthStage, evidence: Int, date: String, isNew: Bool) {
        guard let index = skills.firstIndex(where: { $0.id == id }) else { return }
        skills[index].stage = stage
        skills[index].evidenceCount = evidence
        skills[index].lastUpdated = dateValue(date)
        skills[index].strength = CGFloat(evidence) / 8
        skills[index].isNewToday = isNew
    }

    private static func record(_ id: String, _ skillID: String, _ dateString: String, _ title: String, _ category: GrowthCategory, _ note: String) -> GrowthRecord {
        GrowthRecord(id: id, skillID: skillID, date: dateValue(dateString), title: title, category: category, note: note)
    }

    private static func dateValue(_ dateString: String) -> Date {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter.date(from: dateString) ?? .now
    }
}
