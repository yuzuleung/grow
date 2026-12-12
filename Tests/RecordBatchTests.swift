import Foundation
@main struct RecordBatchTests {
    static func main() throws {
        var world = GrowthWorld()
        let domain = try world.addDomain(name: "学び", style: .learning)
        let first = GrowthDraft(id: "first", domainId: domain, skillName: "学習", evidenceText: "学んだ", durationMinutes: 30)
        let bad = GrowthDraft(id: "bad", domainId: domain, skillName: "学習", evidenceText: "")
        let original = world
        do { _ = try world.confirmBatch([first, bad]); preconditionFailure("invalid candidate must fail") } catch { }
        precondition(world == original, "failed batch must not mutate any domain, skill or evidence")
        let second = GrowthDraft(id: "second", domainId: domain, skillName: "実践", evidenceText: "試した")
        _ = try world.confirmBatch([first, second])
        precondition(world.evidence.count == 2 && world.skills.count == 2)
        let saved = world
        _ = try world.confirmBatch([first, second])
        precondition(world == saved, "retries must be idempotent")
        do { _ = try world.confirmBatch([first, first]); preconditionFailure("duplicate draft IDs must fail") } catch { }
        precondition(world == saved)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("world.json")
        let store = GrowthWorldStore(url: url)
        try store.save(original)
        var candidateWorld = original
        _ = try candidateWorld.confirmBatch([first, second])
        let failing = GrowthWorldStore(url: url, atomicWrite: { _, _ in throw CocoaError(.fileWriteNoPermission) })
        do { try failing.save(candidateWorld); preconditionFailure("simulated write must fail") } catch { }
        let afterFailure = try store.load()
        precondition(afterFailure == original, "failed persistent write must preserve the stored world")
        try store.save(candidateWorld)
        let afterRetry = try store.load()
        precondition(afterRetry.evidence.count == 2)
        var attached = afterRetry
        let attachmentID = UUID().uuidString
        attached.evidence[0].attachmentIDs = [attachmentID]
        do { try store.save(attached); preconditionFailure("missing attachment must not be referenced") } catch { }
        let stillSaved = try store.load()
        precondition(stillSaved == afterRetry)
        let photos = folder.appendingPathComponent("attachments", isDirectory: true)
        try FileManager.default.createDirectory(at: photos, withIntermediateDirectories: true)
        try Data([1, 2, 3]).write(to: photos.appendingPathComponent(attachmentID + ".jpg"))
        try store.save(attached)
        let restored = try store.load()
        precondition(restored.evidence[0].attachmentIDs == [attachmentID])
        print("PASS: batch rollback, full commit, idempotency and duplicate IDs")
    }
}
