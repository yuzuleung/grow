import Foundation

private struct ProtectedLegacyFixture: Codable, Equatable {
    var name: String
    var note: String?
}

private struct ProtectedEncodingFailure: Codable {
    init() {}
    init(from decoder: Decoder) throws {}
    func encode(to encoder: Encoder) throws { throw CocoaError(.fileWriteUnknown) }
}

@main
struct Phase1WorldTests {
    static func main() throws {
        enum InjectedFailure: Error { case read, write }
        var injectedValue: Any? = Data("[\"kept\"]".utf8)
        let badRead = ProtectedDefaults.Storage(get: { _ in throw InjectedFailure.read }, set: { _, _ in preconditionFailure("write after read failure") })
        do { try ProtectedDefaults.write(["new"], key: "key", storage: badRead); preconditionFailure("read failure ignored") } catch InjectedFailure.read {}
        let badWrite = ProtectedDefaults.Storage(get: { _ in injectedValue }, set: { _, _ in throw InjectedFailure.write })
        do { try ProtectedDefaults.write(["new"], key: "key", storage: badWrite); preconditionFailure("write failure ignored") } catch InjectedFailure.write {}
        precondition(injectedValue as? Data == Data("[\"kept\"]".utf8))
        let successful = ProtectedDefaults.Storage(get: { _ in injectedValue }, set: { data, _ in injectedValue = data })
        try ProtectedDefaults.write(["retry"], key: "key", storage: successful)
        let retried = try ProtectedDefaults.read([String].self, key: "key", storage: successful)
        precondition(retried == ["retry"])
        let protectedSuite = "grow.protected.tests.\(UUID().uuidString)"
        let protectedDefaults = UserDefaults(suiteName: protectedSuite)!
        defer { protectedDefaults.removePersistentDomain(forName: protectedSuite) }
        let missing = try ProtectedDefaults.read([String].self, key: "chat", defaults: protectedDefaults)
        precondition(missing == nil)
        try ProtectedDefaults.write([String](), key: "chat", defaults: protectedDefaults)
        let protectedEmpty = try ProtectedDefaults.read([String].self, key: "chat", defaults: protectedDefaults)
        precondition(protectedEmpty == [])
        let broken = Data("{broken".utf8)
        protectedDefaults.set(broken, forKey: "chat")
        do { try ProtectedDefaults.write(["new"], key: "chat", defaults: protectedDefaults); preconditionFailure("corrupt data was overwritten") } catch {}
        precondition(protectedDefaults.data(forKey: "chat") == broken)
        let reopened = UserDefaults(suiteName: protectedSuite)!
        do { _ = try ProtectedDefaults.read([String].self, key: "chat", defaults: reopened); preconditionFailure("corruption not detected") } catch {}
        reopened.set("unexpected type", forKey: "chat")
        do { try ProtectedDefaults.write([String](), key: "chat", defaults: reopened); preconditionFailure("wrong type overwritten") } catch {}
        precondition(reopened.string(forKey: "chat") == "unexpected type")
        try ProtectedDefaults.write("Ayumi", key: "profile", defaults: reopened)
        let unchanged = try ProtectedDefaults.read(String.self, key: "profile", defaults: reopened)
        precondition(unchanged == "Ayumi")
        reopened.set(Data("{\"name\":\"あゆみ\"}".utf8), forKey: "legacy")
        let protectedLegacy = try ProtectedDefaults.read(ProtectedLegacyFixture.self, key: "legacy", defaults: reopened)
        precondition(protectedLegacy == ProtectedLegacyFixture(name: "あゆみ", note: nil))
        do { try ProtectedDefaults.write(ProtectedEncodingFailure(), key: "failure", defaults: reopened); preconditionFailure("encoding failure ignored") } catch {}
        precondition(reopened.object(forKey: "failure") == nil)
        let demoKey = DemoStorage.key("grow.profile.v1", scenario: .growingWorld)
        try ProtectedDefaults.write("demo", key: demoKey, defaults: reopened)
        let storedName = try ProtectedDefaults.read(String.self, key: "profile", defaults: reopened)
        precondition(storedName == "Ayumi")
        let feedNow = Date()
        var feedWorld = GrowthWorld()
        let feedDomain = try feedWorld.addDomain(name: "学び", style: .learning, date: feedNow)
        let feedYesterday = Calendar.current.date(byAdding: .day, value: -1, to: feedNow)!
        _ = try feedWorld.confirm(GrowthDraft(domainId: feedDomain, skillName: "React", evidenceText: "秘密の生の入力", occurredAt: feedYesterday), date: feedNow)
        let feedback = GrowthFeedbackFeed.lines(world: feedWorld, now: feedNow)
        precondition(feedback.contains { $0.contains("昨日") && $0.contains("React") })
        precondition(!feedback.contains { $0.localizedCaseInsensitiveContains("energy") }, "Feedback must not expose internal Energy values")
        precondition(feedback.contains { $0.contains("振り返って") })
        precondition(!feedback.contains { $0.contains("秘密の生の入力") })
        precondition(!GrowthFeedbackFeed.lines(world: GrowthWorld(), now: feedNow).contains { $0.contains("達成") })
        let policyToday = Calendar.current.startOfDay(for: Date())
        let laterToday = policyToday.addingTimeInterval(3600)
        precondition(LetterGenerationPolicy.key(scope: "today", domainID: nil, periodStart: policyToday) == LetterGenerationPolicy.key(scope: "today", domainID: "island", periodStart: laterToday), "A day shares one daily letter across inboxes")
        precondition(LetterGenerationPolicy.key(scope: "week", domainID: nil, periodStart: policyToday) != LetterGenerationPolicy.key(scope: "week", domainID: "island", periodStart: policyToday), "Weekly world and island letters have separate scopes")
        precondition(LetterGenerationPolicy.key(scope: "today", domainID: nil, periodStart: policyToday) != LetterGenerationPolicy.key(scope: "today", domainID: nil, periodStart: Calendar.current.date(byAdding: .day, value: 1, to: policyToday)!), "Different days can have separate letters")
        var momentWorld = GrowthWorld()
        let momentIsland = try momentWorld.addDomain(name: "学び", style: .learning)
        let newDraft = GrowthDraft(domainId: momentIsland, experienceTitle: "Reactを試す", skillName: "React", evidenceText: "Reactを試した")
        let beforeNew = momentWorld
        _ = try momentWorld.confirm(newDraft)
        let newMoment = GrowthMoment.make(before: beforeNew, after: momentWorld, evidenceID: newDraft.id)
        precondition(newMoment?.kind == .newSkill && newMoment?.title == "Reactを試す" && newMoment?.island == "学び")
        let existingDraft = GrowthDraft(domainId: momentIsland, experienceTitle: "Reactを復習", skillName: "React", evidenceText: "Reactを復習した")
        let beforeExisting = momentWorld
        _ = try momentWorld.confirm(existingDraft)
        precondition(GrowthMoment.make(before: beforeExisting, after: momentWorld, evidenceID: existingDraft.id)?.kind == .record)
        precondition(GrowthMoment.make(before: momentWorld, after: momentWorld, evidenceID: existingDraft.id) == nil)
        var levelBefore = momentWorld
        levelBefore.evidence.append(GrowthEvidence(id: "energy-setup", skillId: levelBefore.skills[0].id, text: "準備", date: feedNow, energyValue: 50))
        let levelDraft = GrowthDraft(domainId: momentIsland, experienceTitle: "学習", skillName: "React", evidenceText: "学習した")
        var levelAfter = levelBefore
        _ = try levelAfter.confirm(levelDraft)
        let levelMoment = GrowthMoment.make(before: levelBefore, after: levelAfter, evidenceID: levelDraft.id)
        precondition(levelMoment?.kind == .levelUp && levelMoment?.before.level == 1 && levelMoment?.after.level == 2 && levelMoment?.rewards.contains(where: { $0.id == "palm" }) == true)
        let demoIslands: [DemoIslandDefinition] = [
            .init(id: "learning", name: "学び", style: .learning),
            .init(id: "work", name: "仕事", style: .work),
            .init(id: "health", name: "健康", style: .health),
            .init(id: "mind", name: "こころ", style: .nature),
            .init(id: "hobby", name: "趣味", style: .studio),
            .init(id: "creative", name: "創作", style: .creative)
        ]
        for scenario in DemoScenario.allCases {
            let first = try DemoDataSeeder.makeWorld(scenario: scenario, islands: demoIslands, now: feedNow)
            let second = try DemoDataSeeder.makeWorld(scenario: scenario, islands: demoIslands, now: feedNow)
            precondition(first == second && first.domains.count == 6)
            precondition(first.domains.allSatisfy { first.energyState(for: $0.id).level <= 7 })
            precondition(Set(first.evidence.map(\.id)).count == first.evidence.count)
            precondition(Set(first.evidence.map(\.text)).count == first.evidence.count, "Demo descriptions must not repeat")
            precondition(first.evidence.allSatisfy { first.skill(id: $0.skillId) != nil })
            precondition(first.evidence.allSatisfy { $0.durationMinutes == GrowthOrganizeRules.duration(in: $0.text) }, "Recorded duration must agree with the evidence")
            if scenario != .newWorld {
                precondition(first.evidence.contains { Calendar.current.isDateInToday($0.date) })
                precondition(first.evidence.contains { Calendar.current.isDateInYesterday($0.date) })
            }
            if scenario == .newWorld { precondition(first.evidence.isEmpty && first.skills.isEmpty) }
            else { precondition(first.energyState(for: "demo.learning").level == 7) }
            if scenario == .levelUp {
                let state = first.energyState(for: "demo.health")
                precondition(state.level == 4 && IslandEnergyState(lifetimeEnergy: state.lifetimeEnergy + GrowthEvidence.energy(durationMinutes: 30)).level == 5)
            }
            if [.growingWorld, .levelUp, .newSkill, .mimoReflection].contains(scenario) {
                let expectations: [(String, Int, Double)] = [("learning", 7, 0.65), ("work", 5, 0.45), ("health", 4, scenario == .levelUp ? 1 : 0.80), ("mind", 2, 0.35), ("hobby", 6, 0.60), ("creative", 1, 0.20)]
                for (id, level, progress) in expectations {
                    let state = first.energyState(for: "demo.\(id)")
                    precondition(state.level == level && abs(state.progress - progress) <= 0.03, "Demo level and in-level progress must be derived from evidence")
                }
            }
            if scenario == .newSkill { precondition(!first.skills.contains { $0.name.contains("陶芸") }) }
            if scenario == .growingWorld {
                for (island, expected) in [("learning", 0.80), ("work", 0.40), ("health", 0.90), ("mind", 0.20), ("hobby", 0.50)] {
                    let items = first.evidence(for: "demo.\(island)")
                    let fraction = Double(items.filter { $0.durationMinutes != nil }.count) / Double(items.count)
                    precondition(abs(fraction - expected) <= 0.06, "Demo duration coverage must match the intended scenario")
                }
                let skillCounts = first.skills.map { skill in first.evidence.filter { $0.skillId == skill.id } }.filter { !$0.isEmpty }
                precondition(skillCounts.contains { $0.allSatisfy { $0.durationMinutes != nil } })
                precondition(skillCounts.contains { $0.contains { $0.durationMinutes != nil } && $0.contains { $0.durationMinutes == nil } })
                precondition(skillCounts.contains { $0.allSatisfy { $0.durationMinutes == nil } })
            }
        }
        precondition(GrowthDurationText.total([nil, 0, -5]) == nil)
        precondition(GrowthDurationText.total([30, nil, 1080]) == "18時間30分")
        precondition(GrowthDurationText.total([60]) == "1時間")
        precondition(GrowthDurationText.total([15]) == "15分")
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let realStore = GrowthWorldStore(url: DemoStorage.worldURL(root: root, scenario: nil))
        let demoStore = GrowthWorldStore(url: DemoStorage.worldURL(root: root, scenario: .levelUp))
        var realWorld = GrowthWorld()
        _ = try realWorld.addDomain(name: "本物の世界", style: .learning)
        try realStore.save(realWorld)
        var demoWorld = try DemoDataSeeder.makeWorld(scenario: .levelUp, islands: demoIslands, now: feedNow)
        try demoStore.save(demoWorld)
        let running = GrowthDraft(domainId: "demo.health", experienceTitle: "ランニング", skillName: "ランニング", evidenceText: "30分間ランニングをした。", occurredAt: feedNow, durationMinutes: 30)
        _ = try demoWorld.confirm(running, date: feedNow)
        precondition(demoWorld.energyState(for: "demo.health").level == 5)
        try demoStore.save(demoWorld)
        let reloadedReal = try realStore.load()
        let reloadedDemo = try demoStore.load()
        precondition(reloadedReal == realWorld)
        precondition(reloadedDemo == demoWorld)
        precondition(DemoStorage.key("grow.profile.v1", scenario: nil) != DemoStorage.key("grow.profile.v1", scenario: .levelUp))
        precondition(DemoStorage.key("grow.profile.v1", scenario: .newWorld) != DemoStorage.key("grow.profile.v1", scenario: .levelUp))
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
        for index in 0..<6 {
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
        precondition(IslandReward.all.map(\.threshold) == [100, 300, 800, 1400, 2000, 3000, 4000, 5000, 7334, 9667, 12000])
        precondition(IslandReward.unlocked(between: 1399, and: 1400).map(\.id) == ["lounge"])
        precondition(IslandReward.unlocked(between: 1400, and: 1400).isEmpty)
        precondition(IslandReward.unlocked(between: 799, and: 2000).map(\.id) == ["hut", "lounge", "stone-house"])
        precondition(IslandReward.unlocked(between: 12000, and: 100000).isEmpty, "Lv8–10 must not invent rewards")
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 9 * 3600)!
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 3, hour: 10))!
        let yesterday = GrowthOrganizeRules.occurrence(in: "昨日Adobe Illustratorを30分勉強した", relativeTo: now, calendar: calendar)!
        let dayBefore = GrowthOrganizeRules.occurrence(in: "一昨日練習した", relativeTo: now, calendar: calendar)!
        precondition(calendar.component(.day, from: yesterday) == 2 && calendar.component(.day, from: dayBefore) == 1)
        precondition(GrowthOrganizeRules.occurrence(in: "昨日と一昨日", relativeTo: now, calendar: calendar) == nil)
        precondition(GrowthOrganizeRules.duration(in: "30分勉強") == 30)
        precondition(GrowthOrganizeRules.duration(in: "２時間勉強") == 120)
        precondition(GrowthOrganizeRules.duration(in: "勉強した") == nil)
        precondition(GrowthOrganizeRules.duration(in: "1時間半勉強") == 90)
        precondition(GrowthOrganizeRules.duration(in: "一時間半勉強") == 90)
        precondition(GrowthOrganizeRules.duration(in: "1時間30分勉強") == 90)
        precondition(GrowthOrganizeRules.duration(in: "約30分勉強") == 30)
        precondition(GrowthOrganizeRules.duration(in: "30分走り、40分学んだ") == nil)
        precondition(GrowthOrganizeRules.verifiedDuration(modelMinutes: 30, source: "約30分勉強") == 30)
        precondition(GrowthOrganizeRules.verifiedDuration(modelMinutes: 2, source: "2時間調査") == 120, "A model hour count can be safely reconciled with the explicit source unit")
        precondition(GrowthOrganizeRules.verifiedDuration(modelMinutes: 1, source: "1時間半調査") == 90)
        precondition(GrowthOrganizeRules.verifiedDuration(modelMinutes: 45, source: "30分勉強") == nil)
        precondition(GrowthOrganizeRules.verifiedDuration(modelMinutes: 30, source: "勉強した") == nil)
        precondition(GrowthOrganizeRules.candidateIsPlausible(title: "React学習", detail: "Reactを学習した。", skill: "React", source: "Reactを勉強した", modelMinutes: 60, durationSource: "Reactを勉強した"), "Unsupported model-only durations are discarded, not saved")
        precondition(!GrowthOrganizeRules.candidateIsPlausible(title: "Reactを勉強しました", detail: "Reactを学習した。", skill: "React", source: "Reactを勉強しました", modelMinutes: 0, durationSource: "Reactを勉強しました"))
        precondition(GrowthOrganizeRules.needsExactPastDate("先週勉強した", relativeTo: now, calendar: calendar))
        let lastTuesday = GrowthOrganizeRules.occurrence(in: "先週の火曜日に勉強した", relativeTo: now, calendar: calendar)!
        precondition(calendar.component(.weekday, from: lastTuesday) == 3 && calendar.component(.day, from: lastTuesday) == 24)
        precondition(!GrowthOrganizeRules.needsExactPastDate("先週勉強した\n火曜日です", relativeTo: now, calendar: calendar))
        let api = "今日は1時間APIについて学びました"
        precondition(GrowthOrganizeRules.quickGrowthTypes("初めてReactを勉強しました").contains("Learning"))
        precondition(GrowthOrganizeRules.quickGrowthTypes("初めてReactを勉強しました").contains("Challenge"))
        precondition(GrowthOrganizeRules.isClearlySingleAction(api))
        precondition(GrowthOrganizeRules.isClearlySingleAction("今日は2時間楽天ペイオンラインとau PAYネット決済について調査しました"))
        precondition(GrowthOrganizeRules.isClearlySingleAction("今日は30分ランニングしました"))
        precondition(!GrowthOrganizeRules.isClearlySingleAction("今日は30分勉強しました"), "An unspecified study subject must remain eligible for follow-up")
        precondition(!GrowthOrganizeRules.isClearlySingleAction("Reactを勉強して本を読んだ"), "Unsplit multi-action input must not be forced into a single candidate")
        precondition(GrowthOrganizeRules.hasExplicitCompletedAction(api) && !GrowthOrganizeRules.needsActionClarification(api))
        precondition(GrowthOrganizeRules.needsActionClarification("いつかReactを勉強したいです"))
        precondition(GrowthOrganizeRules.declinedPreviousAction("いつかReactを勉強したいです\nまだありません。"))
        precondition(!GrowthOrganizeRules.hasExplicitCompletedAction("いつかReactを勉強したいです"))
        precondition(GrowthOrganizeRules.hasExplicitCompletedAction("今日はReactを勉強しました。明日は走りたいです"))
        precondition(GrowthOrganizeRules.candidateIsPlausible(title: "APIの学習", detail: "APIについて1時間学習した。", skill: "API", source: api, modelMinutes: 60, durationSource: api))
        let illustrator = "昨日Adobe Illustratorを30分勉強しました"
        precondition(GrowthOrganizeRules.candidateIsPlausible(title: "Illustratorの学習", detail: "Adobe Illustratorを30分間学習した。", skill: "Adobe Illustrator", source: illustrator, modelMinutes: 30, durationSource: illustrator))
        let run = "今日は30分ランニングしました"
        precondition(GrowthOrganizeRules.candidateIsPlausible(title: "30分ランニング", detail: "30分ランニングした。", skill: "ランニング", source: run, modelMinutes: 30, durationSource: run))
        precondition(!GrowthOrganizeRules.candidateIsPlausible(title: "30分ランニング", detail: "30分ランニングした。", skill: "30分ランニング", source: run, modelMinutes: 30, durationSource: run))
        precondition(!GrowthOrganizeRules.candidateIsPlausible(title: "APIの学習", detail: "APIを3時間学習した。", skill: "API", source: api, modelMinutes: 180, durationSource: api))
        precondition(!GrowthOrganizeRules.candidateIsPlausible(title: "APIの学習", detail: "APIを40分学習した。", skill: "API", source: api, modelMinutes: 60, durationSource: api))
        precondition(!GrowthOrganizeRules.candidateIsPlausible(title: "APIの学習", detail: "APIを30分学習した。", skill: "API", source: "APIを約30分学習した", modelMinutes: 30, durationSource: "APIを約30分学習した"))
        let payments = "今日は2時間楽天ペイオンラインとau PAYネット決済について調査しました"
        precondition(!GrowthOrganizeRules.candidateIsPlausible(title: "決済サービス比較", detail: "機能や料金を比較した。", skill: "決済", source: payments, modelMinutes: 120, durationSource: payments), "Unstated comparison, features and fees cannot be invented")
        let existing = [GrowthSkill(id: "illustrator", domainId: "creative", name: "Adobe Illustrator"), GrowthSkill(id: "run", domainId: "health", name: "ランニング")]
        precondition(GrowthOrganizeRules.matchingSkill("Illustrator", in: existing)?.id == "illustrator")
        precondition(GrowthOrganizeRules.matchingSkill("ジョギング", in: existing)?.id == "run")
        precondition(GrowthOrganizeRules.matchingSkill("jogging", in: existing)?.id == "run")
        precondition(GrowthOrganizeRules.matchingSkill("React.js", in: [GrowthSkill(id: "react", domainId: "learning", name: "React")])?.id == "react")
        precondition(GrowthOrganizeRules.matchingSkill("陶芸", in: existing) == nil, "Unrelated skills remain new proposals")
        precondition(GrowthOrganizeRules.specificSkill("学習", source: "昨日Adobe Illustratorを30分勉強しました") == "Adobe Illustrator")
        precondition(GrowthOrganizeRules.specificSkill("運動", source: "30分走りました") == "ランニング")
        precondition(GrowthOrganizeRules.specificSkill("学習", source: "ReactとSwiftを勉強しました") == "学習", "Do not guess when more than one skill is present")
        let potteryInput = "初めて陶芸教室で器を作った"
        precondition(GrowthOrganizeRules.candidateIsPlausible(title: "陶芸で器づくり", detail: "陶芸教室で初めて器を作った。", skill: "陶芸", source: potteryInput, modelMinutes: 0, durationSource: potteryInput))
        let filmInput = "今日は初めてフィルムを自分で現像した"
        precondition(GrowthOrganizeRules.candidateIsPlausible(title: "初めてのフィルム現像", detail: "初めてフィルムを自分で現像した。", skill: "フィルム現像", source: filmInput, modelMinutes: 0, durationSource: filmInput))
        precondition(GrowthOrganizeRules.matchingSkill("フィルム現像", in: existing) == nil, "A distinct skill must remain a new proposal")
        precondition(!GrowthOrganizeRules.candidateIsPlausible(title: "5kmランニング", detail: "5km走った。", skill: "ランニング", source: run, modelMinutes: 30, durationSource: run), "Unsupported distances must be rejected")
        precondition(GrowthOrganizeRules.isCurrentSource("Reactを勉強した", input: "今日はReactを勉強した"))
        precondition(!GrowthOrganizeRules.isCurrentSource("昨日は走った", input: "今日はReactを勉強した"), "Historical actions cannot become current evidence")
        precondition(GrowthOrganizeRules.sameCandidateSource("30分走った", skill: "ランニング", "30分走った", skill: "ランニング"))
        precondition(GrowthOrganizeRules.sameCandidateSource("昨日Illustratorを30分勉強", skill: "Illustrator", "Illustratorを30分勉強", skill: "Illustrator"))
        precondition(!GrowthOrganizeRules.sameCandidateSource("30分走った", skill: "ランニング", "Reactを勉強した", skill: "React"))
        let segments = GrowthOrganizeRules.actionSegments(in: "今日は仕事でプレゼンして、帰ってから30分走って、夜Reactを勉強した。少し分かった。")
        precondition(segments.count == 3 && segments[2].contains("少し分かった"), "Independent actions split while context stays attached")
        precondition(GrowthOrganizeRules.actionSegments(in: "30分走った。30分走った").count == 1)
        let longInput = String(repeating: "学習した内容を振り返りました。", count: 100) + "今日は30分走りました。"
        let quickChunks = GrowthOrganizeRules.quickChunks(longInput, limit: 200)!
        precondition(quickChunks.count > 1 && quickChunks.joined() == longInput && quickChunks.allSatisfy { $0.count <= 200 }, "Long input must be split at sentence boundaries without losing content")
        precondition(GrowthOrganizeRules.quickChunks(String(repeating: "あ", count: 901)) == nil, "An indivisible long sentence must not be silently truncated")
        precondition(GrowthOrganizeRules.cleanedTitle("イラスト制作2時間") == "イラスト制作")
        precondition(GrowthOrganizeRules.cleanedTitle("イラスト制作を2時間やりました") == "イラスト制作")
        precondition(GrowthOrganizeRules.cleanedTitle("サービスデザインを学びました") == "サービスデザインの学習")
        let separateActions = GrowthOrganizeRules.quickChunks("今日はランニングをして、サービスデザインを勉強しました。")!
        precondition(separateActions.count == 2 && separateActions[0].contains("ランニング") && separateActions[1].contains("サービスデザイン"))
        let durationActions = GrowthOrganizeRules.quickChunks("今日は30分ランニングをし、サービスデザインを1時間勉強しました。")!
        precondition(durationActions.count == 2 && GrowthOrganizeRules.duration(in: durationActions[0]) == 30 && GrowthOrganizeRules.duration(in: durationActions[1]) == 60)
        precondition(!GrowthOrganizeRules.candidateIsPlausible(title: "ランニング + サービスデザイン", detail: "ランニングをして、サービスデザインを勉強した。", skill: "ランニング", source: "ランニングをして、サービスデザインを勉強した", modelMinutes: 0, durationSource: "ランニングをして、サービスデザインを勉強した"))
        precondition(GrowthOrganizeRules.estimatedTokens("楽天ペイ") > 0 && GrowthOrganizeRules.estimatedTokens("") == 0)
        var candidateWorld = GrowthWorld()
        let candidateIsland = try candidateWorld.addDomain(name: "学び", style: .learning)
        for index in 0..<100 { candidateWorld.skills.append(GrowthSkill(id: "irrelevant-\(index)", domainId: candidateIsland, name: "無関係\(index)")) }
        candidateWorld.skills.append(GrowthSkill(id: "matching-react", domainId: candidateIsland, name: "React"))
        let filteredContext = GrowthOrganizeRules.quickContext(world: candidateWorld, input: "Reactを勉強しました", selectedID: nil)
        precondition(filteredContext.skills.map(\.id) == ["matching-react"] && filteredContext.domains.count == 1, "Only relevant skills are included even with a large world")
        var islandContextWorld = GrowthWorld()
        let preferredIsland = try islandContextWorld.addDomain(name: "学び", style: .learning)
        let otherIsland = try islandContextWorld.addDomain(name: "仕事", style: .work)
        islandContextWorld.skills = [GrowthSkill(id: "other", domainId: otherIsland, name: "React"), GrowthSkill(id: "preferred", domainId: preferredIsland, name: "React")]
        let islandContext = GrowthOrganizeRules.quickContext(world: islandContextWorld, input: "Reactを勉強しました", selectedID: preferredIsland)
        precondition(islandContext.skills.first?.id == "preferred", "The current island's matching Skill takes priority")
        let shortMimo = "今日は30分ランニングしました"
        precondition(!GrowthOrganizeRules.candidateIsPlausible(title: "30分ランニング", detail: shortMimo, skill: "ランニング", source: shortMimo, modelMinutes: 30, durationSource: shortMimo))
        precondition(GrowthOrganizeRules.candidateIsPlausible(title: "30分ランニング", detail: shortMimo, skill: "ランニング", source: shortMimo, modelMinutes: 30, durationSource: shortMimo, allowShortFaithfulDetail: true))
        precondition(!GrowthOrganizeRules.candidateIsPlausible(title: "30分ランニング", detail: "30分ランニングを完了した", skill: "ランニング", source: shortMimo, modelMinutes: 30, durationSource: shortMimo, allowShortFaithfulDetail: true))
        let turns = [("user", "昨日走った"), ("saved", "記録済み"), ("assistant", "今日は？"), ("user", "30分勉強した")]
        let current = GrowthOrganizeRules.currentUserInput(from: turns, isBoundary: { $0.0 == "saved" }, isUser: { $0.0 == "user" }, text: { $0.1 })
        precondition(current == "30分勉強した", "Saved conversation must not contaminate new evidence")
        let summaryTurns = [("user", "昨日走った"), ("saved", "記録済み"), ("assistant", "今日は？"), ("user", "今日は2時間調査しました。"), ("assistant", "何を調べた？"), ("user", "決済フローの違いです。"), ("user", "まとめてください")]
        let summaryInput = GrowthOrganizeRules.currentUserInput(from: summaryTurns, isBoundary: { $0.0 == "saved" }, isUser: { $0.0 == "user" && !AIBehaviorRules.requestsSummary($0.1) }, text: { $0.1 })
        precondition(summaryInput == "今日は2時間調査しました。\n決済フローの違いです。", "A summary keeps related user turns but excludes saved topics, assistant text and summary commands")
        precondition(AIBehaviorRules.requestsSummary("この内容をまとめてください。"))
        precondition(AIBehaviorRules.requestsSummary("まとめてもらえますか？"))
        precondition(AIBehaviorRules.requestsSummary("記録したいです"))
        precondition(!AIBehaviorRules.requestsSummary("記録したいと思っていました"))
        let cleanedReply = AIBehaviorRules.cleanConversation("Mimo: **なるほど。何を学びましたか？** 次は何をしますか？")
        precondition(cleanedReply == "なるほど。何を学びましたか？")
        precondition(AIBehaviorRules.question(in: cleanedReply) == "何を学びましたか？")
        precondition(!MimoConversationRules.mayNeedContinuation("こんにちは！"))
        precondition(MimoConversationRules.mayNeedContinuation(String(repeating: "学習の内容を確認します。", count: 25)))
        precondition(MimoConversationRules.mayNeedContinuation(String(repeating: "学習の内容を確認します", count: 8)))
        let mimoInput = "今日は2時間楽天ペイオンラインとau PAYネット決済について調査しました"
        let mixedReply = "Mimo: **2時間、楽天ペイオンラインとau PAYネット決済について調べたんですね。** どんな違いが見つかりましたか？"
        let mixedResult = MimoConversationRules.validate(mixedReply, latestMessage: mimoInput, recentConversation: [])
        precondition(mixedResult.issue == nil && mixedResult.text?.contains("au PAY") == true && mixedResult.text?.contains("**") == false)
        let ordinary = MimoConversationRules.validate("今日は読書をしたんですね。どの部分が印象に残りましたか？", latestMessage: "本を読みました", recentConversation: [])
        precondition(ordinary.text != nil)
        let technical = MimoConversationRules.validate("ReactのuseEffectとAPIを確認したんですね。依存配列で気づいたことはありますか？", latestMessage: "ReactのuseEffectとAPIを勉強しました", recentConversation: [])
        precondition(technical.text?.contains("useEffect") == true)
        let longReply = String(repeating: "具体的な言葉を確認したんですね。", count: 10) + "何を試したいですか？ その気づきも大切ですね。"
        let longResult = MimoConversationRules.validate(longReply, latestMessage: "試しました", recentConversation: [])
        precondition(longResult.text?.contains("その気づきも大切ですね。") == true, "A long natural reply and text after a question must remain readable")
        let userQuestion = MimoConversationRules.validate("何を学びましたか？", latestMessage: "教えてください", recentConversation: ["本人: そうですね。何を学びましたか？"])
        precondition(userQuestion.text != nil, "A user's question is not a repeated assistant question")
        let priorTurn = ["Mimo: どんな違いが見つかりましたか？", "本人: 手数料を調べました。"]
        let recovered = MimoConversationRules.validate("手数料を調べたんですね。どんな違いが見つかりましたか？", latestMessage: "手数料を調べました", recentConversation: priorTurn)
        precondition(recovered.text != nil && recovered.issue == .repeatedQuestion)
        let duplicate = MimoConversationRules.validate("どんな違いが見つかりましたか？", latestMessage: "手数料を調べました", recentConversation: priorTurn)
        precondition(duplicate.text != nil && duplicate.issue == .repeatedQuestion)
        let multiQuestion = MimoConversationRules.validate("どこを調べましたか？何が分かりましたか？その調査を聞かせてください。", latestMessage: mimoInput, recentConversation: [])
        precondition(multiQuestion.text != nil && multiQuestion.issue == .multipleQuestions)
        let roleMix = MimoConversationRules.validate("こんにちは、Yuzuさん！\\nユーザー: 今日は2時間調査しました\\nMimo: どんな違いがありましたか？", latestMessage: mimoInput, recentConversation: ["本人: こんにちは", "Mimo: こんにちは！"])
        precondition(roleMix.text?.contains("どんな違いがありましたか？") == true && roleMix.text?.contains("ユーザー:") == false)
        precondition(MimoConversationRules.validate("私は2時間調査しました。", latestMessage: mimoInput, recentConversation: []).issue == .roleConfusion)
        precondition(MimoConversationRules.validate("今日は楽天ペイオンラインを調べました。", latestMessage: "私が話したことを覚えている？", recentConversation: ["本人: 今日は楽天ペイオンラインを調べました"]).text?.contains("お話では") == true)
        let recallHistory = ["本人: 今日は楽天ペイを調査しました", "Mimo: 何を調べましたか？", "本人: 明日はAPI仕様を調べたいです"]
        precondition(MimoConversationRules.validate("覚えているよ。", latestMessage: "私が話したことを覚えている？", recentConversation: recallHistory).issue == .incompleteRecall)
        precondition(MimoConversationRules.validate("楽天ペイを調べ、明日はAPIを見たいと話していましたね。", latestMessage: "私が話したことを覚えている？", recentConversation: recallHistory).text != nil)
        precondition(MimoConversationRules.validate(mimoInput, latestMessage: mimoInput, recentConversation: []).issue == .echoedInput)
        let greeting = MimoConversationRules.validate("こんにちは、Yuzuさん！", latestMessage: "こんにちは", recentConversation: ["Mimo: こんにちは！"])
        precondition(greeting.text == "こんにちは、Yuzuさん！", "A user greeting must receive a normal response")
        let repeatedGreeting = MimoConversationRules.validate("こんにちは、Yuzuさん！", latestMessage: mimoInput, recentConversation: ["Mimo: こんにちは！"])
        precondition(repeatedGreeting.text != nil && repeatedGreeting.issue == .repeatedGreeting)
        let pathReply = MimoConversationRules.validate("C:\\Users\\YuzuのAPI設定を調べたんですね。何が分かりましたか？", latestMessage: "C:\\Users\\YuzuのAPI設定を調べました", recentConversation: [])
        precondition(pathReply.text?.contains("C:\\Users\\Yuzu") == true, "Legitimate path backslashes must remain intact")
        precondition(MimoConversationRules.validate("  ", latestMessage: mimoInput, recentConversation: []).issue == .emptyModelOutput)
        precondition(MimoConversationRules.validate("Mimo: **", latestMessage: mimoInput, recentConversation: []).issue == .emptyAfterCleanup)
        precondition(MimoConversationRules.validate("3時間調査したんですね。", latestMessage: mimoInput, recentConversation: []).issue == .unsupportedDuration)
        precondition(MimoConversationRules.validate("両方とも楽天グループが提供する決済サービスです。", latestMessage: mimoInput, recentConversation: []).issue == .unsupportedClaim)
        precondition(MimoConversationRules.validate("明日は15分だけ見直してみますか？", latestMessage: mimoInput, recentConversation: []).text != nil)
        precondition(MimoConversationRules.validate("明日は15分だけ勉強してみるのもいいですね。", latestMessage: mimoInput, recentConversation: []).text != nil)
        precondition(MimoConversationRules.validate("120分調査したんですね。", latestMessage: mimoInput, recentConversation: []).text != nil)
        var datedWorld = GrowthWorld()
        let drawing = try datedWorld.addDomain(name: "創作", style: .creative, date: now)
        let dated = GrowthDraft(domainId: drawing, skillName: "Adobe Illustrator", evidenceText: "Adobe Illustratorを30分間学習した。", occurredAt: yesterday, durationMinutes: 30)
        let savedDated = try datedWorld.confirm(dated, date: now)
        _ = try datedWorld.confirm(dated, date: now)
        precondition(datedWorld.evidence.count == 1 && savedDated.occurredAt == yesterday && savedDated.createdAt == now && savedDated.durationMinutes == 30)
        _ = try datedWorld.confirm(GrowthDraft(domainName: "陶芸", skillName: "ろくろ", evidenceText: "器を作った"), date: now)
        let pottery = datedWorld.domains.first { $0.name == "陶芸" }!
        _ = try datedWorld.confirm(GrowthDraft(domainId: pottery.id, skillName: "釉薬", evidenceText: "釉薬を試した"), date: now)
        precondition(datedWorld.skills.filter { $0.domainId == pottery.id }.count == 2, "A new island and an independent new skill must be preserved")
        let originalEnergy = savedDated.energyValue
        let reused = try datedWorld.confirm(GrowthDraft(domainId: drawing, skillName: "Illustrator", evidenceText: "練習した"), date: now)
        precondition(reused.skillId == savedDated.skillId, "Aliases reuse the existing ID at save time")
        datedWorld.evidence.removeAll { $0.id == reused.id }
        datedWorld.skills.append(GrowthSkill(id: "duplicate", domainId: drawing, name: " adobe illustrator "))
        datedWorld.evidence.append(GrowthEvidence(id: "old", skillId: "duplicate", text: "練習した", date: now, energyValue: 18))
        let preserveStore = GrowthWorldStore(url: directory.appendingPathComponent("preserve.json"))
        try preserveStore.save(datedWorld)
        let preserved = try preserveStore.load()
        precondition(preserved == datedWorld, "Loading must never merge or rewrite historical skills")
        try expectError(.duplicateName) { try datedWorld.confirm(GrowthDraft(domainId: drawing, skillName: "Illustrator", evidenceText: "練習した")) }
        let selectedExisting = try datedWorld.confirm(GrowthDraft(domainId: drawing, skillName: "Adobe Illustrator", skillId: "duplicate", evidenceText: "練習した"))
        precondition(selectedExisting.skillId == "duplicate", "Explicit selection disambiguates duplicate names")
        datedWorld.evidence.removeAll { $0.id == selectedExisting.id }
        precondition(datedWorld.mergeDuplicateSkills())
        precondition(datedWorld.skills.filter { $0.domainId == drawing }.count == 1 && datedWorld.evidence(for: drawing).count == 2 && datedWorld.evidence(for: drawing).allSatisfy { $0.skillId == savedDated.skillId })
        precondition(datedWorld.energyState(for: drawing).lifetimeEnergy == originalEnergy + 18)
        try datedWorld.validate()
        var legacySkills = GrowthWorld()
        let learningDomain = try legacySkills.addDomain(name: "学習", style: .learning)
        legacySkills.skills = [GrowthSkill(id: "old-react", domainId: learningDomain, name: "React学習"), GrowthSkill(id: "react", domainId: learningDomain, name: "React")]
        legacySkills.evidence = [GrowthEvidence(id: "react-record", skillId: "react", text: "Reactを学んだ", date: now)]
        precondition(legacySkills.mergeDuplicateSkills())
        precondition(legacySkills.skills.count == 1 && legacySkills.skills[0].name == "React" && legacySkills.evidence[0].skillId == "old-react")
        let encoded = try JSONEncoder().encode(savedDated)
        let decoded = try JSONDecoder().decode(GrowthEvidence.self, from: encoded)
        precondition(decoded == savedDated)
        var legacy = try JSONSerialization.jsonObject(with: encoded) as! [String: Any]
        legacy.removeValue(forKey: "occurredAt")
        legacy.removeValue(forKey: "createdAt")
        legacy.removeValue(forKey: "durationMinutes")
        let old = try JSONDecoder().decode(GrowthEvidence.self, from: JSONSerialization.data(withJSONObject: legacy))
        precondition(old.createdAt == old.date && old.durationMinutes == nil)

        var reviewWorld = GrowthWorld()
        let oldDate = calendar.date(byAdding: .day, value: -3, to: now)!
        let island = try reviewWorld.addDomain(name: "学び", style: .learning, date: oldDate)
        reviewWorld.skills = [GrowthSkill(id: "review-skill", domainId: island, name: "React")]
        reviewWorld.evidence = [
            GrowthEvidence(id: "before", skillId: "review-skill", title: "練習", text: "練習した", date: oldDate, createdAt: oldDate, durationMinutes: 10, energyValue: 90),
            GrowthEvidence(id: "backfilled", skillId: "review-skill", title: "学習", text: "30分学習した", date: yesterday, createdAt: now, durationMinutes: 30, energyValue: 20)
        ]
        let todayStart = calendar.startOfDay(for: now)
        let todayFacts = reviewWorld.reflectionFacts(from: todayStart, to: now, knownAt: now, calendar: calendar)
        precondition(todayFacts.totalEvidenceCount == 0 && todayFacts.trail.isEmpty, "A backfilled action must not become a new action today")
        precondition(todayFacts.domainChanges.first?.levelBefore == 1 && todayFacts.domainChanges.first?.levelAfter == 2)
        precondition(todayFacts.levelUps.first?.before == 1 && todayFacts.levelUps.first?.after == 2 && todayFacts.levelUps.first?.date == now)
        let pastFacts = reviewWorld.reflectionFacts(from: calendar.startOfDay(for: yesterday), to: todayStart.addingTimeInterval(-1), knownAt: now, calendar: calendar)
        precondition(pastFacts.totalEvidenceCount == 1 && pastFacts.levelUps.isEmpty && pastFacts.domainChanges.first?.levelAfter == 1, "A backfilled action appears on its action date without changing the earlier level")
        let archivedFacts = reviewWorld.reflectionFacts(from: calendar.startOfDay(for: yesterday), to: todayStart.addingTimeInterval(-1), knownAt: todayStart, calendar: calendar)
        precondition(archivedFacts.totalEvidenceCount == 0, "An archived letter must not include records created after it was written")
        let combined = reviewWorld.reflectionFacts(from: calendar.startOfDay(for: yesterday), to: now, knownAt: now, calendar: calendar)
        precondition(combined.totalEvidenceCount == 1 && combined.recordedMinutes == 30 && combined.trail.map(\.id) == ["backfilled"])
        precondition(combined.activeDomains == ["学び"] && combined.milestones.count == 1)
        precondition(IslandEnergyState(lifetimeEnergy: 90).islandImageName == "island_lv1" && IslandEnergyState(lifetimeEnergy: 110).islandImageName == "island_lv2")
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
