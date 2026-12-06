import Foundation
import CoreGraphics

@main
struct ConstellationLayoutTests {
    static func main() throws {
        var world = GrowthWorld()
        let learning = try world.addDomain(name: "学び", style: .learning)
        let health = try world.addDomain(name: "健康", style: .health)
        precondition(ConstellationLayout.sector(for: world.domain(id: learning)!) == 0)
        precondition(ConstellationLayout.sector(for: world.domain(id: health)!) == 2)
        precondition(ConstellationLayout.groups(in: world).isEmpty, "Empty worlds have no fabricated stars")
        world.skills = [GrowthSkill(id: "parent", domainId: learning, name: "デザイン"),
                        GrowthSkill(id: "child", domainId: learning, name: "調査", parentSkillId: "parent")]
        world.evidence = [GrowthEvidence(id: "one", skillId: "parent", text: "学んだ", date: .now, energyValue: 98),
                          GrowthEvidence(id: "two", skillId: "child", text: "試した", date: .now, energyValue: 18)]
        let initial = ConstellationLayout.groups(in: world)
        precondition(initial.count == 2 && initial.first { $0.id == "child" }?.parentSkillID == "parent")
        precondition(initial.flatMap(\.stars).contains { $0.isMilestone })
        let before = Dictionary(uniqueKeysWithValues: initial.flatMap { group in group.stars.map { ("\(group.id).\($0.bucket)", $0.position) } })
        world.evidence.append(GrowthEvidence(id: "new", skillId: "parent", text: "続けた", date: .now))
        let updated = ConstellationLayout.groups(in: world)
        for group in updated {
            for star in group.stars {
                if let old = before["\(group.id).\(star.bucket)"] { precondition(old == star.position) }
            }
        }
        let reordered = GrowthWorld(domains: Array(world.domains.reversed()), skills: Array(world.skills.reversed()), evidence: Array(world.evidence.reversed()))
        precondition(ConstellationLayout.groups(in: reordered) == updated, "Layout must not depend on collection order")
        precondition(updated.flatMap(\.stars).flatMap(\.evidenceIDs).count == world.evidence.count)
        precondition(updated.allSatisfy { $0.stars.count <= ConstellationLayout.bucketCount })
        let islands: [DemoIslandDefinition] = [
            .init(id: "learning", name: "学び", style: .learning), .init(id: "work", name: "仕事", style: .work),
            .init(id: "health", name: "健康", style: .health), .init(id: "mind", name: "こころ", style: .nature),
            .init(id: "hobby", name: "趣味", style: .studio), .init(id: "creative", name: "創作", style: .creative)
        ]
        for scenario in DemoScenario.allCases {
            let demo = try DemoDataSeeder.makeWorld(scenario: scenario, islands: islands)
            let groups = ConstellationLayout.groups(in: demo)
            let restored = try JSONDecoder().decode(GrowthWorld.self, from: JSONEncoder().encode(demo))
            precondition(ConstellationLayout.groups(in: restored) == groups, "Restarting must preserve star geometry")
            precondition(groups.flatMap(\.stars).flatMap(\.evidenceIDs).count == demo.evidence.count)
            let visibleStarCount = groups.flatMap(\.stars).reduce(0) { $0 + 1 + $1.evidenceIDs.dropFirst().count }
            precondition(visibleStarCount == demo.evidence.count, "Each real evidence record has one homepage star")
            precondition(groups.allSatisfy { $0.stars.count <= ConstellationLayout.bucketCount })
            for group in groups {
                let outline = group.stars.filter(\.isStructural)
                precondition(outline.count <= 3, "Only a subset of real stars forms the outline")
                for pair in zip(outline, outline.dropFirst()) {
                    precondition(pair.0.position.x <= pair.1.position.x, "Outline should not loop back across itself")
                }
                for star in group.stars {
                    let p = star.position
                    precondition((0...1).contains(p.x) && (0...1).contains(p.y), "Stars must stay in the available map")
                    switch group.sector {
                    case 0: precondition(p.y < 0.235)
                    case 1: precondition(p.x > 0.5 && p.y >= 0.235 && p.y < 0.5)
                    case 2: precondition(p.x > 0.5 && p.y >= 0.5 && p.y < 0.765)
                    case 3: precondition(p.y >= 0.765)
                    case 4: precondition(p.x < 0.5 && p.y >= 0.5 && p.y < 0.765)
                    default: precondition(p.x < 0.5 && p.y >= 0.235 && p.y < 0.5)
                    }
                }
            }
            if scenario == .newWorld { precondition(groups.isEmpty) }
        }
        print("PASS: stable constellation mapping, aggregation, subskills, and real milestones")
    }
}
