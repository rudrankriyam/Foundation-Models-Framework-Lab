#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."
output="$(mktemp -d)"
trap 'rm -rf "$output"' EXIT

xcrun swiftc \
    "Foundation Lab/Views/Examples/DynamicSchemas/SchemaPatterns.swift" \
    Tools/ExampleChecks/PatternCheck.swift \
    -enable-bare-slash-regex \
    -parse-as-library \
    -o "$output/pattern-check"
"$output/pattern-check"
