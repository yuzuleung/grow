import SwiftUI
import UIKit
import UserNotifications

enum GrowPurpose: String, Codable, CaseIterable, Identifiable {
    case noticeGrowth
    case regainConfidence
    case preserveLearning
    case reflectCareer
    case growHobbies
    case keepGoing
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .noticeGrowth: return "自分の成長に気づきたい"
        case .regainConfidence: return "自信を取り戻したい"
        case .preserveLearning: return "学びを残したい"
        case .reflectCareer: return "仕事やキャリアを振り返りたい"
        case .growHobbies: return "趣味や好きなことの成長を見たい"
        case .keepGoing: return "これから続けるきっかけがほしい"
        case .other: return "その他"
        }
    }
}

struct GrowProfile: Codable, Equatable {
    var name: String = "Yuzu"
    /// A lightweight first-use name. `name` remains for compatibility with
    /// the existing Profile editor, and stays in sync with this field.
    var nickname: String?
    var purposes: [GrowPurpose] = []
    var createdAt: Date?
    /// A compact, local-only avatar. It lives with the profile on this device
    /// and is never part of the GrowthWorld record or sent to AI.
    var avatarData: Data?
    var bio: String = ""
    var age: Int?
    var gender: String?
    var interests: String?
    var occupation: String?
    var defaultIslandStyle: IslandStyle = .generic
    var dailyPromptEnabled: Bool = true
    /// A small intention the person can set for the next morning. It is shown
    /// in the local 8:00 reminder and in the first in-app prompt of the day.
    var todayOneGoal: String?
    /// The app UI remains Japanese; this only controls the language used by
    /// model-written organization, letters, and conversation.
    var aiOutputLanguage: AIOutputLanguage = .automatic

    init() {}

    private enum CodingKeys: String, CodingKey {
        case name, nickname, purposes, createdAt, avatarData, bio, age, gender, interests, occupation
        case defaultIslandStyle, dailyPromptEnabled, todayOneGoal, aiOutputLanguage
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "Yuzu"
        nickname = try container.decodeIfPresent(String.self, forKey: .nickname)
        purposes = try container.decodeIfPresent([GrowPurpose].self, forKey: .purposes) ?? []
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt)
        avatarData = try container.decodeIfPresent(Data.self, forKey: .avatarData)
        bio = try container.decodeIfPresent(String.self, forKey: .bio) ?? ""
        age = try container.decodeIfPresent(Int.self, forKey: .age)
        gender = try container.decodeIfPresent(String.self, forKey: .gender)
        interests = try container.decodeIfPresent(String.self, forKey: .interests)
        occupation = try container.decodeIfPresent(String.self, forKey: .occupation)
        defaultIslandStyle = try container.decodeIfPresent(IslandStyle.self, forKey: .defaultIslandStyle) ?? .generic
        dailyPromptEnabled = try container.decodeIfPresent(Bool.self, forKey: .dailyPromptEnabled) ?? true
        todayOneGoal = try container.decodeIfPresent(String.self, forKey: .todayOneGoal)
        aiOutputLanguage = try container.decodeIfPresent(AIOutputLanguage.self, forKey: .aiOutputLanguage) ?? .automatic
    }
}

/// A generated letter is a local snapshot, not a live dashboard. Keeping it
/// lets someone return to last week's or last month's wording even after new
/// records have appeared in the world.
struct SavedAILetter: Identifiable, Codable, Equatable {
    let id: String
    let scopeRawValue: String
    let domainID: String?
    /// The setting chosen when this snapshot was written. Optional so letters
    /// saved by earlier builds remain readable after this migration.
    let outputLanguageRawValue: String?
    let periodStart: Date
    let periodEnd: Date
    let createdAt: Date
    let opening: String
    let changes: String
    let remember: String
    let nextStep: String
    let usedAI: Bool
    /// Read state belongs to the saved letter itself. Home and an Island both
    /// render this same object, so opening it in either place clears both dots.
    var readAt: Date?

    init(
        scopeRawValue: String,
        domainID: String?,
        outputLanguage: AIOutputLanguage,
        periodStart: Date,
        periodEnd: Date,
        letter: GrowthLetter,
        createdAt: Date = .now
    ) {
        self.scopeRawValue = scopeRawValue
        self.domainID = domainID
        outputLanguageRawValue = outputLanguage.rawValue
        self.periodStart = periodStart
        self.periodEnd = periodEnd
        self.createdAt = createdAt
        opening = letter.opening
        changes = letter.changes
        remember = letter.remember
        nextStep = letter.nextStep
        usedAI = letter.usedAI
        readAt = nil
        id = Self.makeID(
            scopeRawValue: scopeRawValue,
            domainID: domainID,
            outputLanguageRawValue: outputLanguage.rawValue,
            periodStart: periodStart
        )
    }

