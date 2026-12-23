#!/usr/bin/env bash
# Builds the Swift fitness templates and runs their unit tests in a throwaway package. Needs Swift 6.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
P="$W/fitness"
mkdir -p "$P/Tests/FitnessTests"
cp "$ROOT"/skills/architecture-review/profiles/apple/templates/*.swift "$ROOT"/tests/templates/apple/*.swift "$P/Tests/FitnessTests/"
git -C "$P" init -q   # SourceTree finds the repository root by its .git
printf '%s\n' '// swift-tools-version:6.0' 'import PackageDescription' \
  'let package = Package(name: "Fitness", targets: [.testTarget(name: "FitnessTests", path: "Tests/FitnessTests")])' \
  > "$P/Package.swift"
swift test --package-path "$P" --filter SourceTreeTests
SOURCE_TREE_ROOT="$W" swift test --package-path "$P" --filter rootComesFromTheEnvironmentWhenSet
