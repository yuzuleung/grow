import Foundation
@main struct EvidenceDeletionRecoveryTests {
    static func main() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let suite = "grow.tests.deletion.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { try? FileManager.default.removeItem(at: root); defaults.removePersistentDomain(forName: suite) }
        let url = root.appendingPathComponent("world.json")
        let store = GrowthWorldStore(url: url, defaults: defaults)
        let folder = root.appendingPathComponent("attachments")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let shared = UUID().uuidString, orphan = UUID().uuidString
        for id in [shared, orphan] { try Data([1]).write(to: folder.appendingPathComponent(id + ".jpg")) }
        var world = GrowthWorld()
        let domain = try world.addDomain(name: "学び", style: .learning)
        let draft = GrowthDraft(id: "saved", domainId: domain, skillName: "学習", evidenceText: "学んだ")
        _ = try world.confirm(draft)
        world.evidence[0].attachmentIDs = [shared, orphan]
        let recordedSkill = world.evidence[0].skillId
        world.pendingEvidenceDeletion = EvidenceDeletionJournal(evidenceIDs: [draft.id], attachmentIDs: [shared, orphan])
        try store.save(world)
        var person = ReflectionChatMessage(role: .person, text: "conversation")
        person.attachmentIDs = [shared]
        let saved = ReflectionChatMessage(role: .savedRecord, text: "saved", evidenceID: draft.id)
        let day = ReflectionChatDay(dayKey: "2026-01-01", messages: [person, saved], summary: nil, updatedAt: .now, revision: 2)
        let key = DemoStorage.key("grow.reflection.chat.days.v1", scenario: .levelUp)
        try ProtectedDefaults.write([day], key: key, defaults: defaults)
        let validChat = defaults.data(forKey: key)!
        let brokenChat = Data("broken".utf8)
        defaults.set(brokenChat, forKey: key)
        var protected = world
        do { try EvidenceDeletionRecovery.finish(world: &protected, store: store, scenario: .levelUp); preconditionFailure("corrupt chat must block deletion") } catch { }
        precondition(protected == world && defaults.data(forKey: key) == brokenChat)
        defaults.set(validChat, forKey: key)
        let otherKey = DemoStorage.key("grow.reflection.chat.days.v1", scenario: nil)
        let normalData = Data("keep".utf8)
        defaults.set(normalData, forKey: otherKey)
        let interrupted = UUID().uuidString
        for id in [shared, interrupted] {
            try Data().write(to: folder.appendingPathComponent(id + ".pending"))
            if id == interrupted { try Data([3]).write(to: folder.appendingPathComponent(id + ".jpg")) }
        }
        defaults.set(brokenChat, forKey: key)
        do { try EvidenceAttachmentRecovery.finish(world: world, store: store, scenario: .levelUp); preconditionFailure("corrupt chat must prevent attachment cleanup") } catch { }
        precondition(FileManager.default.fileExists(atPath: folder.appendingPathComponent(interrupted + ".jpg").path))
        defaults.set(validChat, forKey: key)
        try EvidenceAttachmentRecovery.finish(world: world, store: store, scenario: .levelUp)
        precondition(FileManager.default.fileExists(atPath: folder.appendingPathComponent(shared + ".jpg").path))
        precondition(!FileManager.default.fileExists(atPath: folder.appendingPathComponent(interrupted + ".jpg").path))
        precondition(!FileManager.default.fileExists(atPath: folder.appendingPathComponent(interrupted + ".pending").path))
        let failing = GrowthWorldStore(url: url, scenario: .levelUp, defaults: defaults, atomicWrite: { _, _ in throw CocoaError(.fileWriteNoPermission) })
        var pending = world
        do { try EvidenceDeletionRecovery.finish(world: &pending, store: failing, scenario: .levelUp); preconditionFailure("failure required") } catch { }
        let intermediate = try store.load()
        precondition(intermediate.pendingEvidenceDeletion != nil && intermediate.evidence.count == 1)
        let unlinked = try ProtectedDefaults.readRequired([ReflectionChatDay].self, key: key, defaults: defaults)
        precondition(unlinked[0].messages[1].evidenceID == nil && unlinked[0].messages[0].text == "conversation")
        var restarted = intermediate
        try EvidenceDeletionRecovery.finish(world: &restarted, store: store, scenario: .levelUp)
        precondition(restarted.pendingEvidenceDeletion == nil && restarted.evidence.isEmpty)
        precondition(restarted.skill(id: recordedSkill) != nil)
        precondition(FileManager.default.fileExists(atPath: folder.appendingPathComponent(shared + ".jpg").path))
        precondition(!FileManager.default.fileExists(atPath: folder.appendingPathComponent(orphan + ".jpg").path))
        precondition(defaults.data(forKey: otherKey) == normalData)
        let reopened = try store.load()
        precondition(reopened == restarted)
        let replaced = UUID().uuidString
        try Data([2]).write(to: folder.appendingPathComponent(replaced + ".jpg"))
        var cleanup = reopened
        cleanup.pendingEvidenceDeletion = EvidenceDeletionJournal(evidenceIDs: [], attachmentIDs: [shared, replaced])
        try store.save(cleanup)
        try EvidenceDeletionRecovery.finish(world: &cleanup, store: store, scenario: .levelUp)
        precondition(FileManager.default.fileExists(atPath: folder.appendingPathComponent(shared + ".jpg").path))
        precondition(!FileManager.default.fileExists(atPath: folder.appendingPathComponent(replaced + ".jpg").path))
        let secondDomain = try cleanup.addDomain(name: "仕事", style: .work)
        let second = GrowthDraft(id: "domain-record", domainId: secondDomain, skillName: "企画", evidenceText: "作った")
        _ = try cleanup.confirm(second)
        cleanup.pendingEvidenceDeletion = EvidenceDeletionJournal(evidenceIDs: [second.id], attachmentIDs: [], domainID: secondDomain)
        try store.save(cleanup)
        try EvidenceDeletionRecovery.finish(world: &cleanup, store: store, scenario: .levelUp)
        precondition(cleanup.domain(id: secondDomain) == nil && cleanup.evidence.allSatisfy { $0.id != second.id })
        print("PASS: deletion journal retry, chat links, referenced files and demo isolation")
    }
}