    var letter: GrowthLetter {
        GrowthLetter(opening: opening, changes: changes, remember: remember, nextStep: nextStep, usedAI: usedAI)
    }

    var scope: AILetterScope {
        AILetterScope(rawValue: scopeRawValue) ?? .today
    }

    static func makeID(
        scopeRawValue: String,
        domainID: String?,
        outputLanguageRawValue: String? = nil,
        periodStart: Date
    ) -> String {
        "\(scopeRawValue)|\(domainID ?? "world")|\(outputLanguageRawValue ?? "legacy")|\(Int(periodStart.timeIntervalSince1970))"
    }
}

@MainActor
final class GrowAppState: ObservableObject {
    @Published private(set) var world = GrowthWorld()
    @Published private(set) var lastEvidenceID: String?
    @Published var storageError: String?
    @Published var recordText = ""
    @Published private(set) var profile: GrowProfile
    @Published private(set) var savedLetters: [SavedAILetter]
    private var loadFailed = false
    private let dailyPromptSeenDateKey = "grow.dailyPromptSeenDate"
    private let firstPromptSeenDateKey = "grow.firstPromptSeenDate"
    private let starterOnboardingCompletedKey = "grow.starterOnboardingCompleted.v1"
    private let profileKey = "grow.profile.v1"
    private let lettersKey = "grow.aiLetters.v1"
    private let store: GrowthWorldStore

    init() {
        profile = Self.loadProfile(key: profileKey)
        savedLetters = Self.loadLetters(key: lettersKey)
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        store = GrowthWorldStore(url: directory.appendingPathComponent("Grow/world-v1.json"))
        do { world = try store.load() }
        catch {
            loadFailed = true
            storageError = L10n.string("phase1.error.load")
        }

        // Existing worlds should never be interrupted by the first-run picker.
        // Persist this migration so that deleting every island later does not
        // unexpectedly bring the starter flow back.
        if !world.domains.isEmpty {
            UserDefaults.standard.set(true, forKey: starterOnboardingCompletedKey)
        }
        GrowReminderScheduler.sync(
            isEnabled: profile.dailyPromptEnabled,
            todayOneGoal: profile.todayOneGoal
        )
    }

    /// Canvas must never read or overwrite the person's local world. Preview
    /// hosts supply an in-memory example world and a throwaway store instead.
    init(previewWorld: GrowthWorld, previewProfile: GrowProfile) {
        profile = previewProfile
        savedLetters = []
        world = previewWorld
        lastEvidenceID = previewWorld.evidence.sorted { $0.date > $1.date }.first?.id
        store = GrowthWorldStore(
            url: FileManager.default.temporaryDirectory
                .appendingPathComponent("Grow-Canvas-\(UUID().uuidString).json")
        )
    }

    var shouldShowStarterOnboarding: Bool {
        !loadFailed && world.domains.isEmpty && !UserDefaults.standard.bool(forKey: starterOnboardingCompletedKey)
    }

    var shouldShowFirstUsePersonalization: Bool {
        shouldShowStarterOnboarding && profile.createdAt == nil
    }

    var recommendedRecordDirections: [RecordDirectionSuggestion] {
        world.orderedDomains.sorted {
            (world.evidence(for: $0.id).first?.date ?? $0.createdAt) > (world.evidence(for: $1.id).first?.date ?? $1.createdAt)
        }.prefix(4).map {
            RecordDirectionSuggestion(id: $0.id, title: $0.name, icon: $0.islandStyle.icon)
        }
    }

    var shouldShowFirstOpenPrompt: Bool {
        profile.dailyPromptEnabled && UserDefaults.standard.string(forKey: firstPromptSeenDateKey) != Self.todayKey
    }

    var shouldShowDailyOpenPrompt: Bool {
        profile.dailyPromptEnabled &&
            UserDefaults.standard.string(forKey: firstPromptSeenDateKey) == Self.todayKey &&
            UserDefaults.standard.string(forKey: dailyPromptSeenDateKey) != Self.todayKey
    }

    func markFirstOpenPromptSeen() {
        UserDefaults.standard.set(Self.todayKey, forKey: firstPromptSeenDateKey)
    }
    func markDailyOpenPromptSeen() {
        UserDefaults.standard.set(Self.todayKey, forKey: dailyPromptSeenDateKey)
    }

    func completeStarterOnboarding(with seeds: [StarterIslandSeed]) throws {
        guard !seeds.isEmpty else { throw WorldError.emptyName }

        // The picker is only shown for an empty world. If another scene has
        // already created an island, simply finish the one-time migration.
        if world.domains.isEmpty {
            try update { world in
                for seed in seeds {
                    try world.addDomain(name: seed.name, style: seed.style)
                }
            }
        }
        UserDefaults.standard.set(true, forKey: starterOnboardingCompletedKey)
    }

