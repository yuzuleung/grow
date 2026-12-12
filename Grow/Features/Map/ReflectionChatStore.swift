import Foundation

/// A locally stored line in Mimo's daily reflection.  It deliberately lives
/// outside `GrowthWorld`: a conversation is private until its owner chooses
/// to turn part of it into Growth Evidence.
struct ReflectionChatMessage: Identifiable, Codable, Equatable {
    enum Role: String, Codable {
        case person
        case mimo
        case savedRecord
    }

    var id: String = UUID().uuidString
    var role: Role
    var text: String
    var photoCount: Int = 0
    var createdAt: Date = .now
    /// Older transcripts do not have this link; they remain readable by day.
    var evidenceID: String? = nil
    var attachmentIDs: [String]? = nil
}

struct ReflectionChatDay: Codable, Identifiable {
    var id: String { dayKey }
    var dayKey: String
    var messages: [ReflectionChatMessage]
    var summary: ReflectionSummary?
    var updatedAt: Date
    var pendingDrafts: [GrowthDraft]? = nil
    var pendingUsedAI: Bool? = nil
    var pendingReplyID: String? = nil
    /// Optional for transcripts written by earlier releases.
    var revision: Int? = nil
}

enum ReflectionChatStore {
    #if DEBUG
    private static var uiFailedSavedRecord = false
    #endif
    static var storageKey: String { DemoStorage.key("grow.reflection.chat.days.v1", scenario: DemoStorage.activeScenario) }

    static func dayKey(for date: Date = .now) -> String {
        let formatter = DateFormatter()
        formatter.calendar = .current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    static func load(dayKey: String, key: String? = nil) -> ReflectionChatDay {
        all(key: key).first { $0.dayKey == dayKey }
            ?? ReflectionChatDay(dayKey: dayKey, messages: [], summary: nil, updatedAt: .now)
    }

    enum SaveError: Error { case staleRevision }

    /// Called on the main actor: reject stale full-day snapshots before writing.
    @MainActor
    static func save(_ day: ReflectionChatDay, expectedRevision: Int, key: String? = nil) throws -> Int {
        #if DEBUG
        if Bundle.main.bundleIdentifier == "com.yuzu.Grow.uitest",
           ProcessInfo.processInfo.environment["GROW_UI_FAIL_CHAT_RECORD_ONCE"] == "1",
           !uiFailedSavedRecord, day.messages.contains(where: { $0.role == .savedRecord }) {
            uiFailedSavedRecord = true
            throw CocoaError(.fileWriteUnknown)
        }
        #endif
        let destination = key ?? storageKey
        var days = try ProtectedDefaults.read([ReflectionChatDay].self, key: destination) ?? []
        let storedRevision = days.first { $0.dayKey == day.dayKey }?.revision ?? 0
        guard storedRevision == expectedRevision else { throw SaveError.staleRevision }
        var updated = day
        let nextRevision = storedRevision + 1
        updated.revision = nextRevision
        days.removeAll { $0.dayKey == day.dayKey }
        days.append(updated)
        days.sort { $0.dayKey > $1.dayKey }
        try ProtectedDefaults.write(days, key: destination)
        return nextRevision
    }

    static func all(key: String? = nil) -> [ReflectionChatDay] {
        ((try? ProtectedDefaults.read([ReflectionChatDay].self, key: key ?? storageKey)) ?? [])
            .sorted { $0.dayKey > $1.dayKey }
    }

    static func latestSummary(excluding dayKey: String, key: String? = nil) -> ReflectionSummary? {
        all(key: key)
            .filter { $0.dayKey != dayKey }
            .compactMap(\.summary)
            .sorted { $0.createdAt > $1.createdAt }
            .first
    }

    static func displayDate(for dayKey: String) -> String {
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.dateFormat = "yyyy-MM-dd"
        guard let date = parser.date(from: dayKey) else { return dayKey }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "M月d日"
        return formatter.string(from: date)
    }
}



enum EvidenceDeletionRecovery {
    /// A durable journal makes deletion retryable across the World and chat stores.
    static func finish(world: inout GrowthWorld, store: GrowthWorldStore, scenario: DemoScenario?) throws {
        guard let journal = world.pendingEvidenceDeletion else { return }
        let key = DemoStorage.key("grow.reflection.chat.days.v1", scenario: scenario)
        var days = try ProtectedDefaults.read([ReflectionChatDay].self, key: key, defaults: store.defaults) ?? []
        var changed = false
        for index in days.indices {
            var dayChanged = false
            for messageIndex in days[index].messages.indices {
                if let id = days[index].messages[messageIndex].evidenceID, journal.evidenceIDs.contains(id) {
                    days[index].messages[messageIndex].evidenceID = nil
                    dayChanged = true
                }
            }
            if dayChanged {
                days[index].revision = (days[index].revision ?? 0) + 1
                changed = true
            }
        }
        if changed { try ProtectedDefaults.write(days, key: key, defaults: store.defaults) }
        var next = world
        for id in journal.evidenceIDs { next.deleteEvidence(id: id) }
        if let domainID = journal.domainID { next.deleteDomain(id: domainID) }
        try store.save(next)
        world = next
        let remaining = Set(world.evidence.flatMap { $0.attachmentIDs ?? [] }
            + days.flatMap { $0.messages.flatMap { $0.attachmentIDs ?? [] } }
            + days.flatMap { ($0.pendingDrafts ?? []).flatMap { $0.attachmentIDs ?? [] } })
        let directory = store.url.deletingLastPathComponent().appendingPathComponent("attachments", isDirectory: true)
        for id in journal.attachmentIDs where !remaining.contains(id) && UUID(uuidString: id) != nil {
            let file = directory.appendingPathComponent(id + ".jpg")
            if FileManager.default.fileExists(atPath: file.path) { try FileManager.default.removeItem(at: file) }
        }
        next.pendingEvidenceDeletion = nil
        try store.save(next)
        world = next
    }

}

/// A marker is written before each file. After a crash, keep committed references and remove uncommitted files.
enum EvidenceAttachmentRecovery {
    static func finish(world: GrowthWorld, store: GrowthWorldStore, scenario: DemoScenario?) throws {
        let directory = store.url.deletingLastPathComponent().appendingPathComponent("attachments", isDirectory: true)
        guard FileManager.default.fileExists(atPath: directory.path) else { return }
        let key = DemoStorage.key("grow.reflection.chat.days.v1", scenario: scenario)
        let days = try ProtectedDefaults.read([ReflectionChatDay].self, key: key, defaults: store.defaults) ?? []
        let referenced = Set(world.evidence.flatMap { $0.attachmentIDs ?? [] }
            + days.flatMap { $0.messages.flatMap { $0.attachmentIDs ?? [] } }
            + days.flatMap { ($0.pendingDrafts ?? []).flatMap { $0.attachmentIDs ?? [] } })
        for marker in try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) where marker.pathExtension == "pending" {
            let id = marker.deletingPathExtension().lastPathComponent
            guard UUID(uuidString: id) != nil else { continue }
            let photo = directory.appendingPathComponent(id + ".jpg")
            if !referenced.contains(id), FileManager.default.fileExists(atPath: photo.path) { try FileManager.default.removeItem(at: photo) }
            try FileManager.default.removeItem(at: marker)
        }
    }
}
