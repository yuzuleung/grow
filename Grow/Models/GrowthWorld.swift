import Foundation

enum IslandStyle: String, Codable, CaseIterable, Identifiable {
    case nature, work, creative, learning, health, home, studio, generic

    var id: String { rawValue }
    var titleKey: String { "phase1.style.\(rawValue)" }
    var imageName: String {
        switch self {
        case .nature, .health: return "growth_island_health"
        case .work: return "growth_island_career"
        case .creative, .generic: return "growth_island_creativity"
        case .learning: return "growth_island_mind"
        case .home: return "growth_island_relationships"
        case .studio: return "growth_island_photography"
        }
    }
    var icon: String {
        switch self {
        case .nature: return "leaf"
        case .work: return "briefcase"
        case .creative: return "paintpalette"
        case .learning: return "book.closed"
        case .health: return "figure.run"
        case .home: return "house"
        case .studio: return "camera"
        case .generic: return "globe.asia.australia"
        }
    }

    static func suggested(for name: String) -> IslandStyle {
        let text = name.lowercased()
        let groups: [(IslandStyle, [String])] = [
            (.studio, ["写真", "摄影", "撮影", "photo"]),
            (.work, ["仕事", "工作", "work", "career"]),
            (.health, ["健康", "運動", "运动", "health", "fitness"]),
            (.learning, ["学", "読書", "reading", "learn"]),
            (.home, ["家", "料理", "cooking", "family", "home"]),
            (.creative, ["創", "创", "art", "design", "music"]),
            (.nature, ["自然", "園", "园", "nature", "garden"])
        ]
        return groups.first { $0.1.contains(where: text.contains) }?.0 ?? .generic
    }
}

struct GrowthDomain: Identifiable, Codable, Equatable {
    let id: String
    var name: String
    var islandStyle: IslandStyle
    let createdAt: Date
    var order: Int
}

struct GrowthSkill: Identifiable, Codable, Equatable {
    let id: String
    let domainId: String
    var name: String
    var parentSkillId: String?
}

enum GrowthSpotStage: Int, Equatable {
    case seed
    case sprout
    case leafy
    case blooming

    init(evidenceCount: Int) {
        switch evidenceCount {
        case ..<1: self = .seed
        case 1: self = .sprout
        case 2...3: self = .leafy
        default: self = .blooming
        }
    }

    var title: String {
        switch self {
        case .seed: return "種"
        case .sprout: return "芽が出た"
        case .leafy: return "葉が育った"
        case .blooming: return "花が咲いた"
        }
    }
}

struct GrowthSpotSnapshot: Identifiable, Equatable {
    let skillId: String
    let domainId: String
    let name: String
    let evidenceCount: Int
    let latestEvidenceText: String?
    let latestDate: Date?

    var id: String { skillId }
    var stage: GrowthSpotStage { GrowthSpotStage(evidenceCount: evidenceCount) }
}

enum IslandDecoration: String, CaseIterable, Identifiable {
    case flower
    case lantern
    case tree
    case cottage

    var id: String { rawValue }

    var title: String {
        switch self {
        case .flower: return "花"
        case .lantern: return "灯り"
        case .tree: return "木"
        case .cottage: return "小さな建物"
        }
    }

    var symbol: String {
        switch self {
        case .flower: return "camera.macro"
        case .lantern: return "lightbulb.fill"
        case .tree: return "tree.fill"
        case .cottage: return "house.fill"
        }
    }
}

struct IslandEnergyState: Equatable {
    /// Cumulative Energy thresholds for the Island visual. Energy is never
    /// reset: Level 10 is simply the current visual ceiling.
    static let levelThresholds = [0, 100, 300, 700, 1300, 2100, 3100, 4300, 5700, 7300]
    /// Kept for callers that need a neutral Energy unit; level progress below
    /// uses the actual span between two thresholds instead.
    static let cycleCapacity = 100

    let lifetimeEnergy: Int

    var level: Int {
        let earned = max(0, lifetimeEnergy)
        return min(10, (Self.levelThresholds.lastIndex(where: { earned >= $0 }) ?? 0) + 1)
    }
    var completedCycles: Int { level - 1 }
    var currentLevelStart: Int { Self.levelThresholds[level - 1] }
    var nextLevelThreshold: Int? {
        guard level < 10 else { return nil }
        return Self.levelThresholds[level]
    }
    var currentEnergy: Int { max(0, lifetimeEnergy - currentLevelStart) }
    var progress: Double {
        guard let nextLevelThreshold else { return 1 }
        let span = max(1, nextLevelThreshold - currentLevelStart)
        return min(1, max(0, Double(currentEnergy) / Double(span)))
    }
    var unlockedDecorations: [IslandDecoration] {
        Array(IslandDecoration.allCases.prefix(min(completedCycles, IslandDecoration.allCases.count)))
    }
    var nextRewardTitle: String {
        guard completedCycles < IslandDecoration.allCases.count else { return "島のきらめき" }
        return IslandDecoration.allCases[completedCycles].title
    }

    func crossedUnlock(byAdding value: Int) -> Bool {
        let previous = max(0, lifetimeEnergy - max(0, value))
        return IslandEnergyState(lifetimeEnergy: previous).level < level
    }

    func crossedLevel(byAdding value: Int) -> Bool {
        crossedUnlock(byAdding: value)
    }

    var islandImageName: String { "island_lv\(min(level, 7))" }

    func progressBeforeAdding(_ value: Int) -> Double {
        IslandEnergyState(lifetimeEnergy: max(0, lifetimeEnergy - max(0, value))).progress
    }
}

/// Rewards are derived from lifetime Energy; there is no separate balance or
/// AI-controlled unlock state. Fractional thresholds round up to whole Energy.
struct IslandReward: Identifiable, Equatable {
    let id: String
    let title: String
    let imageName: String
    let threshold: Int

    private static func fraction(_ start: Int, _ end: Int, _ numerator: Int, _ denominator: Int) -> Int {
        start + ((end - start) * numerator + denominator - 1) / denominator
    }

    static let all: [IslandReward] = [
        .init(id: "palm", title: "小さなヤシの木", imageName: "reward_palm_tre", threshold: 100),
        .init(id: "palms", title: "ふたつのヤシの木", imageName: "reward_double_palms", threshold: 300),
        .init(id: "hut", title: "小さな小屋", imageName: "reward_tropical_hut", threshold: 700),
        .init(id: "lounge", title: "ひとやすみの場所", imageName: "reward_lounge_chair", threshold: fraction(700, 1300, 1, 2)),
        .init(id: "stone-house", title: "石のおうち", imageName: "reward_stone_house", threshold: fraction(700, 1300, 2, 2)),
        .init(id: "terrace", title: "くつろぎのテラス", imageName: "reward_lounge_terrace.png", threshold: fraction(1300, 2100, 1, 3)),
        .init(id: "dock", title: "船着き場と小舟", imageName: "reward_dock_boat", threshold: fraction(1300, 2100, 2, 3)),
        .init(id: "vines-house", title: "緑に包まれた家", imageName: "reward_stone_house_vines", threshold: fraction(1300, 2100, 3, 3)),
        .init(id: "upgraded-dock", title: "新しい船着き場", imageName: "reward_upgraded_dock_boat", threshold: fraction(2100, 3100, 1, 3)),
        .init(id: "waterfall", title: "滝のある水辺", imageName: "reward_waterfall_pool", threshold: fraction(2100, 3100, 2, 3)),
        .init(id: "villa", title: "大きくなったおうち", imageName: "reward_mediterranean_villa", threshold: fraction(2100, 3100, 3, 3))
    ]

    static func unlocked(between oldEnergy: Int, and newEnergy: Int) -> [IslandReward] {
        guard newEnergy > oldEnergy else { return [] }
        return all.filter { $0.threshold > max(0, oldEnergy) && $0.threshold <= newEnergy }
    }
}

enum LetterGenerationPolicy {
    static func key(scope: String, domainID: String?, periodStart: Date, calendar: Calendar = .current) -> String {
        if scope == "today" {
            return "today|\(Int(calendar.startOfDay(for: periodStart).timeIntervalSince1970))"
        }
        return "\(scope)|\(domainID ?? "world")|\(Int(periodStart.timeIntervalSince1970))"
    }
}

struct GrowthMoment: Identifiable {
    enum Kind { case record, newSkill, levelUp }
    let id: String
    let title: String
    let detail: String
    let island: String
    let skill: String
    let before: IslandEnergyState
    let after: IslandEnergyState
    let kind: Kind
    let rewards: [IslandReward]