    func completeFirstUsePersonalization(nickname: String, purposes: [GrowPurpose]) {
        let trimmed = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var next = profile
        next.name = trimmed
        next.nickname = trimmed
        next.purposes = purposes
        next.createdAt = .now
        profile = next
        saveProfile()
    }

    func updateProfile(
        name: String,
        bio: String,
        age: String = "",
        gender: String = "",
        interests: String = "",
        occupation: String = ""
    ) {
        var next = profile
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        next.name = trimmedName.isEmpty ? "Yuzu" : trimmedName
        next.nickname = next.name
        next.bio = bio.trimmingCharacters(in: .whitespacesAndNewlines)
        next.age = Int(age.trimmingCharacters(in: .whitespacesAndNewlines))
        next.gender = optionalProfileText(gender)
        next.interests = optionalProfileText(interests)
        next.occupation = optionalProfileText(occupation)
        profile = next
        saveProfile()
    }

    func updateAvatar(data: Data?) {
        var next = profile
        next.avatarData = data.flatMap(Self.compactAvatarData)
        profile = next
        saveProfile()
    }

    private func optionalProfileText(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    func updatePersonalization(defaultIslandStyle: IslandStyle) {
        var next = profile
        next.defaultIslandStyle = defaultIslandStyle
        profile = next
        saveProfile()
    }

    func setDailyPromptEnabled(_ isEnabled: Bool) {
        var next = profile
        next.dailyPromptEnabled = isEnabled
        profile = next
        saveProfile()
        GrowReminderScheduler.sync(isEnabled: isEnabled, todayOneGoal: next.todayOneGoal)
    }

    func setTodayOneGoal(_ goal: String) {
        var next = profile
        let trimmed = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        next.todayOneGoal = trimmed.isEmpty ? nil : trimmed
        profile = next
        saveProfile()
        GrowReminderScheduler.sync(isEnabled: next.dailyPromptEnabled, todayOneGoal: next.todayOneGoal)
    }

    func setAIOutputLanguage(_ language: AIOutputLanguage) {
        var next = profile
        next.aiOutputLanguage = language
        profile = next
        saveProfile()
    }

    func savedLetter(
        scopeRawValue: String,
        domainID: String?,
        outputLanguage: AIOutputLanguage,
        periodStart: Date
    ) -> SavedAILetter? {
        let id = SavedAILetter.makeID(
            scopeRawValue: scopeRawValue,
            domainID: domainID,
            outputLanguageRawValue: outputLanguage.rawValue,
            periodStart: periodStart
        )
        if let matching = savedLetters.first(where: { $0.id == id && $0.usedAI }) {
            return matching
        }
        // The previous build saved Japanese letters before this language field
        // existed. Keep them visible for the default automatic setting.
        guard outputLanguage == .automatic else { return nil }
        return savedLetters.first {
            $0.scopeRawValue == scopeRawValue &&
            $0.domainID == domainID &&
            $0.outputLanguageRawValue == nil &&
            $0.usedAI &&
            abs($0.periodStart.timeIntervalSince(periodStart)) < 1
        }
    }

    func saveLetter(
        scopeRawValue: String,
        domainID: String?,
        outputLanguage: AIOutputLanguage,
        periodStart: Date,
        periodEnd: Date,
        letter: GrowthLetter
    ) {
        let saved = SavedAILetter(
            scopeRawValue: scopeRawValue,
            domainID: domainID,
            outputLanguage: outputLanguage,
            periodStart: periodStart,
            periodEnd: periodEnd,
            letter: letter
        )
        savedLetters.removeAll { $0.id == saved.id }
        savedLetters.append(saved)
        // A letter archive should feel enduring without becoming unbounded.
        if savedLetters.count > 240 {
            savedLetters.sort { $0.createdAt > $1.createdAt }
            savedLetters.removeLast(savedLetters.count - 240)
        }
        persistLetters()
    }

    var unreadLetterCount: Int {
        savedLetters.filter { $0.usedAI && $0.readAt == nil }.count
    }

    func unreadLetterCount(domainID: String) -> Int {
        savedLetters.filter { $0.usedAI && $0.domainID == domainID && $0.readAt == nil }.count
    }

    func markLetterRead(id: String) {
        guard let index = savedLetters.firstIndex(where: { $0.id == id }), savedLetters[index].readAt == nil else { return }
        savedLetters[index].readAt = .now
        persistLetters()
    }

    /// Once a day, create the deep reflections that can be shared by the
    /// global Home inbox and the matching Island inbox. No duplicate read
    /// state is created for either surface.
    func ensureTodayLetters() async {
        // A letter branded as AI must be written by the on-device model. When
        // the model is unavailable, do not save a local template as an AI
        // letter; the inbox simply waits until AI is available again.
        guard GrowthOrganizer.canUseAI else { return }
        let today = AILetterScope.today.dates(anchor: .now, profile: profile, world: world)
        let targets: [String?] = [nil] + world.orderedDomains
            .filter { !world.evidence(for: $0.id).filter { $0.date >= today.start && $0.date <= today.end }.isEmpty }
            .map(\.id)

        for domainID in targets {
            guard savedLetter(
                scopeRawValue: AILetterScope.today.rawValue,
                domainID: domainID,
                outputLanguage: profile.aiOutputLanguage,
                periodStart: today.start
            ) == nil else { continue }

            let facts = world.reflectionFacts(from: today.start, to: today.end, domainID: domainID)
            guard facts.hasChanges else { continue }
            let title = domainID.flatMap { world.domain(id: $0)?.name }.map { "\($0)の今日の手紙" } ?? "今日の手紙"
            let generated = await GrowthOrganizer.writeLetter(
                periodTitle: title,
                facts: facts,
                world: world,
                outputLanguagePreference: profile.aiOutputLanguage
            )
            guard !Task.isCancelled else { return }
            guard generated.usedAI else { continue }
            saveLetter(
                scopeRawValue: AILetterScope.today.rawValue,
                domainID: domainID,
                outputLanguage: profile.aiOutputLanguage,
                periodStart: today.start,
                periodEnd: today.end,
                letter: generated
            )
        }
    }

    func saveDomain(id: String?, name: String, style: IslandStyle) throws {
        try update { world in
            if let id { try world.updateDomain(id: id, name: name, style: style) }
            else { try world.addDomain(name: name, style: style) }
        }
    }
    func deleteDomain(id: String) throws {
        try update { $0.deleteDomain(id: id) }
    }
    func confirm(_ draft: GrowthDraft) throws {
        try update { try $0.confirm(draft) }
        lastEvidenceID = draft.id
        recordText = ""
    }

    private func update(_ change: (inout GrowthWorld) throws -> Void) throws {
        guard !loadFailed else { throw WorldError.invalidData }
        var next = world
        try change(&next)
        try store.save(next)
        world = next
    }

    private static var todayKey: String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }

