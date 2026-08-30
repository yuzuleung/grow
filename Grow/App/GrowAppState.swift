import SwiftUI

final class GrowAppState: ObservableObject {
    @Published var skills: [SkillNode] = MockGrowthData.initialSkills
    @Published var records: [GrowthRecord] = MockGrowthData.initialRecords
    @Published var selectedExtractionIDs: Set<String> = Set(MockGrowthData.extractedSkills.map(\.id))
    @Published var didApplyTodayGrowth = false

    var extractedSkills: [SkillNode] {
        MockGrowthData.extractedSkills
    }

    var visibleMapSkills: [SkillNode] {
        skills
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
    }

    func skill(for id: String) -> SkillNode? {
        skills.first { $0.id == id }
    }

    func records(for skillID: String) -> [GrowthRecord] {
        records
            .filter { $0.skillID == skillID }
            .sorted { $0.date < $1.date }
    }
}
