#!/bin/sh
set -eu
repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
test_dir=$(mktemp -d "${TMPDIR:-/tmp}/grow-ai-tests.XXXXXX")
trap 'rm -rf "$test_dir"' EXIT
cp "$repo_dir/Grow/Features/AddGrowth/AIExecution.swift" "$test_dir/Diagnostics.swift"
xcrun swiftc -D DEBUG -module-cache-path "$test_dir/cache" "$test_dir/Diagnostics.swift" "$repo_dir/Tests/AIExecutionDiagnosticsTests.swift" -o "$test_dir/tests"
"$test_dir/tests"