    private static func loadProfile(key: String) -> GrowProfile {
        guard let data = UserDefaults.standard.data(forKey: key),
              var profile = try? JSONDecoder().decode(GrowProfile.self, from: data) else {
            return GrowProfile()
        }

        // Migrate the mistaken placeholder name introduced by an earlier build.
        if ["あゆみ", "Ayumi"].contains(profile.name.trimmingCharacters(in: .whitespacesAndNewlines)) {
            profile.name = "Yuzu"
        }
        return profile
    }

    private static func loadLetters(key: String) -> [SavedAILetter] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let letters = try? JSONDecoder().decode([SavedAILetter].self, from: data) else {
            return []
        }
        return letters
    }

    private func saveProfile() {
        guard let data = try? JSONEncoder().encode(profile) else { return }
        UserDefaults.standard.set(data, forKey: profileKey)
    }

    private func persistLetters() {
        guard let data = try? JSONEncoder().encode(savedLetters) else { return }
        UserDefaults.standard.set(data, forKey: lettersKey)
    }

    private static func compactAvatarData(_ data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let largestSide = max(image.size.width, image.size.height)
        let scale = min(1, 360 / max(largestSide, 1))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        let compressed = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return compressed.jpegData(compressionQuality: 0.82)
    }
}

struct RecordDirectionSuggestion: Identifiable {
    let id: String
    let title: String
    let icon: String
}

/// Schedules one quiet local reminder instead of treating every launch as a
/// record form. The notification text is regenerated whenever "今日のひとつ"
/// changes, so it always reflects the person's current intention.
private enum GrowReminderScheduler {
    private static let identifier = "grow.todayOne.morning"

    static func sync(isEnabled: Bool, todayOneGoal: String?) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard isEnabled else { return }

        center.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                    guard granted else { return }
                    schedule(center: center, todayOneGoal: todayOneGoal)
                }
            case .authorized, .provisional, .ephemeral:
                schedule(center: center, todayOneGoal: todayOneGoal)
            case .denied:
                break
            @unknown default:
                break
            }
        }
    }

    private static func schedule(center: UNUserNotificationCenter, todayOneGoal: String?) {
        let goal = todayOneGoal?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let content = UNMutableNotificationContent()
        if goal.isEmpty {
            content.title = "今日、ひとつだけやってみるなら？"
            content.body = "小さなことでも成長の一歩だよ！"
        } else {
            content.title = "おはよう！良い一日が始まるね！"
            content.body = "今日は「\(goal)」をやってみましょう。成長の一歩だよ！"
        }
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: DateComponents(hour: 8, minute: 0),
            repeats: true
        )
        center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }
}
