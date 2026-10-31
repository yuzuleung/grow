import Foundation

@main
struct Phase1WorldTests {
    static func main() throws {
        var world = GrowthWorld()
        let photo = try world.addDomain(name: "写真", style: .studio)
        try expectError(.duplicateName) { try world.addDomain(name: " 写真 ", style: .generic) }
        try expectError(.emptyName) { try world.addDomain(name: "  ", style: .generic) }
        let draft = GrowthDraft(domainId: photo, domainName: "写真", islandStyle: .studio, skillName: "夜景撮影", evidenceText: "夜景撮影でライティングを練習した")
        let first = try world.confirm(draft)
        _ = try world.confirm(draft)
        precondition(world.evidence.count == 1, "Double confirmation must not duplicate evidence")
        _ = try world.confirm(GrowthDraft(domainId: photo, skillName: "夜景撮影", evidenceText: "雨の日に光の反射を撮影した"))
        precondition(world.skills.count == 1, "Matching skills in an island must be reused")
        try world.updateDomain(id: photo, name: "撮影", style: .creative)
        precondition(world.evidence(for: photo).count == 2 && world.skill(id: first.skillId)?.domainId == photo)
        precondition(world.domain(id: photo)?.name == "撮影")
        let health = try world.addDomain(name: "健康", style: .health)
        _ = try world.confirm(GrowthDraft(domainId: health, skillName: "夜景撮影", evidenceText: "散歩中に撮影した"))
        precondition(world.skills.count == 2, "Same names in different islands remain separate")
        for index in 2..<8 { try world.addDomain(name: "Island \(index)", style: .generic) }
        let full = world
        try expectError(.islandLimit) { try world.addDomain(name: "Ninth", style: .home) }
        try expectError(.islandLimit) {
            try world.confirm(GrowthDraft(domainName: "New", skillName: "Cooking", evidenceText: "Made soup"))
        }
        precondition(world == full, "Failed confirmation must be atomic")
        _ = try world.confirm(GrowthDraft(domainName: "撮影", skillName: "構図", evidenceText: "余白を試した"))
        precondition(world.domains.count == 8, "Existing island names work at the limit")
        let beforeInvalid = world
        try expectError(.emptyEvidence) {
            try world.confirm(GrowthDraft(domainId: photo, skillName: "Test", evidenceText: " "))
        }
        try expectError(.missingDomain) {
            try world.confirm(GrowthDraft(domainId: "missing", skillName: "Test", evidenceText: "Experience"))
        }
        precondition(world == beforeInvalid)
        world.deleteDomain(id: photo)
        precondition(world.evidence(for: photo).isEmpty)
        precondition(!world.skills.contains { $0.domainId == photo })
        precondition(world.evidence(for: health).count == 1, "Deletion must not touch other islands")
        try world.addDomain(name: "Replacement", style: .nature)
        try world.validate()

        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = GrowthWorldStore(url: directory.appendingPathComponent("world.json"))
        let empty = try store.load()
        precondition(empty == GrowthWorld())
        try store.save(world)
        let restored = try store.load()
        precondition(restored == world, "All records, names and template choices must survive relaunch")
        try Data("invalid".utf8).write(to: store.url)
        do {
            _ = try store.load()
            preconditionFailure("Corrupt storage must not silently become an empty world")
        } catch {}

        var invalid = GrowthWorld()
        invalid.evidence.append(GrowthEvidence(id: "orphan", skillId: "missing", text: "test", date: .now))
        try expectError(.invalidData) { try invalid.validate() }
        precondition(IslandStyle.suggested(for: "写真") == .studio)
        precondition(IslandStyle.suggested(for: "料理") == .home)
        precondition(IslandStyle.suggested(for: "Unusual hobby") == .generic)

        var energyWorld = GrowthWorld()
        let learning = try energyWorld.addDomain(name: "学習", style: .learning)
        for index in 0..<4 {
            _ = try energyWorld.confirm(GrowthDraft(
                domainId: learning,
                skillName: "実践",
                evidenceText: "試したこと \(index)"
            ))
        }
        let energy = energyWorld.energyState(for: learning)
        precondition(energy.completedCycles == 1, "Energy must roll into a new cycle after an unlock")
        precondition(energy.currentEnergy < IslandEnergyState.cycleCapacity, "Visible Energy must stay inside one cycle")
        precondition(energy.unlockedDecorations == [.flower], "The first completed cycle unlocks a flower")
        precondition(energyWorld.growthSpots(for: learning).first?.stage == .blooming, "Evidence enriches an existing Growth Spot")
        print("PASS: world integrity, persistence, energy cycles, unlocks, and Growth Spot stages")
    }

    static func expectError<T>(_ expected: WorldError, _ action: () throws -> T) throws {
        do {
            _ = try action()
            preconditionFailure("Expected \(expected)")
        } catch let error as WorldError {
            precondition(error == expected, "Expected \(expected), got \(error)")
        }
    }
}
