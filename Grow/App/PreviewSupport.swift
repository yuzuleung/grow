import Foundation

/// Deterministic, local-only sample data for every SwiftUI Canvas preview.
/// It is deliberately separate from `GrowAppState()` so previews cannot load
/// or mutate an installed app's saved world.
extension GrowthWorld {
    static var canvas: GrowthWorld {
        let now = Date()
        let photography = GrowthDomain(
            id: "preview-photography",
            name: "写真",
            islandStyle: .studio,
            createdAt: now.addingTimeInterval(-60 * 60 * 24 * 48),
            order: 0
        )
        let health = GrowthDomain(
            id: "preview-health",
            name: "健康",
            islandStyle: .health,
            createdAt: now.addingTimeInterval(-60 * 60 * 24 * 42),
            order: 1
        )
        let learning = GrowthDomain(
            id: "preview-learning",
            name: "学び",
            islandStyle: .learning,
            createdAt: now.addingTimeInterval(-60 * 60 * 24 * 35),
            order: 2
        )
        let work = GrowthDomain(
            id: "preview-work",
            name: "仕事",
            islandStyle: .work,
            createdAt: now.addingTimeInterval(-60 * 60 * 24 * 27),
            order: 3
        )

        let nightPhoto = GrowthSkill(id: "preview-night-photo", domainId: photography.id, name: "夜景撮影", parentSkillId: nil)
        let lightStudy = GrowthSkill(id: "preview-light-study", domainId: photography.id, name: "光を観察する", parentSkillId: nil)
        let running = GrowthSkill(id: "preview-running", domainId: health.id, name: "ランニング", parentSkillId: nil)
        let sleep = GrowthSkill(id: "preview-sleep", domainId: health.id, name: "睡眠を整える", parentSkillId: nil)
        let swift = GrowthSkill(id: "preview-swift", domainId: learning.id, name: "SwiftUI", parentSkillId: nil)
        let planning = GrowthSkill(id: "preview-planning", domainId: work.id, name: "企画を整理する", parentSkillId: nil)

        func day(_ daysAgo: Int, hour: Int = 18) -> Date {
            let calendar = Calendar.current
            let start = calendar.startOfDay(for: now)
            return calendar.date(byAdding: .hour, value: hour, to: calendar.date(byAdding: .day, value: -daysAgo, to: start) ?? start) ?? now
        }

        let evidence = [
            GrowthEvidence(id: "preview-evidence-1", skillId: nightPhoto.id, text: "夕方の光で、同じ景色を露出を変えながら撮ってみた。", date: day(0), photoCount: 1, energyValue: 26),
            GrowthEvidence(id: "preview-evidence-2", skillId: running.id, text: "川沿いをゆっくり30分走った。呼吸のリズムが前より落ち着いた。", date: day(1), energyValue: 24),
            GrowthEvidence(id: "preview-evidence-3", skillId: lightStudy.id, text: "朝の窓辺で、影の長さと色の違いをメモした。", date: day(3), photoCount: 1, energyValue: 25),
            GrowthEvidence(id: "preview-evidence-4", skillId: swift.id, text: "SwiftUIのStateとBindingの使い分けを小さな画面で試した。", date: day(5), energyValue: 26),
            GrowthEvidence(id: "preview-evidence-5", skillId: running.id, text: "走る前にストレッチをして、最後まで同じペースを保てた。", date: day(7), energyValue: 25),
            GrowthEvidence(id: "preview-evidence-6", skillId: sleep.id, text: "就寝前に画面を見る時間を短くして、早めに眠れた。", date: day(10), energyValue: 23),
            GrowthEvidence(id: "preview-evidence-7", skillId: planning.id, text: "会議の前に目的と決めたいことを3つに整理した。", date: day(13), energyValue: 26),
            GrowthEvidence(id: "preview-evidence-8", skillId: nightPhoto.id, text: "夜の駅前で、光源の位置を変えながら撮影した。", date: day(17), photoCount: 1, energyValue: 24),
            GrowthEvidence(id: "preview-evidence-9", skillId: running.id, text: "雨の合間に短いコースを走った。", date: day(21), energyValue: 24)
        ]

        return GrowthWorld(
            domains: [photography, health, learning, work],
            skills: [nightPhoto, lightStudy, running, sleep, swift, planning],
            evidence: evidence
        )
    }
}

extension GrowProfile {
    static var canvas: GrowProfile {
        var profile = GrowProfile()
        profile.name = "Yuzu"
        profile.nickname = "Yuzu"
        profile.purposes = [.noticeGrowth, .preserveLearning, .growHobbies]
        profile.createdAt = Date().addingTimeInterval(-60 * 60 * 24 * 74)
        profile.bio = "小さな気づきを、世界に残しています。"
        profile.interests = "写真、ランニング、読書"
        profile.occupation = "デザイナー"
        profile.aiOutputLanguage = .automatic
        return profile
    }
}
