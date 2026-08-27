import SwiftUI

enum MockGrowthData {
    static let initialSkills: [SkillNode] = augustSkillsBeforeToday

    static let augustSkillsBeforeToday: [SkillNode] = [
        domain("domain-product", "Product", .product, .independent, 8, "2026-08-20", CGPoint(x: 0.30, y: 0.28)),
        domain("domain-ai", "AI", .ai, .practice, 6, "2026-08-22", CGPoint(x: 0.68, y: 0.26)),
        domain("domain-design", "Design", .design, .evidence, 9, "2026-08-19", CGPoint(x: 0.30, y: 0.68)),
        domain("domain-engineering", "Engineering", .engineering, .practice, 6, "2026-08-19", CGPoint(x: 0.68, y: 0.68)),

        skill("product-management", "Product Management", .product, "domain-product", .independent, 6, "2026-08-20", CGPoint(x: 0.20, y: 0.38)),
        skill("product-strategy", "Product Strategy", .product, "domain-product", .practice, 4, "2026-07-29", CGPoint(x: 0.18, y: 0.18)),
        skill("experiment-design", "Experiment Design", .product, "domain-product", .learning, 2, "2026-08-21", CGPoint(x: 0.42, y: 0.18)),
        skill("data-analysis", "Data Analysis", .product, "domain-product", .touched, 1, "2026-06-23", CGPoint(x: 0.43, y: 0.39)),

        skill("ai-product-design", "AI Product Design", .ai, "domain-ai", .practice, 5, "2026-08-22", CGPoint(x: 0.57, y: 0.38)),
        skill("llm-basics", "LLM Basics", .ai, "domain-ai", .learning, 3, "2026-07-18", CGPoint(x: 0.81, y: 0.34)),
        skill("llm-evaluation", "LLM Evaluation", .ai, "domain-ai", .learning, 2, "2026-08-22", CGPoint(x: 0.86, y: 0.17)),

        skill("ux-design", "UX Design", .design, "domain-design", .evidence, 7, "2026-08-19", CGPoint(x: 0.19, y: 0.57)),
        skill("visual-prototyping", "Visual Prototyping", .design, "domain-design", .evidence, 6, "2026-08-08", CGPoint(x: 0.43, y: 0.73)),
        skill("figma", "Figma", .design, "domain-design", .independent, 4, "2026-07-25", CGPoint(x: 0.16, y: 0.82)),

        skill("frontend", "Frontend", .engineering, "domain-engineering", .practice, 4, "2026-07-28", CGPoint(x: 0.53, y: 0.80)),
        skill("ios-development", "iOS Development", .engineering, "domain-engineering", .learning, 2, "2026-08-19", CGPoint(x: 0.80, y: 0.79)),
        skill("api", "API", .engineering, "domain-engineering", .learning, 1, "2026-07-03", CGPoint(x: 0.86, y: 0.57)),

        subskill("user-research", "User Research", .product, "product-management", .evidence, 5, "2026-08-19", CGPoint(x: 0.08, y: 0.45)),
        subskill("experimentation", "Experimentation", .product, "experiment-design", .learning, 2, "2026-08-21", CGPoint(x: 0.50, y: 0.09)),
        subskill("prompt-design", "Prompt Design", .ai, "ai-product-design", .practice, 4, "2026-08-22", CGPoint(x: 0.51, y: 0.49)),
        subskill("evaluation", "Evaluation", .ai, "llm-evaluation", .learning, 2, "2026-08-22", CGPoint(x: 0.94, y: 0.08)),
        subskill("react", "React", .engineering, "frontend", .practice, 4, "2026-07-28", CGPoint(x: 0.46, y: 0.91)),
        subskill("swiftui", "SwiftUI", .engineering, "ios-development", .learning, 2, "2026-08-19", CGPoint(x: 0.88, y: 0.89)),
        subskill("prototyping", "Prototyping", .design, "visual-prototyping", .evidence, 6, "2026-08-08", CGPoint(x: 0.53, y: 0.63))
    ]