    static func make(before worldBefore: GrowthWorld, after worldAfter: GrowthWorld, evidenceID: String) -> GrowthMoment? {
        guard !worldBefore.evidence.contains(where: { $0.id == evidenceID }),
              let evidence = worldAfter.evidence.first(where: { $0.id == evidenceID }),
              let skill = worldAfter.skill(id: evidence.skillId),
              let domain = worldAfter.domain(id: skill.domainId) else { return nil }
        let old = worldBefore.energyState(for: domain.id)
        let new = worldAfter.energyState(for: domain.id)
        let kind: Kind = new.level > old.level ? .levelUp : (worldBefore.skills.contains(where: { $0.id == skill.id }) ? .record : .newSkill)
        return GrowthMoment(id: evidence.id, title: evidence.title.isEmpty ? skill.name : evidence.title, detail: evidence.text,
                            island: domain.name, skill: skill.name, before: old, after: new, kind: kind,
                            rewards: IslandReward.unlocked(between: old.lifetimeEnergy, and: new.lifetimeEnergy))
    }
}

struct GrowthEvidence: Identifiable, Codable, Equatable {
    let id: String
    var skillId: String
    /// A compact name for what happened. It is intentionally separate from
    /// the Skill so a repeated Skill can still hold many distinct memories.
    var title: String
    var text: String
    let date: Date
    /// The legacy `date` is the occurrence date. Older records did not keep
    /// a separate creation date, so decoding preserves their original value.
    var occurredAt: Date { date }
    let createdAt: Date
    let durationMinutes: Int?
    /// Photo attachments are intentionally represented as a count for now. The
    /// world only needs to know that a memory was enriched; the original image
    /// stays in Photos and never gets written into the world JSON.
    var photoCount: Int
    /// Energy is stored with the evidence so future balancing changes never
    /// erase or silently rewrite progress a person already earned.
    var energyValue: Int

    init(id: String, skillId: String, title: String = "", text: String, date: Date, createdAt: Date? = nil, durationMinutes: Int? = nil, photoCount: Int = 0, energyValue: Int = 18) {
        self.id = id
        self.skillId = skillId
        self.title = title
        self.text = text
        self.date = date
        self.createdAt = createdAt ?? date
        self.durationMinutes = durationMinutes
        self.photoCount = photoCount
        self.energyValue = energyValue
    }

    private enum CodingKeys: String, CodingKey {
        case id, skillId, title, text, date, occurredAt, createdAt, durationMinutes, photoCount, energyValue
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        skillId = try container.decode(String.self, forKey: .skillId)
        text = try container.decode(String.self, forKey: .text)
        // Worlds saved before titles remain completely readable. Their Skill
        // remains the best compact label available for the older memory.
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        date = try container.decodeIfPresent(Date.self, forKey: .occurredAt) ?? container.decode(Date.self, forKey: .date)
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? date
        durationMinutes = try container.decodeIfPresent(Int.self, forKey: .durationMinutes)
        // Existing v1 worlds predate photoCount, so keep them readable.
        photoCount = try container.decodeIfPresent(Int.self, forKey: .photoCount) ?? 0
        // Existing records become part of the first cycle instead of losing
        // their history when the Energy system is introduced.
        energyValue = try container.decodeIfPresent(Int.self, forKey: .energyValue)
            ?? Self.defaultEnergy(photoCount: photoCount, isNewSkill: false)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(skillId, forKey: .skillId)
        try container.encode(title, forKey: .title)
        try container.encode(text, forKey: .text)
        try container.encode(date, forKey: .date)
        try container.encode(date, forKey: .occurredAt)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encodeIfPresent(durationMinutes, forKey: .durationMinutes)
        try container.encode(photoCount, forKey: .photoCount)
        try container.encode(energyValue, forKey: .energyValue)
    }

    static func defaultEnergy(photoCount: Int, isNewSkill: Bool) -> Int {
        18 + min(max(photoCount, 0), 3) * 2 + (isNewSkill ? 8 : 0)
    }
}

struct GrowthDraft: Identifiable, Codable {
    let id: String
    var domainId: String?
    var domainName: String
    var islandStyle: IslandStyle
    /// A short, human-readable label for this particular occurrence.
    var experienceTitle: String
    /// The reusable Skill the occurrence belongs to.
    var skillName: String
    var evidenceText: String
    var photoCount: Int
    var occurredAt: Date?
    var durationMinutes: Int?

    init(id: String = UUID().uuidString, domainId: String? = nil, domainName: String = "", islandStyle: IslandStyle = .generic, experienceTitle: String = "", skillName: String = "", evidenceText: String, photoCount: Int = 0, occurredAt: Date? = nil, durationMinutes: Int? = nil) {
        self.id = id
        self.domainId = domainId
        self.domainName = domainName
        self.islandStyle = islandStyle
        self.experienceTitle = experienceTitle
        self.skillName = skillName
        self.evidenceText = evidenceText
        self.photoCount = photoCount
        self.occurredAt = occurredAt
        self.durationMinutes = durationMinutes
    }
}

enum WorldError: String, Error {
    case emptyName, duplicateName, islandLimit, missingDomain, emptyEvidence, invalidData
    var messageKey: String { "phase1.error.\(rawValue)" }
}

struct GrowthWorld: Codable, Equatable {
    static let islandLimit = 8
    var domains: [GrowthDomain] = []
    var skills: [GrowthSkill] = []
    var evidence: [GrowthEvidence] = []

    var orderedDomains: [GrowthDomain] { domains.sorted { $0.order < $1.order } }
    func domain(id: String) -> GrowthDomain? { domains.first { $0.id == id } }
    func skill(id: String) -> GrowthSkill? { skills.first { $0.id == id } }
    func evidence(for domainId: String) -> [GrowthEvidence] {
        let ids = Set(skills.filter { $0.domainId == domainId }.map(\.id))
        return evidence.filter { ids.contains($0.skillId) }.sorted { $0.date > $1.date }
    }

    func growthSpots(for domainId: String) -> [GrowthSpotSnapshot] {
        skills
            .filter { $0.domainId == domainId }
            .map { skill in
                let memories = evidence.filter { $0.skillId == skill.id }.sorted { $0.date > $1.date }
                return GrowthSpotSnapshot(
                    skillId: skill.id,
                    domainId: skill.domainId,
                    name: skill.name,
                    evidenceCount: memories.count,
                    latestEvidenceText: memories.first?.text,
                    latestDate: memories.first?.date
                )
            }
            .sorted { ($0.latestDate ?? .distantPast) > ($1.latestDate ?? .distantPast) }
    }

    func recentGrowthSpots(limit: Int) -> [GrowthSpotSnapshot] {
        orderedDomains
            .flatMap { growthSpots(for: $0.id) }
            .sorted { ($0.latestDate ?? .distantPast) > ($1.latestDate ?? .distantPast) }
            .prefix(max(0, limit))
            .map { $0 }
    }

    /// A gentle visual signal for the world. It is deliberately not a score:
    /// each distinct skill creates a point and memories make those points glow.
    func growthPointCount(for domainId: String) -> Int {
        max(0, skills.filter { $0.domainId == domainId }.count)
    }

    /// Energy fills a repeating cycle. Lifetime energy remains available for
    /// unlock history, while the visible meter always stays within one cycle.
    func energyState(for domainId: String) -> IslandEnergyState {
        IslandEnergyState(
            lifetimeEnergy: evidence(for: domainId).reduce(0) { $0 + max(0, $1.energyValue) }
        )
    }

    @discardableResult
    mutating func addDomain(name: String, style: IslandStyle, date: Date = .now) throws -> String {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        try validateName(name)
        guard domains.count < Self.islandLimit else { throw WorldError.islandLimit }
        let id = UUID().uuidString
        domains.append(GrowthDomain(id: id, name: name, islandStyle: style, createdAt: date, order: (domains.map(\.order).max() ?? -1) + 1))
        return id
    }

    mutating func updateDomain(id: String, name: String, style: IslandStyle) throws {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let index = domains.firstIndex(where: { $0.id == id }) else { throw WorldError.missingDomain }
        try validateName(name, excluding: id)
        domains[index].name = name
        domains[index].islandStyle = style
    }

    mutating func deleteDomain(id: String) {
        let skillIds = Set(skills.filter { $0.domainId == id }.map(\.id))
        evidence.removeAll { skillIds.contains($0.skillId) }
        skills.removeAll { $0.domainId == id }
        domains.removeAll { $0.id == id }
    }

