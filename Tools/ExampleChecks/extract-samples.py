#!/usr/bin/env python3
"""Writes each Swift sample that the app displays to its own file, for typecheck-samples.sh.

Every multi-line string literal in "Foundation Lab" that has a sign of code is a sample, except
the ones in not-swift.txt.
usage: extract-samples.py <output directory>
"""

import pathlib
import re
import sys

# Raise this when you add samples. Lower it only when you remove some on purpose.
MINIMUM_SAMPLES = 59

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
INTERPOLATION = re.compile(r"\\#*\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\)")
# What prose does not have: a line that starts like a declaration, a comment, or a modifier, a line
# that ends with a brace or a semicolon, a call, an assignment, or an arrow.
CODE = re.compile(
    r"^\s*(@|//|\.|#|[)\]]|(import|let|var|func|struct|class|enum|extension|protocol|actor|typealias|init|"
    r"final|public|private|static|try|await|guard|switch|throw|defer)\b)|[{};]\s*$|\w\(| = |->",
    re.M,
)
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


def not_swift(root):
    """The literals in not-swift.txt, as (file, first line)."""
    lines = (root / "Tools/ExampleChecks/not-swift.txt").read_text().splitlines()
    return {tuple(line.split(": ", 1)) for line in lines if line and not line.startswith("#")}


def main():
    root = pathlib.Path(__file__).resolve().parents[2]
    output = pathlib.Path(sys.argv[1])
    count = 0
    prose = 0
    incomplete = []
    problems = []
    listed = not_swift(root)
    unused = set(listed)

    for path in sorted((root / "Foundation Lab").rglob("*.swift")):
        source = path.read_text()
        name = str(path.relative_to(root / "Foundation Lab"))
        rest = LITERAL.sub(lambda match: re.sub(r"[^\n]", " ", match.group()), source)
        if '"""' in rest:
            line = rest[: rest.index('"""')].count("\n") + 1
            problems.append(f"{path.relative_to(root)}:{line}: error: cannot read this literal")

        for literal in LITERAL.finditer(source):
            pounds, text, indent = literal.groups()
            entry = (name, text.strip().split("\n")[0].strip())
            if entry in listed:
                unused.discard(entry)
                continue
            if not CODE.search(INTERPOLATION.sub("x", text)):
                prose += 1
                continue

            first_line = source[: literal.start()].count("\n") + 2
            location = f"{path.relative_to(root)}:{first_line}"

            def value(match):
                key = match.group(1)
                found = VALUES.get((path.name, key), VALUES.get(key))
                if found is None:
                    line = first_line + text[: match.start()].count("\n")
                    problems.append(f"{path.relative_to(root)}:{line}: error: add a value for \\({key}) to VALUES")
                    return ""
                return found

            text = "\n".join(line.removeprefix(indent) for line in text.split("\n"))
            text = re.sub(rf"(?<!\\)\\{pounds}\(((?:[^()]|\([^()]*\))*)\)", value, text)
            text = re.sub(rf"\\{pounds}(.)", lambda m: ESCAPES.get(m.group(1), m.group(1)), text, flags=re.S)

            if any(path.name == name and line in text for name, line in INCOMPLETE):
                incomplete.append(location)
                continue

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

    problems += [f"not-swift.txt: error: no such literal: {file}: {line}" for file, line in sorted(unused)]
    if count < MINIMUM_SAMPLES:
        problems.append(f"error: found {count} samples, expected at least {MINIMUM_SAMPLES}")
    for location in incomplete:
        print(f"Skipped, leaves out code on purpose: {location}")
    print(f"{prose} texts without code")
    if problems:
        sys.exit("\n".join(problems))


main()