    static let augustSkillsAfterToday: [SkillNode] = {
        var skills = augustSkillsBeforeToday
        update(&skills, "ios-development", stage: .practice, evidence: 3, date: "2026-08-27", isNew: true)
        update(&skills, "swiftui", stage: .practice, evidence: 3, date: "2026-08-27", isNew: true)
        update(&skills, "prototyping", stage: .evidence, evidence: 7, date: "2026-08-27", isNew: true)
        update(&skills, "domain-engineering", stage: .practice, evidence: 8, date: "2026-08-27", isNew: true)
        skills.append(subskill("navigation", "Navigation", .engineering, "ios-development", .learning, 1, "2026-08-27", CGPoint(x: 0.77, y: 0.93), true))
        skills.append(subskill("state-management", "State Management", .engineering, "ios-development", .learning, 1, "2026-08-27", CGPoint(x: 0.96, y: 0.78), true))
        return skills
    }()

    static let juneSkills: [SkillNode] = [
        domain("domain-product", "Product", .product, .practice, 4, "2026-06-24", CGPoint(x: 0.34, y: 0.30)),
        domain("domain-design", "Design", .design, .practice, 3, "2026-06-18", CGPoint(x: 0.35, y: 0.67)),
        domain("domain-engineering", "Engineering", .engineering, .learning, 3, "2026-06-27", CGPoint(x: 0.67, y: 0.66)),
        domain("domain-ai", "AI", .ai, .touched, 1, "2026-06-28", CGPoint(x: 0.68, y: 0.30)),
        skill("product-management", "Product Management", .product, "domain-product", .practice, 3, "2026-06-24", CGPoint(x: 0.20, y: 0.39)),
        skill("ux-design", "UX Design", .design, "domain-design", .practice, 3, "2026-06-18", CGPoint(x: 0.22, y: 0.58)),
        skill("frontend", "Frontend", .engineering, "domain-engineering", .learning, 2, "2026-06-27", CGPoint(x: 0.55, y: 0.78)),
        subskill("user-research", "User Research", .product, "product-management", .practice, 2, "2026-06-18", CGPoint(x: 0.10, y: 0.46)),
        subskill("react", "React", .engineering, "frontend", .learning, 1, "2026-06-27", CGPoint(x: 0.45, y: 0.88))
    ]

    static let julySkills: [SkillNode] = [
        domain("domain-product", "Product", .product, .independent, 6, "2026-07-29", CGPoint(x: 0.30, y: 0.28)),
        domain("domain-ai", "AI", .ai, .learning, 4, "2026-07-18", CGPoint(x: 0.68, y: 0.26)),
        domain("domain-design", "Design", .design, .evidence, 6, "2026-07-25", CGPoint(x: 0.30, y: 0.68)),
        domain("domain-engineering", "Engineering", .engineering, .practice, 5, "2026-07-28", CGPoint(x: 0.68, y: 0.68)),
        skill("product-management", "Product Management", .product, "domain-product", .independent, 5, "2026-07-29", CGPoint(x: 0.20, y: 0.38)),
        skill("product-strategy", "Product Strategy", .product, "domain-product", .learning, 2, "2026-07-29", CGPoint(x: 0.18, y: 0.18)),
        skill("ai-product-design", "AI Product Design", .ai, "domain-ai", .learning, 2, "2026-07-16", CGPoint(x: 0.57, y: 0.38)),
        skill("llm-basics", "LLM Basics", .ai, "domain-ai", .learning, 2, "2026-07-18", CGPoint(x: 0.81, y: 0.34)),
        skill("ux-design", "UX Design", .design, "domain-design", .evidence, 5, "2026-07-25", CGPoint(x: 0.19, y: 0.57)),
        skill("visual-prototyping", "Visual Prototyping", .design, "domain-design", .practice, 4, "2026-07-20", CGPoint(x: 0.43, y: 0.73)),
        skill("frontend", "Frontend", .engineering, "domain-engineering", .practice, 4, "2026-07-28", CGPoint(x: 0.53, y: 0.80)),
        skill("ios-development", "iOS Development", .engineering, "domain-engineering", .touched, 1, "2026-07-30", CGPoint(x: 0.80, y: 0.79)),
        subskill("user-research", "User Research", .product, "product-management", .evidence, 4, "2026-07-25", CGPoint(x: 0.08, y: 0.45)),
        subskill("prompt-design", "Prompt Design", .ai, "ai-product-design", .learning, 2, "2026-07-18", CGPoint(x: 0.51, y: 0.49)),
        subskill("react", "React", .engineering, "frontend", .practice, 4, "2026-07-28", CGPoint(x: 0.46, y: 0.91)),
        subskill("swiftui", "SwiftUI", .engineering, "ios-development", .touched, 1, "2026-07-30", CGPoint(x: 0.88, y: 0.89))
    ]

