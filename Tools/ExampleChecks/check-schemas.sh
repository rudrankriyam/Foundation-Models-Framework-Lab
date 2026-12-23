#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."
output="$(mktemp -d)"
trap 'rm -rf "$output"' EXIT

schemas="Foundation Lab/Views/Examples/DynamicSchemas"
sources=(
    "$schemas"/DynamicSchemaHelpers.swift
    "$schemas"/NestedDynamicSchemaHelpers.swift
    "$schemas"/{FormBuilder,Referenced,UnionTypes}SchemaHelpers.swift
    "$schemas"/{GuidedDynamicSchema,SchemaErrorHandling,InvoiceSchemas}Helpers.swift
    "$schemas"/{ExtractedContactDetails,InvoiceSchemas,SchemaPatterns}.swift
)

xcrun swiftc \
    "${sources[@]}" \
    Tools/ExampleChecks/SchemaCheck.swift \
    -target "$(uname -m)-apple-macos26.0" \
    -swift-version 6 \
    -default-isolation MainActor \
    -parse-as-library \
    -o "$output/schema-check"
"$output/schema-check"
