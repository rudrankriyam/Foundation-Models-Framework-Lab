#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."
output="$(mktemp -d)"
trap 'rm -rf "$output"' EXIT

schemas="Foundation Lab/Views/Examples/DynamicSchemas"
xcrun swiftc \
    "$schemas/DynamicSchemaHelpers.swift" \
    "$schemas/InvoiceSchemas.swift" \
    "$schemas/InvoiceSchemasHelpers.swift" \
    Tools/ExampleChecks/InvoiceValidationCheck.swift \
    -parse-as-library \
    -o "$output/invoice-check"
"$output/invoice-check"
