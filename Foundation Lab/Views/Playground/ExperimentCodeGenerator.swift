import FoundationLabCore
import FoundationModelsKit

enum ExperimentCodeGenerator {
    static func code(for configuration: FoundationLabExperimentConfiguration) -> String {
        let tools = configuration.selectedTools.flatMap(toolConstructors).joined(separator: ", ")
        let model = modelDeclaration(for: configuration)
        let instructions = instructions(for: configuration)
        let prompt = String(reflecting: configuration.prompt)
        let context = contextOptions(for: configuration)
        let options = generationOptions(for: configuration)
        let toolSupport = toolSupportDeclarations(for: configuration.selectedTools)
        let experiment = """
        \(model)
        \(toolSupport)
        let tools: [any Tool] = [\(tools)]
        let session = LanguageModelSession(
            model: model,
            tools: tools,
            instructions: Instructions(\(instructions))
        )
        \(options)
        \(context)
        let response = try await session.respond(
            to: Prompt(\(prompt)),
            options: options\(contextArgument(for: configuration))
        )
        print(response.content)
        """

        let imports = """
        import FoundationLabCore
        import FoundationModels
        import FoundationModelsTools
        """

        guard configuration.modelRuntime == .privateCloudCompute else {
            return "\(imports)\n\n\(experiment)"
        }

        return """
        \(imports)

        if #available(iOS 27.0, macOS 27.0, visionOS 27.0, watchOS 27.0, *) {
        \(indented(experiment))
        } else {
            print("Private Cloud Compute requires an OS 27 runtime.")
        }
        """
    }

    private static func instructions(for configuration: FoundationLabExperimentConfiguration) -> String {
        let instructions = String(reflecting: configuration.instructions)
        guard configuration.selectedTools.contains(where: \.needsCurrentDate) else { return instructions }

        let tools = configuration.selectedTools.filter(\.needsCurrentDate).map { ".\($0.rawValue)" }.joined(separator: ", ")
        return "FoundationLabBuiltInTool.sessionInstructions(\(instructions), for: [\(tools)])"
    }

    private static func modelDeclaration(for configuration: FoundationLabExperimentConfiguration) -> String {
        switch configuration.modelRuntime {
        case .onDevice:
            "let model = SystemLanguageModel.default"
        case .privateCloudCompute:
            "let model = PrivateCloudComputeLanguageModel()"
        }
    }

    private static func generationOptions(for configuration: FoundationLabExperimentConfiguration) -> String {
        let generationOptions = configuration.generationOptions
        let sampling: String

        switch generationOptions.sampling {
        case .none:
            sampling = "nil"
        case .greedy:
            sampling = ".greedy"
        case .randomTop(let top, let seed):
            sampling = ".random(top: \(top), seed: \(optionalString(seed)))"
        case .randomProbabilityThreshold(let threshold, let seed):
            sampling = ".random(probabilityThreshold: \(threshold), seed: \(optionalString(seed)))"
        }

        let temperature = optionalString(generationOptions.temperature)
        let maximumResponseTokens = optionalString(generationOptions.maximumResponseTokens)

        return """
        let options = GenerationOptions(
            samplingMode: \(sampling),
            temperature: \(temperature),
            maximumResponseTokens: \(maximumResponseTokens)
        )
        """
    }

    private static func contextOptions(for configuration: FoundationLabExperimentConfiguration) -> String {
        guard configuration.modelRuntime == .privateCloudCompute,
              configuration.reasoningLevel != .none else {
            return ""
        }

        return "let contextOptions = ContextOptions(reasoningLevel: .\(configuration.reasoningLevel.rawValue))"
    }

    private static func contextArgument(for configuration: FoundationLabExperimentConfiguration) -> String {
        configuration.modelRuntime == .privateCloudCompute && configuration.reasoningLevel != .none
            ? ",\n    contextOptions: contextOptions"
            : ""
    }

    private static func toolConstructors(_ tool: FoundationLabBuiltInTool) -> [String] {
        switch tool {
        case .weather: ["WeatherTool()"]
        case .web: ["Search1WebSearchTool()"]
        case .contacts: ["ContactsTool(confirmation: mutationConfirmation)"]
        case .calendar:
            [
                "CalendarReadTool(service: calendarService)",
                "CalendarMutationTool(service: calendarService, confirmation: mutationConfirmation)"
            ]
        case .reminders:
            [
                "RemindersReadTool(service: remindersService)",
                "RemindersMutationTool(service: remindersService, confirmation: mutationConfirmation)"
            ]
        case .location: ["LocationTool()"]
        case .health: ["HealthTool()"]
        case .music: ["MusicTool()"]
        case .webMetadata: ["WebMetadataTool()"]
        }
    }

    private static func toolSupportDeclarations(
        for tools: [FoundationLabBuiltInTool]
    ) -> String {
        var declarations = [String]()

        if tools.contains(where: { $0 == .contacts || $0 == .calendar || $0 == .reminders }) {
            declarations.append(
                """
                let mutationConfirmation = ToolMutationConfirmationHandler { request in
                    print("Approval required: \\(request.summary)")
                    return .denied(reason: "Connect this request to your app-owned confirmation UI.")
                }
                """
            )
        }
        if tools.contains(.calendar) {
            declarations.append("let calendarService = EventKitCalendarService()")
        }
        if tools.contains(.reminders) {
            declarations.append("let remindersService = EventKitRemindersService()")
        }

        return declarations.joined(separator: "\n")
    }

    private static func optionalString<T: CustomStringConvertible>(_ value: T?) -> String {
        value.map { String(describing: $0) } ?? "nil"
    }

    private static func indented(_ value: String) -> String {
        value
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { "    \($0)" }
            .joined(separator: "\n")
    }
}
