import Foundation

@main
struct ReflectionChatStoreTests {
    @MainActor static func main() throws {
        let key = "grow.tests.chat.\(UUID().uuidString)"
        let defaults = UserDefaults.standard
        defer { defaults.removeObject(forKey: key) }

        let user = ReflectionChatMessage(id: "user", role: .person, text: "test", createdAt: Date(timeIntervalSinceReferenceDate: 0))
        let stale = ReflectionChatDay(dayKey: "2026-12-08", messages: [user], summary: nil, updatedAt: .now)
        let firstRevision = try ReflectionChatStore.save(stale, expectedRevision: 0, key: key)
        precondition(firstRevision == 1)
        let newerMessage = ReflectionChatMessage(id: "new", role: .person, text: "new", createdAt: .now)
        let newer = ReflectionChatDay(dayKey: stale.dayKey, messages: [user, newerMessage], summary: nil, updatedAt: .now)
        let secondRevision = try ReflectionChatStore.save(newer, expectedRevision: firstRevision, key: key)
        precondition(secondRevision == 2)
        do {
            _ = try ReflectionChatStore.save(stale, expectedRevision: firstRevision, key: key)
            preconditionFailure("stale snapshot overwrote newer chat")
        } catch ReflectionChatStore.SaveError.staleRevision {}
        let restored = ReflectionChatStore.load(dayKey: stale.dayKey, key: key)
        precondition(restored.revision == 2 && restored.messages.map(\.id) == ["user", "new"])

        // A separate day has an independent revision.
        let another = ReflectionChatDay(dayKey: "2026-12-09", messages: [user], summary: nil, updatedAt: .now)
        let anotherRevision = try ReflectionChatStore.save(another, expectedRevision: 0, key: key)
        precondition(anotherRevision == 1)
        precondition(ReflectionChatStore.load(dayKey: stale.dayKey, key: key).messages.count == 2)

        // JSON shape from commit 7089b47, before revision and pending fields existed.
        let oldData = Data("[{\"dayKey\":\"2026-12-07\",\"messages\":[{\"id\":\"legacy\",\"role\":\"person\",\"text\":\"old\",\"photoCount\":0,\"createdAt\":0}],\"updatedAt\":0}]".utf8)
        defaults.set(oldData, forKey: key)
        let legacy = ReflectionChatStore.load(dayKey: "2026-12-07", key: key)
        precondition(legacy.revision == nil && legacy.messages.first?.id == "legacy")
        let legacyRevision = try ReflectionChatStore.save(legacy, expectedRevision: 0, key: key)
        precondition(legacyRevision == 1)
        let broken = Data("not-json".utf8)
        defaults.set(broken, forKey: key)
        do {
            _ = try ReflectionChatStore.save(stale, expectedRevision: 0, key: key)
            preconditionFailure("corrupt chat overwritten")
        } catch ProtectedDefaults.ReadError.invalidData {}
        precondition(defaults.data(forKey: key) == broken)
        do { _ = try ProtectedDefaults.readRequired([ReflectionChatDay].self, key: key); preconditionFailure("corrupt retry succeeded") }
        catch ProtectedDefaults.ReadError.invalidData {}
        precondition(defaults.data(forKey: key) == broken)
        // Simulate external repair, then save and reopen using the production store.
        defaults.set(oldData, forKey: key)
        let recovered = try ProtectedDefaults.readRequired([ReflectionChatDay].self, key: key)
        precondition(recovered.first?.messages.first?.id == "legacy")
        let recoveredRevision = try ReflectionChatStore.save(recovered[0], expectedRevision: 0, key: key)
        precondition(recoveredRevision == 1)
        precondition(ReflectionChatStore.load(dayKey: "2026-12-07", key: key).messages.first?.id == "legacy")
        let photosKey = key + ".photos"
        defer { defaults.removeObject(forKey: photosKey) }
        let attachmentID = UUID().uuidString
        var photoMessage = ReflectionChatMessage(role: .person, text: "撮影した", photoCount: 1)
        photoMessage.attachmentIDs = [attachmentID]
        let photoDay = ReflectionChatDay(dayKey: "2026-12-10", messages: [photoMessage], summary: nil, updatedAt: .now)
        _ = try ReflectionChatStore.save(photoDay, expectedRevision: 0, key: photosKey)
        let photoRestored = ReflectionChatStore.load(dayKey: photoDay.dayKey, key: photosKey)
        precondition(photoRestored.messages.first?.attachmentIDs == [attachmentID])
        print("PASS: chat revision conflict, day isolation, legacy decode, photo references and corrupt data protection")
    }
}