    // Work on a copy so failed confirmation cannot leave a partially created island.
    @discardableResult
    mutating func confirm(_ draft: GrowthDraft, date: Date = .now) throws -> GrowthEvidence {
        if let saved = evidence.first(where: { $0.id == draft.id }) { return saved }
        var next = self
        let text = draft.evidenceText.trimmingCharacters(in: .whitespacesAndNewlines)
        let skillName = Self.normalizedSkillName(draft.skillName)
        guard !text.isEmpty else { throw WorldError.emptyEvidence }
        guard !skillName.isEmpty else { throw WorldError.emptyName }
        let domainId: String
        if let id = draft.domainId {
            guard domain(id: id) != nil else { throw WorldError.missingDomain }
            domainId = id
        } else if let existing = domains.first(where: { Self.matches($0.name, draft.domainName) }) {
            domainId = existing.id
        } else {
            domainId = try next.addDomain(name: draft.domainName, style: draft.islandStyle, date: date)
        }
        let skillId: String
        let isNewSkill: Bool
        if let existing = next.skills.first(where: { $0.domainId == domainId && Self.matches(Self.normalizedSkillName($0.name), skillName) }) {
            skillId = existing.id
            isNewSkill = false
        } else {
            skillId = UUID().uuidString
            next.skills.append(GrowthSkill(id: skillId, domainId: domainId, name: skillName))
            isNewSkill = true
        }
        let photoCount = max(0, draft.photoCount)
        let saved = GrowthEvidence(
            id: draft.id,
            skillId: skillId,
            title: draft.experienceTitle.trimmingCharacters(in: .whitespacesAndNewlines),
            text: text,
            date: draft.occurredAt ?? date,
            createdAt: date,
            durationMinutes: draft.durationMinutes,
            photoCount: photoCount,
            energyValue: GrowthEvidence.defaultEnergy(photoCount: photoCount, isNewSkill: isNewSkill)
        )
        next.evidence.append(saved)
        self = next
        return saved
    }

    func validate() throws {
        guard domains.count <= Self.islandLimit,
              Set(domains.map(\.id)).count == domains.count,
              Set(skills.map(\.id)).count == skills.count,
              Set(evidence.map(\.id)).count == evidence.count,
              domains.allSatisfy({ !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }),
              skills.allSatisfy({ item in
                  domain(id: item.domainId) != nil && !item.name.isEmpty &&
                  (item.parentSkillId == nil || skills.contains { $0.id == item.parentSkillId && $0.domainId == item.domainId && $0.id != item.id })
              }),
              evidence.allSatisfy({ skill(id: $0.skillId) != nil && !$0.text.isEmpty && $0.photoCount >= 0 && $0.energyValue >= 0 })
        else { throw WorldError.invalidData }
    }

    private func validateName(_ name: String, excluding id: String? = nil) throws {
        guard !name.isEmpty else { throw WorldError.emptyName }
        guard !domains.contains(where: { $0.id != id && Self.matches($0.name, name) }) else { throw WorldError.duplicateName }
    }

    static func matches(_ lhs: String, _ rhs: String) -> Bool {
        lhs.trimmingCharacters(in: .whitespacesAndNewlines).compare(rhs.trimmingCharacters(in: .whitespacesAndNewlines), options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive]) == .orderedSame
    }

    static func normalizedSkillName(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        // The former offline organizer generated this label for React itself.
        if matches(trimmed, "React学習") { return "React" }
        return trimmed
    }

    /// Merge only clearly identical, unparented Skill labels within one island.
    /// Evidence IDs, texts, dates and earned Energy remain untouched.
    @discardableResult
    mutating func mergeDuplicateSkills() -> Bool {
        var changed = false
        var canonical: [String: String] = [:]
        let parentIDs = Set(skills.compactMap(\.parentSkillId))
        var kept: [GrowthSkill] = []
        for skill in skills {
            let name = Self.normalizedSkillName(skill.name)
            guard skill.parentSkillId == nil, !parentIDs.contains(skill.id) else {
                kept.append(skill)
                continue
            }
            if let existing = kept.first(where: { $0.domainId == skill.domainId && $0.parentSkillId == nil && !parentIDs.contains($0.id) && Self.matches(Self.normalizedSkillName($0.name), name) }) {
                canonical[skill.id] = existing.id
                changed = true
            } else {
                var cleaned = skill
                if cleaned.name != name { cleaned.name = name; changed = true }
                kept.append(cleaned)
            }
        }
        guard changed else { return false }
        for index in evidence.indices {
            if let replacement = canonical[evidence[index].skillId] { evidence[index].skillId = replacement }
        }
        skills = kept
        return true
    }

    /// Facts for a reflection are always calculated locally from the saved
    /// world. AI may later describe these changes, but it never gets to invent
    /// the numbers, islands, levels, or skills shown to the person.
    func reflectionFacts(
        from requestedStart: Date,
        to requestedEnd: Date = .now,
        domainID: String? = nil,
        knownAt: Date = .now,
        calendar: Calendar = .current
    ) -> GrowthReflectionFacts {
        let end = max(requestedStart, requestedEnd)
        let start = min(requestedStart, end)
        let duration = max(end.timeIntervalSince(start), 60 * 60 * 24)
        let previousStart = start.addingTimeInterval(-duration)
        let allowedDomainIDs = domainID.map { Set([$0]) }

        let scopedSkills = skills.filter { skill in
            allowedDomainIDs?.contains(skill.domainId) ?? true
        }
        let scopedSkillIDs = Set(scopedSkills.map(\.id))
        // An action belongs to the day it happened; Energy only exists once
        // its evidence was actually saved. These dates can be different.
        let known = evidence
            .filter { scopedSkillIDs.contains($0.skillId) && $0.createdAt <= knownAt }
            .sorted { $0.date > $1.date }
        let all = known.filter { $0.createdAt <= end }
        let current = known.filter { $0.date >= start && $0.date <= end }
        let previous = known.filter { $0.date >= previousStart && $0.date < start }
        let before = all.filter { $0.createdAt < start }

        let domainIDs = Set(scopedSkills.map(\.domainId))
        let changes = orderedDomains.compactMap { domain -> GrowthReflectionDomainChange? in
            guard domainIDs.contains(domain.id) else { return nil }
            let skillsInDomain = scopedSkills.filter { $0.domainId == domain.id }
            let ids = Set(skillsInDomain.map(\.id))
            let currentItems = current.filter { ids.contains($0.skillId) }
            let beforeItems = before.filter { ids.contains($0.skillId) }
            let allItems = all.filter { ids.contains($0.skillId) }
            let savedInPeriod = allItems.filter { $0.createdAt >= start }
            guard !currentItems.isEmpty || !savedInPeriod.isEmpty else { return nil }

            let previousSkillIDs = Set(beforeItems.map(\.skillId))
            let newSkillNames = skillsInDomain
                .filter { skill in
                    !previousSkillIDs.contains(skill.id) && savedInPeriod.contains(where: { $0.skillId == skill.id })
                }
                .map(\.name)

            return GrowthReflectionDomainChange(
                id: domain.id,
                domainName: domain.name,
                style: domain.islandStyle,
                levelBefore: Self.energyState(for: beforeItems).level,
                levelAfter: Self.energyState(for: allItems).level,
                energyBefore: Self.energyState(for: beforeItems).lifetimeEnergy,
                energyAfter: Self.energyState(for: allItems).lifetimeEnergy,
                addedEvidenceCount: currentItems.count,
                newSkills: newSkillNames,
                latestEvidence: currentItems.max(by: { $0.date < $1.date })
            )
        }
        .sorted {
            if $0.addedEvidenceCount == $1.addedEvidenceCount {
                return $0.domainName.localizedStandardCompare($1.domainName) == .orderedAscending
            }
            return $0.addedEvidenceCount > $1.addedEvidenceCount
        }

        let newSkillNames = changes.flatMap(\.newSkills)
        let activeDomains = changes.filter { $0.addedEvidenceCount > 0 }.map(\.domainName)
        let trail = current.sorted { ($0.date, $0.id) < ($1.date, $1.id) }.compactMap { item -> GrowthReflectionTrailPoint? in
            guard let skill = skill(id: item.skillId), let domain = domain(id: skill.domainId) else { return nil }
            return GrowthReflectionTrailPoint(id: item.id, date: item.date, island: domain.name, skill: skill.name, title: item.title.isEmpty ? skill.name : item.title)
        }
        var levelUps: [GrowthReflectionLevelUp] = []
        var milestones: [String] = []
        for domain in orderedDomains where allowedDomainIDs?.contains(domain.id) ?? true {
            let ids = Set(scopedSkills.filter { $0.domainId == domain.id }.map(\.id))
            var energy = 0
            for item in all.filter({ ids.contains($0.skillId) }).sorted(by: { ($0.createdAt, $0.id) < ($1.createdAt, $1.id) }) {
                let old = energy
                energy += max(0, item.energyValue)
                guard item.createdAt >= start else { continue }
                let oldLevel = IslandEnergyState(lifetimeEnergy: old).level
                let newLevel = IslandEnergyState(lifetimeEnergy: energy).level
                if newLevel > oldLevel {
                    levelUps.append(.init(id: item.id, island: domain.name, date: item.createdAt, before: oldLevel, after: newLevel))
                }
                milestones += IslandReward.unlocked(between: old, and: energy).map { "\(domain.name)：\($0.title)" }
            }
        }
        return GrowthReflectionFacts(
            start: start,
            end: end,
            totalEvidenceCount: current.count,
            previousEvidenceCount: previous.count,
            activeDayCount: Set(current.map { calendar.startOfDay(for: $0.date) }).count,
            previousActiveDayCount: Set(previous.map { calendar.startOfDay(for: $0.date) }).count,
            activeDomains: activeDomains,
            newGrowthDirections: Array(newSkillNames.prefix(8)),
            domainChanges: changes,
            trail: trail,
            recordedMinutes: current.compactMap(\.durationMinutes).reduce(0, +),
            recordedDurationCount: current.filter { $0.durationMinutes != nil }.count,
            levelUps: levelUps.sorted { $0.date > $1.date },
            milestones: milestones
        )
    }

    private static func energyState(for evidence: [GrowthEvidence]) -> IslandEnergyState {
        IslandEnergyState(lifetimeEnergy: evidence.reduce(0) { $0 + max(0, $1.energyValue) })
    }
}

