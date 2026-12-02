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

struct GrowthEvidence: Identifiable, Codable, Equatable {
    let id: String
    let skillId: String
    /// A compact name for what happened. It is intentionally separate from
    /// the Skill so a repeated Skill can still hold many distinct memories.
    var title: String
    var text: String
    let date: Date
    /// Photo attachments are intentionally represented as a count for now. The
    /// world only needs to know that a memory was enriched; the original image
    /// stays in Photos and never gets written into the world JSON.
    var photoCount: Int
    /// Energy is stored with the evidence so future balancing changes never
    /// erase or silently rewrite progress a person already earned.
    var energyValue: Int

    init(id: String, skillId: String, title: String = "", text: String, date: Date, photoCount: Int = 0, energyValue: Int = 18) {
        self.id = id
        self.skillId = skillId
        self.title = title
        self.text = text
        self.date = date
        self.photoCount = photoCount
        self.energyValue = energyValue
    }

    private enum CodingKeys: String, CodingKey {
        case id, skillId, title, text, date, photoCount, energyValue
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        skillId = try container.decode(String.self, forKey: .skillId)
        text = try container.decode(String.self, forKey: .text)
        // Worlds saved before titles remain completely readable. Their Skill
        // remains the best compact label available for the older memory.
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        date = try container.decode(Date.self, forKey: .date)
        // Existing v1 worlds predate photoCount, so keep them readable.
        photoCount = try container.decodeIfPresent(Int.self, forKey: .photoCount) ?? 0
        // Existing records become part of the first cycle instead of losing
        // their history when the Energy system is introduced.
        energyValue = try container.decodeIfPresent(Int.self, forKey: .energyValue)
            ?? Self.defaultEnergy(photoCount: photoCount, isNewSkill: false)
    }

    static func defaultEnergy(photoCount: Int, isNewSkill: Bool) -> Int {
        18 + min(max(photoCount, 0), 3) * 2 + (isNewSkill ? 8 : 0)
    }
}

struct GrowthDraft: Identifiable {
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

    init(id: String = UUID().uuidString, domainId: String? = nil, domainName: String = "", islandStyle: IslandStyle = .generic, experienceTitle: String = "", skillName: String = "", evidenceText: String, photoCount: Int = 0) {
        self.id = id
        self.domainId = domainId
        self.domainName = domainName
        self.islandStyle = islandStyle
        self.experienceTitle = experienceTitle
        self.skillName = skillName
        self.evidenceText = evidenceText
        self.photoCount = photoCount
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
        let skillName = draft.skillName.trimmingCharacters(in: .whitespacesAndNewlines)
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
        if let existing = next.skills.first(where: { $0.domainId == domainId && Self.matches($0.name, skillName) }) {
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
            date: date,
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

    /// Facts for a reflection are always calculated locally from the saved
    /// world. AI may later describe these changes, but it never gets to invent
    /// the numbers, islands, levels, or skills shown to the person.
    func reflectionFacts(
        from requestedStart: Date,
        to requestedEnd: Date = .now,
        domainID: String? = nil,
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
        let all = evidence
            .filter { scopedSkillIDs.contains($0.skillId) && $0.date <= end }
            .sorted { $0.date > $1.date }
        let current = all.filter { $0.date >= start }
        let previous = all.filter { $0.date >= previousStart && $0.date < start }
        let before = all.filter { $0.date < start }

        let domainIDs = Set(scopedSkills.map(\.domainId))
        let changes = orderedDomains.compactMap { domain -> GrowthReflectionDomainChange? in
            guard domainIDs.contains(domain.id) else { return nil }
            let skillsInDomain = scopedSkills.filter { $0.domainId == domain.id }
            let ids = Set(skillsInDomain.map(\.id))
            let currentItems = current.filter { ids.contains($0.skillId) }
            let beforeItems = before.filter { ids.contains($0.skillId) }
            let allItems = all.filter { ids.contains($0.skillId) }
            guard !currentItems.isEmpty else { return nil }

            let previousSkillIDs = Set(beforeItems.map(\.skillId))
            let newSkillNames = skillsInDomain
                .filter { skill in
                    !previousSkillIDs.contains(skill.id) && currentItems.contains(where: { $0.skillId == skill.id })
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
        let activeDomains = changes.map(\.domainName)
        return GrowthReflectionFacts(
            start: start,
            end: end,
            totalEvidenceCount: current.count,
            previousEvidenceCount: previous.count,
            activeDayCount: Set(current.map { calendar.startOfDay(for: $0.date) }).count,
            previousActiveDayCount: Set(previous.map { calendar.startOfDay(for: $0.date) }).count,
            activeDomains: activeDomains,
            newGrowthDirections: Array(newSkillNames.prefix(8)),
            domainChanges: changes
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

    var hasChanges: Bool { totalEvidenceCount > 0 }
    var frequencyDelta: Int { activeDayCount - previousActiveDayCount }
}

struct GrowthWorldStore {
    let url: URL
    func load() throws -> GrowthWorld {
        guard FileManager.default.fileExists(atPath: url.path) else { return GrowthWorld() }
        let world = try JSONDecoder().decode(GrowthWorld.self, from: Data(contentsOf: url))
        try world.validate()
        return world
    }
    func save(_ world: GrowthWorld) throws {
        try world.validate()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(world).write(to: url, options: .atomic)
    }
}
