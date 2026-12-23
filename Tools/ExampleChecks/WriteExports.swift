import Foundation
import FoundationLabCore
import FoundationModelsKit

/// Writes Swift exports from the Playground, for typecheck-samples.sh.
@main
struct WriteExports {
    static func main() throws {
        let exports: [(name: String, configuration: FoundationLabExperimentConfiguration)] = [
            ("export-no-tools", .init(name: "", prompt: "Say \"hello\"", instructions: "Be brief.")),
            ("export-all-tools", .init(name: "", prompt: "Hello", selectedTools: FoundationLabBuiltInTool.allCases)),
            ("export-private-cloud", .init(name: "", prompt: "Hello", modelRuntime: .privateCloudCompute, reasoningLevel: .light))
        ]

        for export in exports {
            let directory = URL(filePath: CommandLine.arguments[1]).appending(path: export.name)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let code = ExperimentCodeGenerator.code(for: export.configuration)
            try Data(code.utf8).write(to: directory.appending(path: "main.swift"))
        }
    }
}
