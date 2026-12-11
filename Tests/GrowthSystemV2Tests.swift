import Foundation

@main struct GrowthSystemV2Tests {
    static func main() throws {
        precondition(GrowthEvidence.energy(durationMinutes: nil) == 18)
        precondition(GrowthEvidence.energy(durationMinutes: 0) == 18)
        precondition(GrowthEvidence.energy(durationMinutes: 30) == 30)
        precondition(GrowthEvidence.energy(durationMinutes: 60) == 37)
        precondition(GrowthEvidence.energy(durationMinutes: 90) == 42)
        let thresholds = [0,100,300,800,2000,5000,12000,25000,50000,100000]
        precondition(IslandEnergyState.levelThresholds == thresholds)
        for (i, value) in thresholds.enumerated() {
            precondition(IslandEnergyState(lifetimeEnergy: value).level == i + 1)
            if i > 0 { precondition(IslandEnergyState(lifetimeEnergy: value - 1).level == i) }
        }
        precondition(IslandEnergyState(lifetimeEnergy: 500000).level == 10)
        precondition(IslandEnergyState(lifetimeEnergy: 500000).nextLevelThreshold == nil)
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let suite = "grow.tests.migration.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var original = GrowthWorld()
        let domain = try original.addDomain(name: "学び", style: .learning)
        let draft = GrowthDraft(id: "stable-id", domainId: domain, skillName: "学習", evidenceText: "学んだ", durationMinutes: 30)
        _ = try original.confirm(draft)
        original.evidence[0].energyValue = 26
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(original)) as! [String: Any]
        json.removeValue(forKey: "energySchemaVersion")
        json.removeValue(forKey: "historicalLevels")
        json.removeValue(forKey: "rewardFloors")
        let data = try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
        let url = root.appendingPathComponent("legacy.json")
        try data.write(to: url)
        defaults.set(1300, forKey: "grow.island.rewardHighWater.v1.\(domain)")
        let store = GrowthWorldStore(url: url, defaults: defaults)
        let migrated = try store.load()
        precondition(migrated.energySchemaVersion == 2 && migrated.suppressCelebrationsBefore != nil && migrated.evidence[0].energyValue == 30)
        precondition(migrated.evidence[0].id == "stable-id" && migrated.evidence[0].skillId == original.evidence[0].skillId)
        precondition(migrated.historicalLevels?[domain] == 5 && (migrated.rewardFloors?[domain] ?? 0) >= 2000)
        precondition(defaults.integer(forKey: "grow.island.rewardHighWater.v1.\(domain)") == 1300)
        precondition(FileManager.default.fileExists(atPath: url.appendingPathExtension("pre-energy-v2.backup").path))
        let secondLoad = try store.load()
        precondition(secondLoad == migrated)
        var edited = migrated
        let item = edited.evidence[0]
        try edited.updateEvidence(id: item.id, skillId: item.skillId, title: "編集", text: item.text, date: item.date, durationMinutes: 60, photoCount: 2)
        precondition(edited.evidence[0].energyValue == 37)
        try edited.updateEvidence(id: item.id, skillId: item.skillId, title: "変更", text: item.text, date: item.date, durationMinutes: 60, photoCount: 0)
        precondition(edited.evidence[0].energyValue == 37)
        edited.deleteEvidence(id: item.id)
        precondition(edited.evidence.isEmpty && edited.historicalLevels?[domain] == 5)
        let newDomain = try edited.addDomain(name: "健康", style: .health)
        let otherDraft = GrowthDraft(id: "other", domainId: newDomain, skillName: "走る", evidenceText: "走った", photoCount: 3, durationMinutes: 30)
        _ = try edited.confirm(otherDraft)
        precondition(edited.evidence.first(where: { $0.id == "other" })?.energyValue == 30)
        let moved = edited.evidence.first(where: { $0.id == "other" })!
        try edited.updateEvidence(id: moved.id, skillId: item.skillId, title: moved.title, text: moved.text, date: moved.date, durationMinutes: 30, photoCount: 1)
        precondition(edited.energyState(for: newDomain).lifetimeEnergy == 0 && edited.energyState(for: domain).lifetimeEnergy == 30)
        var beforeRegain = migrated
        beforeRegain.evidence[0].energyValue = 90
        let regain = GrowthDraft(id: "regain", domainId: domain, skillName: "学習", evidenceText: "続けた")
        var afterRegain = beforeRegain
        _ = try afterRegain.confirm(regain)
        let moment = GrowthMoment.make(before: beforeRegain, after: afterRegain, evidenceID: regain.id)
        precondition(moment?.after.level == 2 && moment?.kind == .record && moment?.rewards.isEmpty == true)
        let demoURL = root.appendingPathComponent("demo.json")
        try data.write(to: demoURL)
        defaults.set(300, forKey: DemoStorage.key("grow.island.rewardHighWater.v1.\(domain)", scenario: .levelUp))
        let demoMigrated = try GrowthWorldStore(url: demoURL, scenario: .levelUp, defaults: defaults).load()
        precondition(demoMigrated.historicalLevels?[domain] == 3)
        precondition(defaults.integer(forKey: "grow.island.rewardHighWater.v1.\(domain)") == 1300)
        let retryURL = root.appendingPathComponent("retry.json")
        try data.write(to: retryURL)
        let failingStore = GrowthWorldStore(url: retryURL, defaults: defaults, atomicWrite: { payload, destination in
            if destination == retryURL { throw CocoaError(.fileWriteNoPermission) }
            try payload.write(to: destination, options: .atomic)
        })
        do { _ = try failingStore.load(); preconditionFailure("world write must fail") } catch { }
        let retrySource = try Data(contentsOf: retryURL)
        precondition(retrySource == data)
        precondition(FileManager.default.fileExists(atPath: retryURL.appendingPathExtension("pre-energy-v2.backup").path))
        defaults.set(0, forKey: "grow.island.rewardHighWater.v1.\(domain)")
        let recovered = try GrowthWorldStore(url: retryURL, defaults: defaults).load()
        precondition(recovered.historicalLevels?[domain] == 5 && (recovered.rewardFloors?[domain] ?? 0) >= 2000)
        var beforeUnlock = GrowthWorld()
        let newIsland = try beforeUnlock.addDomain(name: "創作", style: .creative)
        let baseDraft = GrowthDraft(id: "base", domainId: newIsland, skillName: "制作", evidenceText: "続けた")
        _ = try beforeUnlock.confirm(baseDraft)
        beforeUnlock.evidence[0].energyValue = 790
        beforeUnlock.historicalLevels = [newIsland: 3]
        beforeUnlock.rewardFloors = [newIsland: 790]
        let unlockDraft = GrowthDraft(id: "unlock", domainId: newIsland, skillName: "制作", evidenceText: "制作した")
        var afterUnlock = beforeUnlock
        _ = try afterUnlock.confirm(unlockDraft)
        let unlockMoment = GrowthMoment.make(before: beforeUnlock, after: afterUnlock, evidenceID: unlockDraft.id)
        precondition(unlockMoment?.kind == .levelUp && unlockMoment?.rewards.map(\.id) == ["hut"])
        let badURL = root.appendingPathComponent("blocked.json")
        try data.write(to: badURL)
        try FileManager.default.createDirectory(at: badURL.appendingPathExtension("pre-energy-v2.backup"), withIntermediateDirectories: true)
        do { _ = try GrowthWorldStore(url: badURL, defaults: defaults).load(); preconditionFailure("failure must protect source") } catch { }
        let untouched = try Data(contentsOf: badURL)
        precondition(untouched == data)
        print("PASS: v2 formula, boundaries, migration, history, idempotence and failure protection")
    }
}
