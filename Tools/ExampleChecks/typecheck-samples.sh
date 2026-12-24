#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."
output="$(mktemp -d)"
trap 'rm -rf "$output"' EXIT

# Compile the samples even if this reports a problem, so that one run shows everything.
extracted=true
python3 Tools/ExampleChecks/extract-samples.py "$output/samples" || extracted=false

if ! swift build; then
    echo "error: the package does not build, so the samples were not checked"
    exit 1
fi
products="$(swift build --show-bin-path)"
target="$(uname -m)-apple-macos27.3"
examples="Foundation Lab/Views/Examples/Xcode27"

# `swift build` writes one object file for each module, or a folder of them, depending on its build system.
objects=()
for module in FoundationLabCore FoundationModelsKit FoundationModelsTools; do
    if [ -f "$products/$module.o" ]; then
        objects+=("$products/$module.o")
    else
        objects+=("$products/$module.build"/*.o)
    fi
done

xcrun swiftc \
    "Foundation Lab/Views/Playground/ExperimentCodeGenerator.swift" \
    Tools/ExampleChecks/WriteExports.swift \
    "${objects[@]}" \
    -parse-as-library \
    -I "$products" \
    -I "$products/Modules" \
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

typecheck() {
    if xcrun swiftc \
        -typecheck \
        -diagnostic-style=llvm \
        -enable-bare-slash-regex \
        -target "$target" \
        -I "$output" \
        -I "$products" \
        -I "$products/Modules" \
        -F "$(xcrun --sdk macosx --show-sdk-platform-path)/Developer/Library/Frameworks" \
        "$1/main.swift" \
        "$examples"/LocalReleaseRecord{Tool,Query,ExecutionRecorder}.swift \
        "$examples/SessionObservabilityProfile.swift" \
        "Foundation Lab/Services/GeminiDeveloperVideoLanguageModel.swift" \
        2> "$1/diagnostics"
    then
        touch "$1/passed"
    fi
}

# Three at a time. The results are printed afterwards, so their order stays the same.
samples=()
for sample in "$output"/samples/*; do
    if [[ "$sample" == *-xcode-27.3 && "$has_xcode_27_3_sdk" == false ]]; then
        location="$(sed -n 's/^#sourceLocation(file: "\(.*\)", line: \(.*\))$/\1:\2/p' "$sample/main.swift")"
        echo "Skipped, needs the Xcode 27.3 SDK: $location"
        continue
    fi

    samples+=("$sample")
    typecheck "$sample" &
    if [ $((${#samples[@]} % 3)) -eq 0 ]; then
        wait
    fi
done
wait

failures=0
for sample in "${samples[@]}"; do
    if [ -f "$sample/passed" ]; then
        grep 'warning: .*deprecated' "$sample/diagnostics" | sed "s|^$output/samples/||" || true
    else
        failures=$((failures + 1))
        cat "$sample/diagnostics"
    fi
done

if [ "$failures" -gt 0 ]; then
    echo "If one of these is not Swift, name it in Tools/ExampleChecks/not-swift.txt."
fi
echo "$((${#samples[@]} - failures)) of ${#samples[@]} samples compile"
if [ "$failures" -eq 0 ] && [ "$extracted" = false ]; then
    echo "error: extract-samples.py reported a problem, see the start of this output"
fi
[ "$failures" -eq 0 ] && [ "$extracted" = true ]
