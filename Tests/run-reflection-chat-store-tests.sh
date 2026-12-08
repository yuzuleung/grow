#!/bin/sh
set -eu
repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
test_dir=$(mktemp -d "${TMPDIR:-/tmp}/grow-chat-tests.XXXXXX")
trap 'rm -rf "$test_dir"' EXIT
awk '/^struct ReflectionChatMessage:/{p=1} /^struct ReflectionChatView: View/{exit} p {print}' "$repo_dir/Grow/Features/Map/ReflectionChatView.swift" > "$test_dir/Chat.swift"
awk '/^struct ReflectionSummary:/{p=1} /^@available\(iOS 26.0/{if(p)exit} p {print}' "$repo_dir/Grow/Features/AddGrowth/GrowthOrganizer.swift" > "$test_dir/Summary.swift"
sed -i '' '1i\
import Foundation\
' "$test_dir/Chat.swift" "$test_dir/Summary.swift"
xcrun swiftc -parse-as-library -module-cache-path "$test_dir/cache" "$repo_dir/Grow/Models/GrowthWorld.swift" "$test_dir/Chat.swift" "$test_dir/Summary.swift" "$repo_dir/Tests/ReflectionChatStoreTests.swift" -o "$test_dir/tests"
"$test_dir/tests"
