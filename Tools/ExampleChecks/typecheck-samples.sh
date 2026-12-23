#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."
output="$(mktemp -d)"
trap 'rm -rf "$output"' EXIT

python3 Tools/ExampleChecks/extract-samples.py "$output/samples"

swift build
products="$(swift build --show-bin-path)"
target="$(uname -m)-apple-macos27.3"
examples="Foundation Lab/Views/Examples/Xcode27"

xcrun swiftc \
    "Foundation Lab/Views/Playground/ExperimentCodeGenerator.swift" \
    Tools/ExampleChecks/WriteExports.swift \
    "$products"/{FoundationLabCore,FoundationModelsKit,FoundationModelsTools}.o \
    -parse-as-library \
    -target "$target" \
    -I "$products" \
    -o "$output/write-exports"
"$output/write-exports" "$output/samples"

xcrun swiftc \
    -parse-as-library \
    -emit-module \
    -module-name ExamplePrelude \
    -target "$target" \
    -emit-module-path "$output/ExamplePrelude.swiftmodule" \
    Tools/ExampleChecks/ExamplePrelude.swift

# FoundationModels 2.2 ships with Xcode 27.3.
has_xcode_27_3_sdk=false
printf '#if !canImport(FoundationModels, _version: 2.2)\n#error("older SDK")\n#endif\n' > "$output/sdk.swift"
if xcrun swiftc -typecheck -target "$target" "$output/sdk.swift" 2>/dev/null; then
    has_xcode_27_3_sdk=true
fi

count=0
failures=0
skipped=0
for sample in "$output"/samples/*/main.swift; do
    if [[ "$sample" == *-xcode-27.3/* && "$has_xcode_27_3_sdk" == false ]]; then
        skipped=$((skipped + 1))
        continue
    fi

    count=$((count + 1))
    if xcrun swiftc \
        -typecheck \
        -diagnostic-style=llvm \
        -enable-bare-slash-regex \
        -target "$target" \
        -I "$output" \
        -I "$products" \
        -F "$(xcrun --sdk macosx --show-sdk-platform-path)/Developer/Library/Frameworks" \
        "$sample" \
        "$examples"/LocalReleaseRecord{Tool,Query,ExecutionRecorder}.swift \
        "$examples/SessionObservabilityProfile.swift" \
        "Foundation Lab/Services/GeminiDeveloperVideoLanguageModel.swift" \
        2> "$output/diagnostics"
    then
        grep 'warning: .*deprecated' "$output/diagnostics" | sed "s|^$output/samples/||" || true
    else
        failures=$((failures + 1))
        cat "$output/diagnostics"
    fi
done

if [ "$skipped" -gt 0 ]; then
    echo "Skipped $skipped samples that need the Xcode 27.3 SDK"
fi
echo "$((count - failures)) of $count samples compile"
[ "$failures" -eq 0 ]
