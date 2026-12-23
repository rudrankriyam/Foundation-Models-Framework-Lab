#!/usr/bin/env python3
"""Writes each Swift sample that the app displays to its own file, for typecheck-samples.sh.

A sample is a multi-line string literal in "Foundation Lab" that holds Swift code.
usage: extract-samples.py <output directory>
"""

import pathlib
import re
import sys

SKIPPED = {
    "CodeViewer.swift",  # SwiftUI preview content
    "ExperimentCodeGenerator.swift",  # a template; WriteExports.swift checks its output
}

# Samples that leave out code on purpose, by file name and a line that only they contain.
INCOMPLETE = {
    ("DataContentLabLiveView.swift", "struct ColorSwatch: DataAttachmentRepresentable {"),
    ("ProviderBridgeWalkthroughView.swift", "struct MyLanguageModel: LanguageModel {"),
    ("SpotlightRAGLiveView.swift", "let session = LanguageModelSession(profile: SpotlightRAGProfile(tool: tool))"),
}

# Values that a sample uses without declaring them, and whose types belong to the app.
APP_VALUES = {
    "ToolCallingExperimentMode.swift": (
        "let recorder = LocalReleaseRecordExecutionRecorder()\n"
        "let tool = LocalReleaseRecordTool(recorder: recorder)\n"
    ),
}

# Interpolated values, by the text between "\(" and ")". Anything else fails the run.
VALUES = {
    "escapedPrompt": "Hello",
    "journalingInstructions": "Be brief.",
    "parameter": ", messageTool: any Tool",
    "toolSetup": "let tools: [any Tool] = [messageTool]",
    "Self.modelName": "model-name",
    "Int(responseReserve)": "512",
    "historyPreparationCode": "let preparedEntries = Array(session.transcript)",
    ("ReasoningComparisonLevel.swift", "rawValue"): "light",
    ("ToolCallingExperimentMode.swift", "rawValue"): "allowed",
}

LITERAL = re.compile(r'(#*)"""\n(.*?)\n([ \t]*)(?<!\\)"""\1', re.S)
SWIFT = re.compile(
    r"^\s*(import |let |var |@Generable|struct |func |try |do \{|(for|if|guard|while|switch) .*\{$)", re.M
)
PYTHON = re.compile(r"^\s*(import \w+ as |from \w+ import |async def |def |with )", re.M)
XCODE_27_3 = re.compile(r"@SessionState|@SessionBinding|DynamicInstructionsGroup|onDataEntry|@Guide\(key:")
PATTERN_GUIDE = re.compile(r"\.pattern\(/(.*?)/\)")
UNSUPPORTED_IN_PATTERN = re.compile(r"(?<!\\)[\^$\[]")
DEPENDENCIES = re.compile(r"dependencies: \[([^\]]*)\]")
ESCAPES = {"n": "\n", "t": "\t", "\n": ""}


def runtime_problems(text):
    """Mistakes that compile, but that Foundation Models rejects when the sample runs."""
    for pattern in PATTERN_GUIDE.findall(text):
        if UNSUPPORTED_IN_PATTERN.search(pattern):
            yield f"the model rejects ^, $ and [...] in a pattern guide: /{pattern}/"
    for names in DEPENDENCIES.findall(text):
        for name in filter(None, (name.strip() for name in names.split(","))):
            if re.search(rf"(schema|arrayOf): {name}\b|anyOf: \[[^\]]*\b{name}\b", text):
                yield f"{name} is inline and also in dependencies, which throws duplicateType"


def main():
    root = pathlib.Path(__file__).resolve().parents[2]
    output = pathlib.Path(sys.argv[1])
    count = 0
    skipped = 0
    problems = []

    for path in sorted((root / "Foundation Lab").rglob("*.swift")):
        if path.name in SKIPPED:
            continue
        source = path.read_text()
        for literal in LITERAL.finditer(source):
            pounds, text, indent = literal.groups()
            if not SWIFT.search(text) or PYTHON.search(text):
                continue

            def value(match):
                key = match.group(1)
                found = VALUES.get((path.name, key), VALUES.get(key))
                if found is None:
                    sys.exit(f"{path.relative_to(root)}: add a value for \\({key}) to VALUES")
                return found

            text = "\n".join(line.removeprefix(indent) for line in text.split("\n"))
            text = re.sub(rf"(?<!\\)\\{pounds}\(((?:[^()]|\([^()]*\))*)\)", value, text)
            text = re.sub(rf"\\{pounds}(.)", lambda m: ESCAPES.get(m.group(1), m.group(1)), text, flags=re.S)

            if any(path.name == name and line in text for name, line in INCOMPLETE):
                skipped += 1
                continue

            first_line = source[: literal.start()].count("\n") + 2
            location = f"{path.relative_to(root)}:{first_line}"
            problems += [f"{location}: error: {problem}" for problem in runtime_problems(text)]

            count += 1
            needs_27_3 = "-xcode-27.3" if XCODE_27_3.search(text) else ""
            sample = output / f"{count:03}{needs_27_3}" / "main.swift"
            sample.parent.mkdir(parents=True)
            sample.write_text(
                "import ExamplePrelude\n"
                f"{APP_VALUES.get(path.name, '')}"
                f'#sourceLocation(file: "{path.relative_to(root)}", line: {first_line})\n'
                f"{text}\n"
            )

    if count == 0:
        sys.exit("No samples found")
    if problems:
        sys.exit("\n".join(problems))
    print(f"Skipping {skipped} samples that leave out code on purpose")


main()