    static let extractedSkills: [SkillNode] = [
        subskill("swiftui", "SwiftUI", .engineering, "ios-development", .practice, 3, "2026-08-27", CGPoint(x: 0.88, y: 0.89), true),
        skill("ios-development", "iOS Development", .engineering, "domain-engineering", .practice, 3, "2026-08-27", CGPoint(x: 0.80, y: 0.79), true),
        subskill("prototyping", "Prototyping", .design, "visual-prototyping", .evidence, 7, "2026-08-27", CGPoint(x: 0.53, y: 0.63), true),
        subskill("navigation", "Navigation", .engineering, "ios-development", .learning, 1, "2026-08-27", CGPoint(x: 0.77, y: 0.93), true),
        subskill("state-management", "State Management", .engineering, "ios-development", .learning, 1, "2026-08-27", CGPoint(x: 0.96, y: 0.78), true)
    ]

    static let initialRecords: [GrowthRecord] = [
        record("r1", "swiftui", "2026-06-10", "开始学习 SwiftUI", .learning, "看完基础布局和 View 组合方式。"),
        record("r2", "swiftui", "2026-07-02", "完成第一个页面", .project, "用 SwiftUI 搭出一个静态练习页面。"),
        record("r3", "swiftui", "2026-08-19", "完成 Mimo iOS prototype", .project, "把交互流程做成可点击原型。"),
        record("r4", "ux-design", "2026-06-18", "整理用户访谈问题", .work, "把访谈目标拆成任务、动机和痛点。"),
        record("r5", "ai-product-design", "2026-07-16", "设计 AI 辅助整理流程", .project, "尝试让 AI 做建议，用户保留最终确认权。"),
        record("r6", "prototyping", "2026-08-08", "验证核心 happy path", .project, "减少非必要页面，让老师可以快速理解价值。")
    ]

    static let todayRecords: [GrowthRecord] = [
        record("today-swiftui", "swiftui", "2026-08-27", "开始使用 Navigation / State", .project, "第一次用 SwiftUI 做完了一个 iOS prototype。"),
        record("today-ios", "ios-development", "2026-08-27", "把流程跑进 iPhone Simulator", .project, "用原生 iOS 串起新增、确认和地图更新。"),
        record("today-prototype", "prototyping", "2026-08-27", "完成 1 分钟展示路径", .project, "用 5 个核心页面讲清成长可视化方向。"),
        record("today-state", "state-management", "2026-08-27", "用状态驱动地图变化", .project, "确认后让节点亮起、连线出现。"),
        record("today-navigation", "navigation", "2026-08-27", "串联核心页面跳转", .project, "从记录成长到回看时间变化。")
    ]

    static func pathText(for skill: SkillNode) -> String {
        guard let parentID = skill.parentSkillID, let parent = augustSkillsAfterToday.first(where: { $0.id == parentID }) else {
            return skill.domain.rawValue
        }
        if let grandID = parent.parentSkillID, let grand = augustSkillsAfterToday.first(where: { $0.id == grandID }) {
            return "\(grand.title) → \(parent.title) → \(skill.title)"
        }
        return "\(parent.title) → \(skill.title)"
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
