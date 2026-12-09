import Foundation

@main
struct ProtectedRecoveryTests {
    static func main() throws {
        let defaults = UserDefaults.standard
        let profileBase = "grow.tests.profile.\(UUID().uuidString)"
        let profileKey = DemoStorage.key(profileBase, scenario: .growingWorld)
        let lettersKey = "grow.tests.letters.\(UUID().uuidString)"
        let normalKey = DemoStorage.key(profileBase, scenario: nil)
        let chatKey = DemoStorage.key("grow.reflection.chat.days.v1", scenario: .growingWorld)
        defer { [profileKey, lettersKey, chatKey, normalKey].forEach { defaults.removeObject(forKey: $0) } }
        var normal = GrowProfile()
        normal.name = "通常データ"
        try ProtectedDefaults.write(normal, key: normalKey)
        let broken = Data("{broken".utf8)
        defaults.set(broken, forKey: profileKey)
        defaults.set(broken, forKey: lettersKey)
        defaults.set(broken, forKey: chatKey)
        let test = RecoveryHarness(profileKey: profileKey, lettersKey: lettersKey)
        test.protectedProfileUnreadable = true
        test.protectedLettersUnreadable = true
        test.protectedChatUnreadable = true
        test.protectedProfileHasUnsavedChanges = true
        test.profile.name = "unsaved"
        test.retryProtectedData() // no confirmation
        precondition(test.profile.name == "unsaved" && defaults.data(forKey: profileKey) == broken)
        test.retryProtectedData(discardUnsavedChanges: true) // failure must retain edits
        precondition(test.profile.name == "unsaved" && test.hasProtectedUnsavedChanges)
        precondition(defaults.data(forKey: profileKey) == broken && defaults.data(forKey: lettersKey) == broken && defaults.data(forKey: chatKey) == broken)
        // Production types and persisted schema from commit 7089b47; optional fields are absent.
        defaults.set(Data("{\"name\":\"実名\"}".utf8), forKey: profileKey)
        let oldLetters = Data("[{\"id\":\"old\",\"scopeRawValue\":\"today\",\"periodStart\":0,\"periodEnd\":0,\"createdAt\":0,\"opening\":\"a\",\"changes\":\"b\",\"remember\":\"c\",\"nextStep\":\"d\",\"usedAI\":true}]".utf8)
        defaults.set(oldLetters, forKey: lettersKey)
        test.retryProtectedData(discardUnsavedChanges: true) // chat still corrupt; atomic read
        precondition(test.profile.name == "unsaved" && test.hasProtectedUnsavedChanges)
        defaults.set(Data("[]".utf8), forKey: chatKey)
        test.retryProtectedData(discardUnsavedChanges: true)
        precondition(test.profile.name == "実名" && test.savedLetters.first?.id == "old")
        precondition(!test.hasProtectedUnsavedChanges && test.storageError == nil)
        let unaffectedNormal = try ProtectedDefaults.readRequired(GrowProfile.self, key: normalKey)
        precondition(unaffectedNormal.name == "通常データ")
        var modified = test.profile
        modified.name = "保存後"
        try ProtectedDefaults.write(modified, key: profileKey)
        let reopenedProfile = try ProtectedDefaults.readRequired(GrowProfile.self, key: profileKey)
        let reopenedLetters = try ProtectedDefaults.readRequired([SavedAILetter].self, key: lettersKey)
        precondition(reopenedProfile.name == "保存後")
        precondition(reopenedLetters.first?.id == "old")
        // Letter edits receive the same explicit-confirmation protection.
        test.protectedLettersUnreadable = true
        test.protectedLettersHaveUnsavedChanges = true
        defaults.set(broken, forKey: lettersKey)
        test.retryProtectedData()
        precondition(test.savedLetters.first?.id == "old" && defaults.data(forKey: lettersKey) == broken)
        test.retryProtectedData(discardUnsavedChanges: true)
        precondition(test.savedLetters.first?.id == "old" && test.hasProtectedUnsavedChanges)
        defaults.set(oldLetters, forKey: lettersKey)
        test.retryProtectedData(discardUnsavedChanges: true)
        precondition(test.savedLetters.first?.id == "old" && !test.hasProtectedUnsavedChanges)
        // An unaffected chat-only retry needs no discard permission.
        test.protectedChatUnreadable = true
        test.retryProtectedData()
        precondition(!test.protectedChatUnreadable && test.storageError == nil)
        defaults.removeObject(forKey: profileKey)
        test.protectedProfileUnreadable = true
        test.protectedProfileHasUnsavedChanges = true
        test.profile.name = "retained"
        test.retryProtectedData(discardUnsavedChanges: true)
        precondition(test.profile.name == "retained" && test.hasProtectedUnsavedChanges)
        print("PASS: production profile/letter legacy decode, protected retry, atomic failure, confirm and save")
    }
}
