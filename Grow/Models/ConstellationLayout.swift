import Foundation
import CoreGraphics

/// Stable, data-only geometry. A bucket can represent several real records;
/// neither bucket positions nor skill anchors depend on collection order.
enum ConstellationLayout {
    static let sectorNames = ["学び", "仕事", "健康", "こころ", "趣味", "創作"]
    static let bucketCount = 6

    struct Star: Equatable {
        let bucket: Int
        let position: CGPoint // normalized in the available World area
        let evidenceIDs: [String]
        let isMilestone: Bool
        var isStructural: Bool { bucket.isMultiple(of: 2) }
    }
    struct Group: Identifiable, Equatable {
        let id: String
        let domainID: String
        let sector: Int
        let parentSkillID: String?
        let stars: [Star]
    }

    static func stableHash(_ value: String) -> UInt64 {
        var hash = value.utf8.reduce(14_695_981_039_346_656_037) { ($0 ^ UInt64($1)) &* 1_099_511_628_211 }
        // Avalanche adjacent IDs as well as arbitrary IDs; raw FNV low bits
        // cluster sequential demo skill IDs into the same area.
        hash ^= hash >> 30
        hash = hash &* 0xbf58476d1ce4e5b9
        hash ^= hash >> 27
        hash = hash &* 0x94d049bb133111eb
        return hash ^ (hash >> 31)
    }

    static func sector(for domain: GrowthDomain) -> Int {
        if let index = sectorNames.firstIndex(of: domain.name) { return index }
        let names = ["learning", "work", "health", "mind", "hobby", "creative"]
        if let index = names.firstIndex(where: { domain.id == $0 || domain.id == "demo.\($0)" }) { return index }
        return Int(stableHash(domain.id) % 6)
    }

    static func groups(in world: GrowthWorld) -> [Group] {
        let domains = Dictionary(uniqueKeysWithValues: world.domains.map { ($0.id, $0) })
        let skills = Dictionary(uniqueKeysWithValues: world.skills.map { ($0.id, $0) })
        var milestones = Set<String>()
        for domain in world.domains {
            var energy = 0
            let records = world.evidence(for: domain.id).sorted {
                $0.createdAt == $1.createdAt ? $0.id < $1.id : $0.createdAt < $1.createdAt
            }
            for record in records {
                let previous = energy
                energy += max(0, record.energyValue)
                if IslandEnergyState(lifetimeEnergy: previous).level < IslandEnergyState(lifetimeEnergy: energy).level ||
                    !IslandReward.unlocked(between: previous, and: energy).isEmpty { milestones.insert(record.id) }
            }
        }
        return world.skills.compactMap { skill in
            guard let domain = domains[skill.domainId] else { return nil }
            let records = world.evidence.filter { $0.skillId == skill.id }
            guard !records.isEmpty else { return nil }
            let sector = sector(for: domain)
            let root = skill.parentSkillId.flatMap { skills[$0] } ?? skill
            let bucketed = Dictionary(grouping: records) { Int(stableHash($0.id) % UInt64(bucketCount)) }
            let stars = bucketed.keys.sorted().map { bucket in
                let items = bucketed[bucket]!.sorted { $0.id < $1.id }
                return Star(bucket: bucket, position: position(rootID: root.id, skillID: skill.id, sector: sector, bucket: bucket), evidenceIDs: items.map(\.id), isMilestone: items.contains { milestones.contains($0.id) })
            }
            return Group(id: skill.id, domainID: domain.id, sector: sector, parentSkillID: skill.parentSkillId, stars: stars)
        }.sorted { $0.id < $1.id }
    }

    private static func position(rootID: String, skillID: String, sector: Int, bucket: Int) -> CGPoint {
        let root = stableHash(rootID)
        let branch = stableHash(skillID)
        let centers: [(Double, Double)] = [(0.5, 0.15), (0.82, 0.33), (0.82, 0.67), (0.5, 0.85), (0.18, 0.67), (0.18, 0.33)]
        let region = centers[sector]
        let horizontalRange = sector == 0 || sector == 3 ? 0.46 : 0.16
        let u = Double(root % 10_001) / 10_000 - 0.5
        let v = Double((root >> 20) % 10_001) / 10_000 - 0.5
        let branchX = rootID == skillID ? 0 : (Double(branch % 101) / 100 - 0.5) * 0.035
        let branchY = rootID == skillID ? 0 : (Double((branch >> 10) % 101) / 100 - 0.5) * 0.015
        let pointHash = stableHash("\(skillID).star.\(bucket)")
        // Three even buckets form a loose left-to-right outline; the other
        // real evidence buckets remain unconnected nearby.
        let dx = (Double(bucket / 2) - 1) * 0.032 + (Double(pointHash % 10_001) / 10_000 - 0.5) * 0.018
        let dy = (Double((pointHash >> 18) % 10_001) / 10_000 - 0.5) * 0.055
        let x = region.0 + u * horizontalRange + branchX + dx
        // Keep the central invitation clear without changing any other group's anchor.
        let safeX = sector == 1 || sector == 2 ? min(0.97, max(0.69, x)) :
                    sector == 4 || sector == 5 ? max(0.03, min(0.31, x)) : x
        return CGPoint(x: safeX, y: region.1 + v * 0.10 + branchY + dy)
    }
}
