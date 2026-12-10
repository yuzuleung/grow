#!/usr/bin/env python3
"""Run a synthetic, on-device Foundation Models check against the current Swift source."""
from pathlib import Path
import os, subprocess, tempfile

root = Path(__file__).resolve().parent.parent
source = (root / 'Grow/Features/AddGrowth/GrowthOrganizer.swift').read_text()
head = (root / 'Grow/Features/AddGrowth/AIExecution.swift').read_text()
controller = source[source.index('@MainActor\nfinal class MimoSessionController:'):source.index('struct OrganizedGrowth {')]
start = source.index('@available(iOS 26.0, *)\n@Generable\nprivate struct SuggestedGrowthCandidate')
end = source.index('@available(iOS 26.0, *)\n@Generable\nprivate struct SuggestedReflection', start)
schema = source[start:end]
legacy_start = source.index('    private static func legacyQuickInstructions(')
legacy_end = source.index('    private static func organizeQuick(', legacy_start)
legacy = source[legacy_start:legacy_end].replace('private static func legacyQuickInstructions', 'static func legacyQuickInstructions')
quick_method = source[source.index('    private static func organizeQuick('):]
start = quick_method.index('let instructions = """')
end = quick_method.index('"""', start + len('let instructions = """')) + 3
quick = quick_method[start:end].replace('let instructions =', 'return', 1)
retry_line = next(line for line in quick_method.splitlines() if 'let baseInstructions = attempt == 0 ? instructions :' in line)
retry = retry_line.split(' ? instructions : ', 1)[1].strip()
mimo_method = source[source.index('    private static func mimoInstructions('):]
if 'return """' in mimo_method.split('\n    }', 1)[0]:
    start = mimo_method.index('return """')
    end = mimo_method.index('"""', start + len('return """')) + 3
    mimo = mimo_method[start:end]
else:
    mimo = next(line.strip() for line in mimo_method.splitlines() if line.strip().startswith('return "'))

legacy_mimo_start = source.index('    static let legacyMimoInstructions = """')
legacy_mimo_end = source.index('"""', legacy_mimo_start + len('    static let legacyMimoInstructions = """')) + 3
legacy_mimo = source[legacy_mimo_start:legacy_mimo_end]
wrapper = '''
struct ResolvedOutputLanguage { let name: String; let identifier: String }
enum LiveInstructions {
    static func outputInstruction(for language: ResolvedOutputLanguage) -> String {
        "OUTPUT LANGUAGE IS REQUIRED: write every generated sentence and title only in \\(language.name) (\\(language.identifier)), even when the supplied memory or question uses another language. Do not switch to English, Japanese, or Chinese unless it is the requested output language. Keep proper nouns and product names only when needed."
    }
''' + legacy + '\n' + legacy_mimo + '\n    static func quick(_ language: ResolvedOutputLanguage) -> String {\n' + quick + ' + " fullContextは同一入力の参考で、候補はinput部分からのみ抽出する。"\n    }\n    static func quickRetry(_ language: ResolvedOutputLanguage) -> String { ' + retry + ' + " fullContextは同一入力の参考で、候補はinput部分からのみ抽出する。" }\n' + '''
    static func mimo() -> String {
        let data = Data(#"{"nickname":"Yuzu","direction":"今日のこと","past":[]}"#.utf8)
''' + mimo + '\n    }\n}\n'
runner = (root / 'Tests/FoundationModelsLiveTests.swift').read_text()
with tempfile.TemporaryDirectory(prefix='grow-foundation-live-') as tmp:
    generated = Path(tmp) / 'Live.swift'
    generated.write_text(head + '\n' + controller + '\n' + schema + '\n' + wrapper + '\n' + runner)
    executable = Path(tmp) / 'live-tests'
    env = os.environ.copy()
    subprocess.run(['xcrun', 'swiftc', '-parse-as-library', '-module-cache-path', '/tmp/grow-swift-module-cache', str(root / 'Grow/Models/GrowthWorld.swift'), str(generated), '-o', str(executable)], env=env, check=True)
    subprocess.run([str(executable)], env=env, check=True)