struct GrowthReflectionDomainChange: Identifiable, Equatable {
    let id: String
    let domainName: String
    let style: IslandStyle
    let levelBefore: Int
    let levelAfter: Int
    let energyBefore: Int
    let energyAfter: Int
    let addedEvidenceCount: Int
    let newSkills: [String]
    let latestEvidence: GrowthEvidence?

    var hasLevelChange: Bool { levelBefore != levelAfter }
    var energyAdded: Int { max(0, energyAfter - energyBefore) }
}

struct GrowthReflectionFacts: Equatable {
    let start: Date
    let end: Date
    let totalEvidenceCount: Int
    let previousEvidenceCount: Int
    let activeDayCount: Int
    let previousActiveDayCount: Int
    let activeDomains: [String]
    let newGrowthDirections: [String]
    let domainChanges: [GrowthReflectionDomainChange]
    let trail: [GrowthReflectionTrailPoint]
    let recordedMinutes: Int
    let recordedDurationCount: Int
    let levelUps: [GrowthReflectionLevelUp]
    let milestones: [String]

    var hasChanges: Bool { totalEvidenceCount > 0 || domainChanges.contains(where: { $0.energyAdded > 0 }) }
    var frequencyDelta: Int { activeDayCount - previousActiveDayCount }
}

struct GrowthReflectionTrailPoint: Identifiable, Equatable {
    let id: String
    let date: Date
    let island: String
    let skill: String
    let title: String
}

struct GrowthReflectionLevelUp: Identifiable, Equatable {
    let id: String
    let island: String
    let date: Date
    let before: Int
    let after: Int
}

/// Prepared from saved evidence; never treats a future action or an unsaved skill as an achievement.
enum GrowthFeedbackFeed {
    static func lines(world: GrowthWorld, now: Date = .now, calendar: Calendar = .current) -> [String] {
        let saved = world.evidence.filter { $0.createdAt <= now && $0.occurredAt <= now }
        guard !saved.isEmpty else { return ["今日の小さな一歩から、始めてみよう。"] }
        var result: [String] = []
        let today = calendar.startOfDay(for: now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        let yesterdayItems = saved.filter { $0.occurredAt >= yesterday && $0.occurredAt < today }
        if let item = yesterdayItems.sorted(by: { $0.occurredAt > $1.occurredAt }).first,
           let skill = world.skill(id: item.skillId) {
            result.append("昨日は「\(skill.name)」に取り組んだね！")
        }
        for (component, label) in [(Calendar.Component.weekOfYear, "今週"), (.month, "今月")] {
            guard let interval = calendar.dateInterval(of: component, for: now) else { continue }
            let period = saved.filter { interval.contains($0.occurredAt) }
            let counts = world.orderedDomains.map { domain in (domain, period.filter { world.skill(id: $0.skillId)?.domainId == domain.id }.count) }
            if let active = counts.filter({ $0.1 > 0 }).max(by: { $0.1 < $1.1 }) {
                result.append("\(label)は「\(active.0.name)」の島に足跡が\(active.1)つ増えたね！")
            }
        }
        let weekStart = calendar.date(byAdding: .day, value: -7, to: now) ?? now
        let recentSkills = world.skills.compactMap { skill -> (GrowthSkill, Date)? in
            guard let first = world.evidence.filter({ $0.skillId == skill.id && $0.createdAt <= now && $0.occurredAt <= now }).map(\.createdAt).min(), first >= weekStart else { return nil }
            return (skill, first)
        }.sorted { $0.1 > $1.1 }
        if let skill = recentSkills.first?.0 { result.append("新しく「\(skill.name)」の足跡が生まれたね！") }
        let changes = world.reflectionFacts(from: weekStart, to: now, knownAt: now, calendar: calendar).levelUps
        if let change = changes.first { result.append("「\(change.island)」がLv.\(change.after)になったね！") }
        if let latest = saved.max(by: { $0.createdAt < $1.createdAt }), let skill = world.skill(id: latest.skillId), let domain = world.domain(id: skill.domainId) {
            let state = world.energyState(for: domain.id)
            if let threshold = state.nextLevelThreshold, threshold > state.lifetimeEnergy {
                result.append("「\(domain.name)」は次のレベルまであと\(threshold - state.lifetimeEnergy) Energy！")
            }
            result.append("今日は「\(skill.name)」を少し振り返って、次に試すことをひとつ決めてみない？")
        }
        return result.reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
    }
}

enum MimoReplyIssue: String { case emptyModelOutput, emptyAfterCleanup, repeatedQuestion, unsupportedDuration, unsupportedClaim, excessiveLength, roleConfusion, repeatedGreeting, echoedInput, multipleQuestions, incompleteRecall }

struct MimoConversationTurn: Equatable {
    enum Role { case user, assistant }
    let role: Role
    let text: String
}

struct MimoReplyValidation {
    let text: String?
    let issue: MimoReplyIssue?
}

enum MimoConversationRules {
    /// Foundation Models does not expose a finish reason in this SDK. Offer
    /// continuation for long replies or likely incomplete endings without
    /// claiming that a token limit definitely caused the interruption.
    static func mayNeedContinuation(_ text: String) -> Bool {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard value.count >= 80 else { return false }
        if value.count >= 300 { return true }
        guard let last = value.last else { return false }
        return !#"。！？.!?）)]」』”""#.contains(last)
    }

