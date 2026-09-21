import SwiftUI

final class GrowAppState: ObservableObject {
    private let dailyPromptSeenDateKey = "grow.dailyPromptSeenDate"

    @Published var selectedTab: GrowTab = .home
    @Published var skills: [SkillNode] = MockGrowthData.initialSkills
    @Published var records: [GrowthRecord] = MockGrowthData.initialRecords
    @Published var selectedExtractionIDs: Set<String> = Set(MockGrowthData.extractedSkills.map(\.id))
    @Published var didApplyTodayGrowth = false
    @Published var world: GrowthWorld = MockGrowthData.initialWorld
    @Published var focusDomainIDs: Set<String> = ["domain-photography", "domain-health", "domain-projects"]

    var extractedSkills: [SkillNode] {
        MockGrowthData.extractedSkills
    }

    var aiStructure: MockAIStructure {
        MockGrowthData.mockAIStructure
    }

    var visibleMapSkills: [SkillNode] {
        skills
    }

    var recommendedRecordDirections: [RecordDirectionSuggestion] {
        let priority = ["domain-photography", "domain-projects", "domain-health", "domain-mind"]
        let focused = focusDomainIDs
            .sorted { lhs, rhs in
                (priority.firstIndex(of: lhs) ?? priority.count) < (priority.firstIndex(of: rhs) ?? priority.count)
            }
            .compactMap(Self.recordDirectionSuggestion)
        let fallback = priority.compactMap(Self.recordDirectionSuggestion)
        return Array((focused + fallback).uniquedByID().prefix(4))
    }

    var shouldShowDailyOpenPrompt: Bool {
        UserDefaults.standard.string(forKey: dailyPromptSeenDateKey) != Self.todayKey
    }

    func markDailyOpenPromptSeen() {
        UserDefaults.standard.set(Self.todayKey, forKey: dailyPromptSeenDateKey)
    }

    func toggleExtraction(_ id: String) {
        if selectedExtractionIDs.contains(id) {
            selectedExtractionIDs.remove(id)
        } else {
            selectedExtractionIDs.insert(id)
        }
    }

    func addCustomSkill(named name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let id = trimmed.lowercased().replacingOccurrences(of: " ", with: "-")
        guard !skills.contains(where: { $0.id == id }) else { return }

        let custom = SkillNode(
            id: id,
            title: trimmed,
            level: .subskill,
            parentSkillID: "ai-product-design",
            cluster: .ai,
            stage: .learning,
            evidenceCount: 1,
            lastUpdated: .now,
            strength: 0.38,
            position: CGPoint(x: 0.58, y: 0.49),
            connections: ["ai-product-design"],
            isUserDefined: true,
            isNewToday: true
        )
        skills.append(custom)
        selectedExtractionIDs.insert(id)
    }

    func applyTodayGrowth() {
        didApplyTodayGrowth = true

        for updated in MockGrowthData.augustSkillsAfterToday {
            guard selectedExtractionIDs.contains(updated.id) || updated.isNewToday else { continue }
            if let index = skills.firstIndex(where: { $0.id == updated.id }) {
                skills[index].stage = updated.stage
                skills[index].evidenceCount = updated.evidenceCount
                skills[index].lastUpdated = updated.lastUpdated
                skills[index].strength = updated.strength
                skills[index].isNewToday = updated.isNewToday || selectedExtractionIDs.contains(updated.id)
            } else if selectedExtractionIDs.contains(updated.id) {
                skills.append(updated)
            }
        }

        let todayRecords = MockGrowthData.todayRecords.filter { record in
            selectedExtractionIDs.contains(record.skillID)
        }
        for record in todayRecords where !records.contains(where: { $0.id == record.id }) {
            records.append(record)
        }

        appendIfMissing(
            SkillNode(id: "backend-development", title: "skill.backendDevelopment", level: .skill, parentSkillID: "domain-projects", cluster: .projects, stage: .learning, evidenceCount: 2, lastUpdated: .now, strength: 0.32, position: CGPoint(x: 0.30, y: 0.68), connections: ["domain-projects"], isNewToday: true)
        )
        appendIfMissing(
            SkillNode(id: "spring-boot", title: "skill.springBoot", level: .subskill, parentSkillID: "backend-development", cluster: .projects, stage: .touched, evidenceCount: 1, lastUpdated: .now, strength: 0.20, position: CGPoint(x: 0.36, y: 0.62), connections: ["backend-development"], isNewToday: true)
        )
        appendIfMissing(
            SkillNode(id: "api-design", title: "skill.apiDesign", level: .subskill, parentSkillID: "backend-development", cluster: .projects, stage: .learning, evidenceCount: 2, lastUpdated: .now, strength: 0.28, position: CGPoint(x: 0.26, y: 0.60), connections: ["backend-development"], isNewToday: true)
        )

        world = MockGrowthData.updatedWorld
    }

    private func appendIfMissing(_ skill: SkillNode) {
        if !skills.contains(where: { $0.id == skill.id }) {
            skills.append(skill)
        }
    }

    func skill(for id: String) -> SkillNode? {
        skills.first { $0.id == id }
    }

    func worldDomain(for id: String) -> GrowthDomain? {
        world.domain(id: id)
    }

    func worldSkill(for id: String) -> GrowthSkill? {
        world.skill(id: id)
    }

    func domainSkills(for domainID: String) -> [SkillNode] {
        skills
            .filter { $0.parentSkillID == domainID || ($0.level == .skill && $0.cluster.id == worldDomain(for: domainID)?.id) }
            .sorted { $0.evidenceCount > $1.evidenceCount }
    }

    func records(for skillID: String) -> [GrowthRecord] {
        records
            .filter { $0.skillID == skillID }
            .sorted { $0.date < $1.date }
    }

    func records(forDomainID domainID: String) -> [GrowthRecord] {
        let skillIDs = Set(world.domain(id: domainID)?.skills.map(\.id) ?? [])
            .union(world.domain(id: domainID)?.skills.flatMap { $0.subskills.map(\.id) } ?? [])
        return records
            .filter { skillIDs.contains($0.skillID) }
            .sorted { $0.date > $1.date }
    }

    private static var todayKey: String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }

    private static func recordDirectionSuggestion(for domainID: String) -> RecordDirectionSuggestion? {
        switch domainID {
        case "domain-projects":
            return RecordDirectionSuggestion(id: domainID, title: "仕事", icon: "briefcase")
        case "domain-photography":
            return RecordDirectionSuggestion(id: domainID, title: "写真", icon: "camera")
        case "domain-health":
            return RecordDirectionSuggestion(id: domainID, title: "健康", icon: "figure.run")
        case "domain-mind":
            return RecordDirectionSuggestion(id: domainID, title: "学習", icon: "book.closed")
        default:
            return nil
        }
    }
}

struct RecordDirectionSuggestion: Identifiable, Hashable {
    let id: String
    let title: String
    let icon: String
}

private extension Array where Element == RecordDirectionSuggestion {
    func uniquedByID() -> [RecordDirectionSuggestion] {
        var seen = Set<String>()
        return filter { seen.insert($0.id).inserted }
    }
}
