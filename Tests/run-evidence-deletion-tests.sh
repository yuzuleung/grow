#!/bin/sh
set -eu
repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
test_dir=$(mktemp -d "${TMPDIR:-/tmp}/grow-deletion-tests.XXXXXX")
trap 'rm -rf "$test_dir"' EXIT
awk '/^struct ReflectionSummary:/{p=1} /^@available\(iOS 26.0/{if(p)exit} p {print}' "$repo_dir/Grow/Features/AddGrowth/GrowthOrganizer.swift" > "$test_dir/Summary.swift"
sed -i '' '1i\
import Foundation\
' "$test_dir/Summary.swift"
xcrun swiftc -parse-as-library -module-cache-path "$test_dir/cache" "$repo_dir/Grow/Models/GrowthWorld.swift" "$repo_dir/Grow/Features/Map/ReflectionChatStore.swift" "$test_dir/Summary.swift" "$repo_dir/Tests/EvidenceDeletionRecoveryTests.swift" -o "$test_dir/tests"
"$test_dir/tests"