    static func isRecallRequest(_ text: String) -> Bool {
        ["覚えて", "覚えています", "何を話", "何を伝え"].contains(where: text.contains)
    }
    /// Conversation is free text, not a structured Growth Evidence result.
    /// Brand names and mixed scripts are valid and are never language-filtered.
    static func validate(_ raw: String, latestMessage: String, recentConversation: [String], historicalEvidence: [String] = [], previousSummary: String? = nil) -> MimoReplyValidation {
        guard !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return .init(text: nil, issue: .emptyModelOutput) }
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("\"") && cleaned.hasSuffix("\""), let data = cleaned.data(using: .utf8), let decoded = try? JSONDecoder().decode(String.self, from: data) { cleaned = decoded }
        cleaned = cleaned.replacingOccurrences(of: #"\\n(?=\s*(?:ユーザー|user|本人|Mimo|assistant|ミモ)\s*[:：])"#, with: "\n", options: [.regularExpression, .caseInsensitive])
        cleaned = cleaned.replacingOccurrences(of: #"\\([\"「」])"#, with: "$1", options: .regularExpression)
        cleaned = cleaned.replacingOccurrences(of: #"\\(?=\r?\n|$)"#, with: "", options: .regularExpression)
        if cleaned.range(of: #"(?i)[^\n][ \t]+(?:ユーザー|user|本人)\s*[:：]"#, options: .regularExpression) != nil {
            return .init(text: nil, issue: .roleConfusion)
        }
        // A simulated user line is not an assistant response. Preserve the
        // assistant's other lines rather than truncating the whole output.
        let lines = cleaned.components(separatedBy: .newlines)
        let containsSimulatedUser = lines.contains { $0.range(of: #"(?i)^\s*(?:ユーザー|user|本人)\s*[:：]"#, options: .regularExpression) != nil }
        if containsSimulatedUser {
            cleaned = lines.filter { $0.range(of: #"(?i)^\s*(?:ユーザー|user|本人)\s*[:：]"#, options: .regularExpression) == nil }.joined(separator: "\n")
            if cleaned.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return .init(text: nil, issue: .roleConfusion) }
        }
        cleaned = cleaned.replacingOccurrences(of: #"(?im)^\s*(?:mimo|assistant|ミモ)\s*[:：]\s*"#, with: "", options: .regularExpression)
        cleaned = cleaned.replacingOccurrences(of: #"(?m)^\s*(?:#{1,6}\s*|[-*・>]\s+)"#, with: "", options: .regularExpression)
        cleaned = cleaned.replacingOccurrences(of: #"\[([^\]]+)\]\([^)]+\)"#, with: "$1", options: .regularExpression)
        for marker in ["**", "*", "__", "`", "~~"] { cleaned = cleaned.replacingOccurrences(of: marker, with: "") }
        var warning: MimoReplyIssue?
        let userGreeting = ["こんにちは", "こんばんは", "おはよう", "hello", "hi"].contains { latestMessage.trimmingCharacters(in: .whitespacesAndNewlines).lowercased().hasPrefix($0) }
        if !userGreeting, recentConversation.contains(where: { $0.hasPrefix("Mimo:") || $0.lowercased().hasPrefix("assistant:") }), cleaned.range(of: #"^\s*(?:こんにちは|こんばんは|おはようございます|おはよう)"#, options: .regularExpression) != nil { warning = .repeatedGreeting }
        guard !cleaned.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return .init(text: nil, issue: .emptyAfterCleanup) }
        if cleaned.count > 300 { warning = warning ?? .excessiveLength }
        let firstPerson = #"(?:私は|私が|私も|わたしは|僕は|僕が)[^。！？!?\n]{0,100}(?:調査しました|勉強しました|学習しました|走りました|調べました|調査した|勉強した|学習した)"#
        if cleaned.range(of: firstPerson, options: .regularExpression) != nil { return .init(text: nil, issue: .roleConfusion) }
        if cleaned.range(of: #"(?:調査した|勉強した|学習した|走った|調べた)(?:んだ)?よ[。！!\s]*$"#, options: .regularExpression) != nil && !cleaned.contains("あなた") && !cleaned.contains("本人") { return .init(text: nil, issue: .roleConfusion) }
        let echoKey: (String) -> String = { $0.folding(options: [.caseInsensitive, .widthInsensitive], locale: Locale(identifier: "ja_JP")).filter { !$0.isWhitespace && !$0.isPunctuation } }
        let currentKey = echoKey(latestMessage)
        if currentKey.count >= 8 && echoKey(cleaned) == currentKey { return .init(text: nil, issue: .echoedInput) }

        var sentences: [String] = []
        var sentence = ""
        for character in cleaned {
            sentence.append(character)
            if "。！!？?\n".contains(character) {
                sentences.append(sentence)
                sentence = ""
            }
        }
        if !sentence.isEmpty { sentences.append(sentence) }

        let priorQuestions = recentConversation.compactMap { line -> String? in
            guard line.range(of: #"(?i)^\s*(?:mimo|assistant|ミモ)\s*[:：]"#, options: .regularExpression) != nil else { return nil }
            let unprefixed = line.replacingOccurrences(of: #"(?i)^\s*(?:mimo|assistant|ミモ)\s*[:：]\s*"#, with: "", options: .regularExpression)
            return AIBehaviorRules.question(in: unprefixed)
        }
        let prior = Set(priorQuestions.map(questionKey))
        var includedQuestion = false
        var removedRepeatedQuestion = false
        var kept: [String] = []
        for part in sentences {
            let isQuestion = part.contains("？") || part.contains("?")
            if isQuestion {
                if includedQuestion { warning = warning ?? .multipleQuestions }
                if prior.contains(questionKey(part)) {
                    removedRepeatedQuestion = true
                    warning = warning ?? .repeatedQuestion
                }
                includedQuestion = true
            }
            kept.append(part)
        }
        if isRecallRequest(latestMessage) {
            for index in kept.indices {
                let part = kept[index]
                let action = ["調べました", "調査しました", "勉強しました", "学習しました", "走りました", "学びました"].contains(where: part.contains)
                let attributed = ["あなた", "本人", "話して", "言って", "おっしゃ", "ましたね", "とのこと", "そうです", "お話では"].contains(where: part.contains)
                if action && !attributed { kept[index] = "お話では、" + part.trimmingCharacters(in: .whitespacesAndNewlines) }
            }
        }
        let reply = kept.joined().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !reply.isEmpty else { return .init(text: nil, issue: removedRepeatedQuestion ? .repeatedQuestion : .emptyAfterCleanup) }

        // Only reject a concrete asserted duration when it is absent from the
        // person's own messages and dated evidence. Suggestions and questions
        // may mention a different duration; product/version numbers are not durations.
        let userTurns = recentConversation.filter { $0.range(of: #"(?i)^\s*(?:本人|user)\s*[:：]"#, options: .regularExpression) != nil }
        let facts = ([latestMessage] + userTurns + historicalEvidence + [previousSummary].compactMap { $0 }).joined(separator: "\n")
        if isRecallRequest(latestMessage) {
            let substantive = userTurns.map { $0.replacingOccurrences(of: #"(?i)^\s*(?:本人|user)\s*[:：]\s*"#, with: "", options: .regularExpression) }.filter { $0.count >= 8 }
            if substantive.count >= 2, let first = substantive.first, let last = substantive.last,
               !hasSharedTopic(first, reply) || !hasSharedTopic(last, reply) {
                warning = warning ?? .incompleteRecall
            }
        }
        for part in kept where !part.contains("？") && !part.contains("?") {
            let claimedAction = ["調べました", "調査しました", "勉強しました", "学習しました", "走りました", "学びました"].contains(where: part.contains)
            let attributed = ["あなた", "本人", "話して", "言って", "おっしゃ", "ましたね", "とのこと", "そうです", "お話では"].contains(where: part.contains)
            if claimedAction && !attributed { return .init(text: nil, issue: .roleConfusion) }
        }
        let unsupportedTechnicalClaims = ["楽天グループ", "auグループ", "ポイントを使", "カードを使", "クレジットカード", "電子マネー", "スマホを充電", "支払い方法は", "楽天市場", "手数料は", "料金は", "が提供", "提供する", "によって提供", "利用できます", "連携しています", "インターフェースを定義", "迷っていました", "迷っていた", "分かっておらず", "困っていました"]
        for part in kept where !part.contains("？") && !part.contains("?") {
            if part.contains("予定でした") && !facts.contains("予定") { return .init(text: nil, issue: .unsupportedClaim) }
            for claim in unsupportedTechnicalClaims where part.contains(claim) && !facts.contains(claim) {
                return .init(text: nil, issue: .unsupportedClaim)
            }
            if ["楽天", "au PAY", "API仕様", "どちらも", "それぞれ", "一方"].contains(where: part.contains) {
                for claim in ["機能", "料金", "運営会社", "特徴", "アカウント", "決済処理", "影響を与", "仕組み", "ウェブサイト", "デビットカード", "スマートフォン", "アプリ", "ポイント", "会員", "端末", "セキュリティ", "ソフトバンク", "利用", "支払い", "支払", "対応", "提供", "定義"] where part.contains(claim) && !facts.contains(claim) {
                    return .init(text: nil, issue: .unsupportedClaim)
                }
            }
        }
        let knownDurations = Set(durationMentions(in: facts))
        let assertedAction = ["した", "しました", "学ん", "学び", "調査", "調べ", "取り組", "走っ", "走り", "勉強", "練習", "作っ", "完成"]
        for part in kept where !part.contains("？") && !part.contains("?") {
            if ["してみ", "しては", "ましょう", "どうでしょう", "いかが", "もよさそう", "も良さそう", "もいい", "かもしれ", "していない", "していません"].contains(where: part.contains) { continue }
            guard assertedAction.contains(where: part.contains) else { continue }
            let durations = durationMentions(in: part)
            if durations.contains(where: { !knownDurations.contains($0) }) {
                return .init(text: nil, issue: .unsupportedDuration)
            }
        }
        return .init(text: reply, issue: warning)
    }

    private static func questionKey(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "　", with: "")
    }

    private static func hasSharedTopic(_ source: String, _ reply: String) -> Bool {
        let ignored: Set<String> = ["今日", "明日", "昨日", "です", "ます", "まし", "した", "こと", "たい", "つい", "いて", "につ", "時間", "した", "調べ", "まし", "てい", "いま"]
        let characters = Array(source.lowercased().filter { !$0.isWhitespace && !$0.isPunctuation })
        guard characters.count >= 2 else { return true }
        let target = reply.lowercased()
        for index in 0..<(characters.count - 1) {
            let pair = String(characters[index...index + 1])
            if !ignored.contains(pair), pair.contains(where: { $0.isLetter || $0.isNumber }), target.contains(pair) { return true }
        }
        return false
    }

    private static func durationMentions(in text: String) -> [Int] {
        let normalized = text.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? text
        let pattern = #"(?:\d{1,3}|[一二三四五六七八九])\s*時間(?:\s*半|\s*\d{1,2}\s*分)?|\d{1,3}\s*分"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        return regex.matches(in: normalized, range: NSRange(normalized.startIndex..., in: normalized)).compactMap {
            guard let range = Range($0.range, in: normalized) else { return nil }
            return GrowthOrganizeRules.duration(in: String(normalized[range]))
        }
    }
}

enum AIBehaviorRules {
    static let nextStep = """
    次の一歩は本人の実際の状況に沿う、任意で小さく実行可能な提案にする。時間・距離・難易度を機械的に増やさない。必要に応じて復習、実践、応用、休息後の継続も提案できる。根拠不足なら具体的な経験を作らず、自然で短い一般的な提案にする。本人に圧力をかけない。
    """
    static let conversation = """
    自然な日本語の対話相手Mimoとして、現在の会話を読み、すでに答えた質問を繰り返さない。実際にしたこと、終えたこと、学んだこと、変化から、まだ聞いていない具体的な点を一つだけ質問する。毎回褒めたり機械的に復唱したりしない。歴史は日付付きの参考情報であり、今日の出来事として扱わない。Mimo:などの話者名やMarkdownを出力しない。事実を創作しない。本人が疲れていれば休息を尊重する。
    """
    static let morning = """
    同じ一つの具体的で軽い行動を基に、通知、朝のポップアップ、Mimoの午前と午後の文をそれぞれ短い自然な日本語で作る。午前は行動の提案、午後は未確認の達成を仮定せず振り返りを尋ねる。最近7日の実際の記録と方向性だけを参照し、情報が足りなければ一般的な問いにする。過去を今日の出来事とみなさず、手紙のNext Stepを転用しない。通知は繰り返し使われるため相対日付を含めない。
    """

    static func requestsSummary(_ text: String) -> Bool {
        let compact = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let pattern = #"(?:まとめて(?:ください|下さい|ほしい|欲しい|もらえますか)?|まとめたい(?:です)?|記録(?:したい(?:です)?|して(?:ください|下さい|もらえますか)?)|整理(?:したい(?:です)?|して(?:ください|下さい|もらえますか)?))[。！!？?\s]*$"#
        return compact.range(of: pattern, options: .regularExpression) != nil
    }

    static func cleanConversation(_ text: String) -> String {
        var cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        cleaned = cleaned.replacingOccurrences(of: #"(?im)^\s*(?:mimo|assistant|ミモ)\s*[:：]\s*"#, with: "", options: .regularExpression)
        cleaned = cleaned.replacingOccurrences(of: #"(?m)^\s*(?:#{1,6}\s*|[-*・>]\s+)"#, with: "", options: .regularExpression)
        cleaned = cleaned.replacingOccurrences(of: #"\[([^\]]+)\]\([^)]+\)"#, with: "$1", options: .regularExpression)
        for marker in ["**", "*", "__", "`", "~~"] { cleaned = cleaned.replacingOccurrences(of: marker, with: "") }
        if let first = cleaned.firstIndex(where: { $0 == "？" || $0 == "?" }) {
            cleaned = String(cleaned[...first])
        }
        return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func question(in text: String) -> String? {
        guard let mark = text.firstIndex(where: { $0 == "？" || $0 == "?" }) else { return nil }
        let prefix = String(text[...mark])
        return prefix.split(whereSeparator: { "。！!\n".contains($0) }).last.map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    static func fallbackQuestion(for message: String, previousQuestions: [String]) -> String {
        let lower = message.lowercased()
        if ["疲れた", "つかれた", "何も", "特にない"].contains(where: lower.contains) {
            return "今日はゆっくり休んでも大丈夫ですよ。"
        }
        let questions: [String]
        if ["勉強", "学", "study", "learn"].contains(where: lower.contains) {
            questions = ["どんなことを学びましたか？", "学んだ中で、次に試してみたいことはありますか？", "印象に残ったことは何ですか？"]
        } else if ["作", "完成", "開発", "作業", "仕事"].contains(where: lower.contains) {
            questions = ["どんなところまで進めましたか？", "やってみて、何か気づいたことはありますか？", "次に確認したいことはありますか？"]
        } else {
            questions = ["具体的には何をしましたか？", "やってみて、何か気づいたことはありますか？", "その中で印象に残ったことは何ですか？"]
        }
        return questions.first { candidate in !previousQuestions.contains(where: { $0.contains(candidate) }) } ?? "話してくれてありがとう。"
    }
}

enum GrowthOrganizeRules {
    static let instructions = """
    Only the current user's input is evidence. Existing islands and skills are classification context, not events; never copy past conversations or infer an action from them. Split independent actions into separate candidates; repeated mentions of the same action are one candidate. Insufficient information requires one question and no invented record. A growth candidate must be a grounded action involving Learning, Practice, Challenge, Achievement, Improvement, Continuation, or Reflection. Do not count energy or level.
    Skill is a stable reusable skill or activity, without dates, durations, or a specific occurrence (e.g. Adobe Illustrator, not 30分Illustrator学習). Experience is a short specific action title. Detail is one or two concise factual sentences, including concrete learning only when stated. Reuse an accurate existing island and skill; otherwise propose a new skill or island, never force a match. Include an exact verbatim source excerpt for each candidate; do not use historical context as a source. Only include duration or a relative date when explicitly mentioned in that excerpt.
    Completed actions such as 「今日は1時間APIについて学びました」 already contain enough information: produce a candidate without asking for motivation, learning outcomes, or optional detail. Do not ask for information already provided. Future wishes or vague statements with no completed action require one concrete question. Preserve uncertainty, including 約 and 先週, and never invent an exact date. Each independent action needs its own distinct, minimal source excerpt. Do not add unrelated actions from the classification context. If the selected island is unrelated, suggest a more appropriate existing or new island. Use exact existing skill names when they refer to the same reusable activity.
    Examples: 「昨日Adobe Illustratorを30分勉強しました」 -> Skill Adobe Illustrator, experience Illustratorの学習, detail Adobe Illustratorを30分間学習した, duration 30. 「今日は30分ランニングしました」 -> Skill ランニング, experience 30分ランニング. 「今日は1時間APIについて学びました」 -> Skill API, experience APIの学習, duration 60, no question.
    """

    /// Split only at sentence boundaries, preserving every character. An
    /// indivisible oversized sentence requires the person to split it.
    static func quickChunks(_ text: String, limit: Int = 900, maxChunks: Int = 8) -> [String]? {
        guard limit > 0, maxChunks > 0 else { return nil }
        var chunks: [String] = []
        var remaining = text[...]
        while remaining.count > limit {
            let boundary = remaining.index(remaining.startIndex, offsetBy: limit)
            let prefix = remaining[..<boundary]
            guard let split = prefix.lastIndex(where: { "。！？!?\n".contains($0) }) else { return nil }
            let end = remaining.index(after: split)
            chunks.append(String(remaining[..<end]))
            guard chunks.count < maxChunks else { return nil }
            remaining = remaining[end...]
        }
        if !remaining.isEmpty { chunks.append(String(remaining)) }
        guard !chunks.isEmpty else { return nil }
        var separated: [String] = []
        for chunk in chunks {
            let parts = actionSegments(in: chunk)
            let normalized: (String) -> String = { $0.filter { !$0.isWhitespace && !$0.isPunctuation } }
            if (2...4).contains(parts.count) && parts.allSatisfy(chunk.contains) && normalized(parts.joined()) == normalized(chunk) {
                separated.append(contentsOf: parts)
            } else { separated.append(chunk) }
        }
        return separated.count <= maxChunks ? separated : chunks
    }

    static func estimatedTokens(_ text: String) -> Int {
        let ascii = text.utf8.filter { $0 < 128 }.count
        let other = text.unicodeScalars.filter { $0.value >= 128 }.count
        return (ascii + 2) / 3 + other
    }

    static func isClearlySingleAction(_ text: String) -> Bool {
        let verbs = ["調査", "勉強", "学習", "学び", "学ん", "ランニング", "走り", "走っ", "プレゼン", "現像", "作っ", "読み", "読ん", "練習", "挑戦", "撮影"]
        let matched = verbs.filter { text.localizedCaseInsensitiveContains($0) }
        let interior = String(text.trimmingCharacters(in: .whitespacesAndNewlines).dropLast())
        guard matched.count == 1 && !interior.contains(where: { "。、,！？!?\n".contains($0) }) && !["そして", "その後", "しながら", "したり"].contains(where: text.contains) else { return false }
        if ["調査", "勉強", "学習", "学び", "学ん"].contains(matched[0]) {
            var subject = text
            for word in ["一昨日", "おととい", "昨日", "きのう", "今日", "きょう", "先週", "について", "しました", "しました。", "した", "ました", "です", "こと", "何か", "なにか", matched[0]] { subject = subject.replacingOccurrences(of: word, with: "") }
            subject = subject.replacingOccurrences(of: #"[0-9０-９一二三四五六七八九]+\s*(?:時間半|時間|分間|分)"#, with: "", options: .regularExpression)
            subject = subject.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
            if subject.isEmpty || ["を", "は", "が"].contains(subject) { return false }
        }
        return true
    }

    static func isCompletedFragment(_ text: String, in original: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needsActionClarification(trimmed), !["予定", "つもり", "したい", "たいです"].contains(where: trimmed.contains),
              hasExplicitCompletedAction(original) else { return false }
        return trimmed.hasSuffix("し") || trimmed.hasSuffix("り") || trimmed.hasSuffix("て")
    }

    static func quickGrowthTypes(_ text: String) -> [String] {
        let groups: [(String, [String])] = [
            ("Learning", ["調査", "勉強", "学習", "学び", "学ん"]),
            ("Practice", ["練習", "走り", "走っ", "プレゼン", "撮影", "現像", "作っ"]),
            ("Challenge", ["挑戦", "初めて"]),
            ("Achievement", ["達成", "完成", "完了"]),
            ("Improvement", ["改善", "前より"]),
            ("Continuation", ["続け", "継続"]),
            ("Reflection", ["振り返", "気づ"])
        ]
        return groups.compactMap { name, words in words.contains(where: text.contains) ? name : nil }
    }

    static func quickContext(world: GrowthWorld, input: String, selectedID: String?, compact: Bool = false) -> (domains: [GrowthDomain], skills: [GrowthSkill]) {
        let domains = world.orderedDomains
        let normalized = input.folding(options: [.caseInsensitive, .widthInsensitive], locale: Locale(identifier: "ja_JP"))
        let directlyRelevant = world.skills.filter { skill in
            let key = GrowthWorld.normalizedSkillName(skill.name).folding(options: [.caseInsensitive, .widthInsensitive], locale: Locale(identifier: "ja_JP"))
            if !key.isEmpty && normalized.contains(key) { return true }
            if GrowthWorld.matches(key, "Adobe Illustrator") && normalized.contains("illustrator") { return true }
            if GrowthWorld.matches(key, "ランニング") && normalized.contains("ジョギング") { return true }
            if GrowthWorld.matches(key, "ランニング") && normalized.contains("走") { return true }
            return false
        }
        let cap = compact ? 4 : 12
        let skills = Array(directlyRelevant.prefix(cap))
        return (Array(domains.prefix(8)), skills)
    }

    static func currentUserInput<T>(from messages: [T], isBoundary: (T) -> Bool, isUser: (T) -> Bool, text: (T) -> String) -> String {
        let start = messages.lastIndex(where: isBoundary).map { messages.index(after: $0) } ?? messages.startIndex
        return messages[start...].filter(isUser).map(text).joined(separator: "\n")
    }

    static func hasExplicitCompletedAction(_ text: String) -> Bool {
        let markers = ["調査しました", "調査した", "学びました", "学んだ", "勉強しました", "勉強した", "学習しました", "学習した", "走りました", "走った", "ランニングしました", "プレゼンしました", "プレゼンした", "練習しました", "練習した", "作りました", "作った", "挑戦しました", "挑戦した", "完成しました", "完成した"]
        let filtered = ["勉強したい", "学習したい", "練習したい", "挑戦したい", "調査したい", "プレゼンしたい", "ランニングしたい"].reduce(text) { $0.replacingOccurrences(of: $1, with: "") }
        return markers.contains(where: filtered.contains)
    }

    static func needsActionClarification(_ text: String) -> Bool {
        let wishes = ["したい", "やりたい", "学びたい", "勉強したい", "走りたい", "予定です", "つもりです"]
        return wishes.contains(where: text.contains) && !hasExplicitCompletedAction(text)
    }

    static func declinedPreviousAction(_ text: String) -> Bool {
        let parts = text.split(separator: "\n", omittingEmptySubsequences: true)
        guard parts.count > 1, let last = parts.last else { return false }
        let answer = last.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        return ["ない", "ありません", "まだ", "まだない", "まだありません", "まだです", "特にない"].contains(answer)
    }

    static func isCurrentSource(_ excerpt: String, input: String) -> Bool {
        let excerpt = excerpt.trimmingCharacters(in: .whitespacesAndNewlines)
        return !excerpt.isEmpty && input.contains(excerpt)
    }

    static func sameCandidateSource(_ lhs: String, skill lhsSkill: String, _ rhs: String, skill rhsSkill: String) -> Bool {
        !lhs.isEmpty && !rhs.isEmpty && GrowthWorld.matches(lhsSkill, rhsSkill) && (GrowthWorld.matches(lhs, rhs) || lhs.contains(rhs) || rhs.contains(lhs))
    }

    /// Conservative segmentation for the offline path: context-only clauses
    /// remain with the preceding action instead of becoming extra records.
    static func actionSegments(in text: String) -> [String] {
        let normalized = text.replacingOccurrences(of: "、帰ってから", with: "。帰ってから")
            .replacingOccurrences(of: "、それから", with: "。それから")
            .replacingOccurrences(of: "、その後", with: "。その後")
            .replacingOccurrences(of: "、夜", with: "。夜")
            .replacingOccurrences(of: "、午後", with: "。午後")
            .replacingOccurrences(of: "、朝", with: "。朝")
        let markers = ["勉強", "学習", "学ん", "練習", "試し", "走", "ランニング", "作っ", "撮影", "現像", "発表", "プレゼン", "挑戦", "続", "study", "learn", "practice", "run", "tried"]
        var segments: [String] = []
        for item in normalized.split(whereSeparator: { "。！？!?\n".contains($0) }) {
            let part = String(item).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !part.isEmpty else { continue }
            if !segments.isEmpty && !markers.contains(where: part.lowercased().contains) {
                segments[segments.count - 1] += "。" + part
            } else if !segments.contains(where: { GrowthWorld.matches($0, part) }) {
                segments.append(part)
            }
        }
        return segments
    }

    static func occurrence(in text: String, relativeTo now: Date = .now, calendar: Calendar = .current) -> Date? {
        if text.contains("先週") {
            guard let interval = calendar.dateInterval(of: .weekOfYear, for: now),
                  let lastWeek = calendar.date(byAdding: .weekOfYear, value: -1, to: interval.start) else { return nil }
            let weekdays = [("日曜日", 1), ("月曜日", 2), ("火曜日", 3), ("水曜日", 4), ("木曜日", 5), ("金曜日", 6), ("土曜日", 7), ("日曜", 1), ("月曜", 2), ("火曜", 3), ("水曜", 4), ("木曜", 5), ("金曜", 6), ("土曜", 7)]
            let found = Set(weekdays.filter { text.contains($0.0) }.map(\.1))
            guard found.count == 1, let weekday = found.first,
                  !["昨日", "きのう", "一昨日", "おととい", "今日", "きょう"].contains(where: text.contains) else { return nil }
            let firstWeekday = calendar.component(.weekday, from: lastWeek)
            return calendar.date(byAdding: .day, value: (weekday - firstWeekday + 7) % 7, to: lastWeek)
        }
        let offsets = [("一昨日", -2), ("おととい", -2), ("昨日", -1), ("きのう", -1), ("今日", 0), ("きょう", 0)]
        var remaining = text
        var matches: [(String, Int)] = []
        for entry in offsets where remaining.contains(entry.0) {
            matches.append(entry)
            remaining = remaining.replacingOccurrences(of: entry.0, with: "")
        }
        guard matches.count == 1 else { return nil }
        return calendar.date(byAdding: .day, value: matches[0].1, to: calendar.startOfDay(for: now))
    }

    static func duration(in text: String) -> Int? {
        var normalized = text.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? text
        let kanji = ["一": "1", "二": "2", "三": "3", "四": "4", "五": "5", "六": "6", "七": "7", "八": "8", "九": "9"]
        for (word, number) in kanji {
            normalized = normalized.replacingOccurrences(of: word + "時間", with: number + "時間")
        }
        let pattern = #"(\d{1,3})\s*(時間|分|minutes?|mins?)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return nil }
        let matches = regex.matches(in: normalized, range: NSRange(normalized.startIndex..., in: normalized))
        guard !matches.isEmpty, matches.count <= 2 else { return nil }
        func parts(_ match: NSTextCheckingResult) -> (Int, String)? {
            guard let number = Range(match.range(at: 1), in: normalized), let unit = Range(match.range(at: 2), in: normalized), let value = Int(normalized[number]), value > 0 else { return nil }
            return (value, String(normalized[unit]).lowercased())
        }
        guard let first = parts(matches[0]) else { return nil }
        var minutes = first.1 == "時間" ? first.0 * 60 : first.0
        if matches.count == 2 {
            guard first.1 == "時間", let second = parts(matches[1]), second.1 == "分", second.0 < 60,
                  let between = Range(NSRange(location: NSMaxRange(matches[0].range), length: matches[1].range.location - NSMaxRange(matches[0].range)), in: normalized),
                  normalized[between].trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
            minutes += second.0
        } else if first.1 == "時間", let end = Range(matches[0].range, in: normalized)?.upperBound,
                  normalized[end...].trimmingCharacters(in: .whitespaces).hasPrefix("半") {
            minutes += 30
        }
        return (1...1440).contains(minutes) ? minutes : nil
    }

    static func verifiedDuration(modelMinutes: Int, source: String) -> Int? {
        guard let local = duration(in: source) else { return nil }
        if modelMinutes == 0 || modelMinutes == local { return local }
        let normalized = source.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? source
        if modelMinutes > 0 && normalized.contains("\(modelMinutes)時間") && (local == modelMinutes * 60 || (normalized.contains("\(modelMinutes)時間半") && local == modelMinutes * 60 + 30)) { return local }
        return nil
    }

    static func needsExactPastDate(_ text: String, relativeTo now: Date = .now, calendar: Calendar = .current) -> Bool {
        text.contains("先週") && occurrence(in: text, relativeTo: now, calendar: calendar) == nil
    }

    static func containsRelativeDate(_ text: String) -> Bool {
        ["一昨日", "おととい", "昨日", "きのう", "今日", "きょう", "先週"].contains(where: text.contains)
    }

    static func matchingSkill(_ proposed: String, in skills: [GrowthSkill]) -> GrowthSkill? {
        func key(_ value: String) -> String {
            let normalized = GrowthWorld.normalizedSkillName(value).folding(options: [.caseInsensitive, .widthInsensitive], locale: Locale(identifier: "ja_JP"))
                .replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "　", with: "")
            switch normalized {
            case "illustrator", "adobeillustrator": return "adobeillustrator"
            case "ジョギング", "ランニング": return "ランニング"
            default: return normalized
            }
        }
        return skills.first { key($0.name) == key(proposed) }
    }

    static func cleanedDetail(_ value: String) -> String {
        var result = value.trimmingCharacters(in: .whitespacesAndNewlines)
        result = result.replacingOccurrences(of: "時間間", with: "時間").replacingOccurrences(of: "分間間", with: "分間")
        if result.hasPrefix("今日は") { result.removeFirst(3) }
        for (ending, replacement) in [("しました。", "した。"), ("しました", "した。"), ("行いました。", "行った。"), ("行いました", "行った。")] where result.hasSuffix(ending) {
            result = String(result.dropLast(ending.count)) + replacement
            break
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func completedFragmentDetail(_ value: String) -> String {
        var result = value.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        guard !result.isEmpty else { return "" }
        for (ending, replacement) in [("走る", "走った"), ("走り", "走った"), ("行う", "行った"), ("プレゼンし", "プレゼンした"), ("をする", "をした")] where result.hasSuffix(ending) {
            result = String(result.dropLast(ending.count)) + replacement
            break
        }
        return result + "。"
    }

    static func cleanedTitle(_ value: String) -> String {
        var result = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if result.hasPrefix("今日は") { result.removeFirst(3) }
        result = result.replacingOccurrences(of: #"(?:を|について)?(?:[0-9０-９]+分)?勉強しました[。]?$"#, with: "の学習", options: .regularExpression)
        result = result.replacingOccurrences(of: #"(?:を|について)?調査しました[。]?$"#, with: "の調査", options: .regularExpression)
        return result.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
    }

    static func specificSkill(_ proposed: String, source: String) -> String {
        if GrowthWorld.matches(proposed, "Illustrator"), let range = source.range(of: "Adobe Illustrator", options: .caseInsensitive) { return String(source[range]) }
        if proposed.hasSuffix("の学習") {
            let base = String(proposed.dropLast("の学習".count))
            if !base.isEmpty && source.localizedCaseInsensitiveContains(base) { return base }
        }
        if ["運動", "健康", "走る"].contains(where: { GrowthWorld.matches($0, proposed) }) && (source.contains("走") || source.contains("ランニング")) { return "ランニング" }
        guard ["学習", "勉強"].contains(where: { GrowthWorld.matches($0, proposed) }), !source.contains("と") else { return proposed }
        guard let regex = try? NSRegularExpression(pattern: #"(?<![A-Za-z0-9])(?:Adobe\s+)?[A-Za-z][A-Za-z0-9.+#-]*(?:\s+[A-Za-z][A-Za-z0-9.+#-]*)?"#) else { return proposed }
        let matches = regex.matches(in: source, range: NSRange(source.startIndex..., in: source)).compactMap { Range($0.range, in: source).map { String(source[$0]) } }
        return matches.count == 1 ? matches[0] : proposed
    }

    /// These checks catch contradictions that can be verified locally; they do
    /// not claim to prove the semantic correctness of an AI paraphrase.
    static func candidateIsPlausible(title: String, detail: String, skill: String, source: String, modelMinutes: Int, durationSource: String, dateSource: String? = nil, allowShortFaithfulDetail: Bool = false) -> Bool {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let detail = detail.trimmingCharacters(in: .whitespacesAndNewlines)
        let skill = skill.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, title.count <= 45, !detail.isEmpty, detail.count <= 240,
              !skill.isEmpty, skill.count <= 40, modelMinutes >= 0 else { return false }
        if ["調査", "学習", "勉強", "成長", "経験", "記録", "行動"].contains(where: { GrowthWorld.matches($0, title) }) { return false }
        if ["しました", "しました。", "だった", "です。", "ます。"].contains(where: title.contains) { return false }
        guard detail.split(whereSeparator: { "。！？!?".contains($0) }).count <= 2 else { return false }
        let invalidSkill = #"([0-9０-９]+\s*(分|時間|minutes?|hours?)|昨日|今日|一昨日|先週|しました|勉強した|学習した)"#
        guard skill.range(of: invalidSkill, options: .regularExpression) == nil else { return false }
        let cleanedSource = source.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleanedSource.count >= 70 && GrowthWorld.matches(cleanedSource, detail) { return false }
        let normalizedForCopy: (String) -> String = { $0.filter { !$0.isWhitespace && !$0.isPunctuation } }
        if cleanedSource.count >= 12 && normalizedForCopy(cleanedSource) == normalizedForCopy(detail) && !(allowShortFaithfulDetail && cleanedSource.count < 70) { return false }
        for marker in ["料金", "手数料", "利用方法", "機能", "特徴", "特典", "基本", "仕事", "完成", "完了", "成功", "初めて", "練習", "挑戦", "チャレンジ", "健康を維持", "自信", "技術を磨"] where (title + detail).contains(marker) && !durationSource.contains(marker) && !source.contains(marker) { return false }
        if (title + detail).contains("比較") && !["比較", "比べ", "違い"].contains(where: durationSource.contains) { return false }
        let localDuration = duration(in: durationSource)
        if modelMinutes > 0 && verifiedDuration(modelMinutes: modelMinutes, source: durationSource) == nil {
            if localDuration != nil || duration(in: title + " " + detail) != nil { return false }
        }
        func numbers(_ text: String) -> [Int] {
            let normalized = text.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? text
            guard let regex = try? NSRegularExpression(pattern: #"\d+"#) else { return [] }
            return regex.matches(in: normalized, range: NSRange(normalized.startIndex..., in: normalized)).compactMap {
                Range($0.range, in: normalized).flatMap { Int(normalized[$0]) }
            }
        }
        var allowed = Set(numbers(durationSource) + numbers(source))
        if let localDuration { allowed.insert(localDuration) }
        guard numbers(title + " " + detail).allSatisfy({ allowed.contains($0) }) else { return false }
        let dayWords = [["一昨日", "おととい"], ["昨日", "きのう"], ["今日", "きょう"], ["先週"]]
        let dateSource = dateSource ?? durationSource
        for synonyms in dayWords where synonyms.contains(where: { (title + detail).contains($0) }) {
            guard synonyms.contains(where: dateSource.contains) else { return false }
        }
        if let sourceDate = occurrence(in: dateSource), let outputDate = occurrence(in: title + detail),
           !Calendar.current.isDate(sourceDate, inSameDayAs: outputDate) { return false }
        if ["約", "くらい", "ぐらい", "ほど", "およそ"].contains(where: durationSource.contains) {
            if localDuration != nil && duration(in: detail) != nil {
                guard ["約", "くらい", "ぐらい", "ほど", "およそ"].contains(where: detail.contains) else { return false }
            }
        }
        return true
    }
}

struct GrowthWorldStore {
    let url: URL
    func load() throws -> GrowthWorld {
        guard FileManager.default.fileExists(atPath: url.path) else { return GrowthWorld() }
        var world = try JSONDecoder().decode(GrowthWorld.self, from: Data(contentsOf: url))
        try world.validate()
        if world.mergeDuplicateSkills() { try save(world) }
        return world
    }
    func save(_ world: GrowthWorld) throws {
        try world.validate()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(world).write(to: url, options: .atomic)
    }
}
