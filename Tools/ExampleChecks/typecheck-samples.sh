#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."
output="$(mktemp -d)"
trap 'rm -rf "$output"' EXIT

python3 Tools/ExampleChecks/extract-samples.py "$output/samples"

swift build
modules="$(swift build --show-bin-path)"
target="$(uname -m)-apple-macos27.3"
examples="Foundation Lab/Views/Examples/Xcode27"

xcrun swiftc \
    -parse-as-library \
    -emit-module \
    -module-name ExamplePrelude \
    -target "$target" \
    -emit-module-path "$output/ExamplePrelude.swiftmodule" \
    Tools/ExampleChecks/ExamplePrelude.swift

failures=0
count=0
for sample in "$output"/samples/*/main.swift; do
    count=$((count + 1))
    xcrun swiftc \
        -typecheck \
        -suppress-warnings \
        -enable-bare-slash-regex \
        -target "$target" \
        -I "$output" \
        -I "$modules" \
        -I "$modules/Modules" \
        -F "$(xcrun --sdk macosx --show-sdk-platform-path)/Developer/Library/Frameworks" \
        "$sample" \
        Tools/ExampleChecks/ExampleValues.swift \
        "$examples"/LocalReleaseRecord{Tool,Query,ExecutionRecorder}.swift \
        "$examples/SessionObservabilityProfile.swift" \
        "Foundation Lab/Services/GeminiDeveloperVideoLanguageModel.swift" \
        || failures=$((failures + 1))
done

echo "$((count - failures)) of $count displayed samples compile"
[ "$failures" -eq 0 ]
