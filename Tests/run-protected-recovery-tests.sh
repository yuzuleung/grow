#!/bin/sh
set -eu
repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
test_dir=$(mktemp -d "${TMPDIR:-/tmp}/grow-recovery-tests.XXXXXX")
trap 'rm -rf "$test_dir"' EXIT
cat > "$test_dir/Harness.swift" <<'EOF'
import Foundation
enum AIOutputLanguage: String, Codable { case automatic }
enum AILetterScope: String { case today }
struct GrowthLetter: Equatable { var opening: String; var changes: String; var remember: String; var nextStep: String; var usedAI: Bool }
struct ReflectionChatDay: Codable { var dayKey: String }
EOF
awk '/^enum GrowPurpose:/{p=1} /^@MainActor/{if(p)exit} p {print}' "$repo_dir/Grow/App/GrowAppState.swift" >> "$test_dir/Harness.swift"
cat >> "$test_dir/Harness.swift" <<'EOF'
final class RecoveryHarness {
    let profileKey: String
    let lettersKey: String
    let demoScenario: DemoScenario? = .growingWorld
    var profile = GrowProfile()
    var savedLetters: [SavedAILetter] = []
    var storageError: String?
    var protectedProfileUnreadable = false
    var protectedLettersUnreadable = false
    var protectedChatUnreadable = false
    var protectedProfileHasUnsavedChanges = false
    var protectedLettersHaveUnsavedChanges = false
    var hasProtectedUnsavedChanges: Bool { protectedProfileHasUnsavedChanges || protectedLettersHaveUnsavedChanges }
    init(profileKey: String, lettersKey: String) { self.profileKey = profileKey; self.lettersKey = lettersKey }
EOF
awk '/^    func retryProtectedData\(/{p=1} /^    private func saveProfile\(/{if(p)exit} p {print}' "$repo_dir/Grow/App/GrowAppState.swift" >> "$test_dir/Harness.swift"
echo '}' >> "$test_dir/Harness.swift"
xcrun swiftc -parse-as-library -module-cache-path "$test_dir/cache" "$repo_dir/Grow/Models/GrowthWorld.swift" "$test_dir/Harness.swift" "$repo_dir/Tests/ProtectedRecoveryTests.swift" -o "$test_dir/tests"
"$test_dir/tests"
