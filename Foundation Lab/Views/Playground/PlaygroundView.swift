import FoundationLabCore
import FoundationModels
import FoundationModelsKit
import SwiftUI

struct PlaygroundView: View {
    @Environment(ExperimentStore.self) private var experimentStore
    @Environment(NavigationCoordinator.self) private var navigationCoordinator
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    let viewModel: ChatViewModel
    @State private var scrollID: String?
#if os(macOS)
    @AppStorage(FoundationLabPreferenceKey.playgroundInspectorIsVisible)
    private var showsInspector = true
    @AppStorage(FoundationLabPreferenceKey.playgroundInspectorWidth)
    private var persistedInspectorWidth = Double(FoundationLabLayout.inspectorIdealWidth)
#else
    @SceneStorage(FoundationLabPreferenceKey.playgroundInspectorIsVisible)
    private var showsInspector = false
#endif
#if !os(macOS)
    @State private var showsSettings = false
#endif
    @State private var showsDiscardConfirmation = false
    @State private var pendingVoiceConfiguration: FoundationLabExperimentConfiguration?
    @State private var isRecordingRun = false
    @State private var pendingVoiceMatchingPromptCount = 0
    @FocusState private var isPromptFocused: Bool

    var body: some View {
        @Bindable var viewModel = viewModel
        @Bindable var approvalCoordinator = viewModel.toolMutationApprovalCoordinator

        VStack(spacing: 0) {
            PlaygroundHeaderView(
                configuration: experimentStore.activeExperiment,
                toolCount: experimentStore.activeExperiment.selectedTools.count
            )

            Divider()

            TokenUsageBar(
                currentTokenCount: viewModel.currentTokenCount,
                maxContextSize: viewModel.maxContextSize,
                tokenUsageFraction: viewModel.tokenUsageFraction
            )

            PlaygroundTranscriptView(
                viewModel: viewModel,
                configuration: experimentStore.activeExperiment,
                scrollID: $scrollID,
                runSuggestedPrompt: runSuggestedPrompt,
                openLibrary: navigationCoordinator.openLibrary
            )

            ChatInputView(
                messageText: $viewModel.draftPrompt,
                chatViewModel: viewModel,
                isTextFieldFocused: $isPromptFocused,
                onSend: run,
                onVoiceWillSend: prepareVoiceRun,
                onVoiceCompleted: recordVoiceRun
            )
        }
        .environment(viewModel)
        .navigationTitle("Playground")
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button("Configure Experiment", systemImage: "sidebar.trailing") {
                    showsInspector.toggle()
                }

                ExperimentActionsMenu(
                    isShowingDiscardConfirmation: $showsDiscardConfirmation,
                    requestNewExperiment: requestNewExperiment,
                    saveExperiment: requestSaveExperiment,
                    discardAndCreate: createExperiment
                )

#if !os(macOS)
                SettingsToolbarButton(isPresented: $showsSettings)
#endif
            }
        }
#if os(visionOS)
        .sheet(isPresented: $showsInspector) {
            NavigationStack {
                PlaygroundInspectorView(
                    experimentStore: experimentStore,
                    viewModel: viewModel,
                    applyConfiguration: applyInspectorConfiguration
                )
                .navigationTitle("Configuration")
                .toolbar {
                    Button("Done", action: dismissInspector)
                }
            }
        }
#else
        .inspector(isPresented: $showsInspector) {
            if showsInspector {
                Group {
#if os(iOS)
                    if horizontalSizeClass != .regular {
                        VStack(spacing: 0) {
                            HStack {
                                Text("Configuration")
                                    .font(.headline)

                                Spacer()

                                Button("Done", action: dismissInspector)
                                    .frame(minHeight: FoundationLabLayout.minimumTouchTarget)
                            }
                            .padding(.horizontal, Spacing.medium)
                            .frame(minHeight: 56)
                            .background(.regularMaterial)

                            Divider()

                            PlaygroundInspectorView(
                                experimentStore: experimentStore,
                                viewModel: viewModel,
                                applyConfiguration: applyInspectorConfiguration
                            )
                        }
                    } else {
                        PlaygroundInspectorView(
                            experimentStore: experimentStore,
                            viewModel: viewModel,
                            applyConfiguration: applyInspectorConfiguration
                        )
                    }
#else
                    PlaygroundInspectorView(
                        experimentStore: experimentStore,
                        viewModel: viewModel,
                        applyConfiguration: applyInspectorConfiguration
                    )
#endif
                }
                .inspectorColumnWidth(
                    min: FoundationLabLayout.inspectorMinimumWidth,
                    ideal: inspectorPreferredWidth,
                    max: FoundationLabLayout.inspectorMaximumWidth
                )
#if os(macOS)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.width
                } action: { width in
                    persistInspectorWidth(width)
                }
#endif
            }
        }
#endif
#if !os(macOS)
        .sheet(isPresented: $showsSettings) {
            NavigationStack {
                SettingsView()
            }
        }
#endif
        .sheet(isPresented: $approvalCoordinator.isPresentingRequest) {
            ToolMutationApprovalSheet(coordinator: approvalCoordinator)
        }
#if !os(macOS)
        .onChange(of: approvalCoordinator.isPresentingRequest) { _, isPresenting in
            if isPresenting {
                showsSettings = false
#if os(visionOS)
                showsInspector = false
#else
                if horizontalSizeClass != .regular {
                    showsInspector = false
                }
#endif
            }
        }
#endif
        .alert("Experiment Couldn’t Run", isPresented: $viewModel.showError) {
            if viewModel.shouldOfferPermissionSettings {
                Button("Open Settings", action: viewModel.openPermissionSettings)
            }
            Button("Dismiss", role: .cancel, action: viewModel.dismissError)
        } message: {
            if let message = viewModel.errorMessage {
                Text(message)
            } else {
                Text("The experiment didn’t start. Check model availability and try again.")
            }
        }
        .task(id: experimentStore.activeExperimentLoadRevision) {
            loadActiveExperiment()
        }
        .onChange(of: isRecordingRun) { _, isRecordingRun in
            if !isRecordingRun {
                loadActiveExperiment()
            }
        }
    }
}

private extension PlaygroundView {
    private var inspectorPreferredWidth: CGFloat {
#if os(macOS)
        min(
            max(CGFloat(persistedInspectorWidth), FoundationLabLayout.inspectorMinimumWidth),
            FoundationLabLayout.inspectorMaximumWidth
        )
#else
        FoundationLabLayout.inspectorIdealWidth
#endif
    }

    private func persistInspectorWidth(_ width: CGFloat) {
#if os(macOS)
        guard (FoundationLabLayout.inspectorMinimumWidth ... FoundationLabLayout.inspectorMaximumWidth).contains(width),
              abs(persistedInspectorWidth - Double(width)) >= 0.5 else {
            return
        }
        persistedInspectorWidth = Double(width)
#endif
    }

    private func loadActiveExperiment() {
        guard !isRecordingRun,
              viewModel.activeExperimentLoadRevision != experimentStore.activeExperimentLoadRevision else {
            return
        }
        let configuration = experimentStore.activeExperiment
        let effectiveConfiguration = viewModel.applyExperiment(
            configuration,
            loadRevision: experimentStore.activeExperimentLoadRevision
        )
        viewModel.draftPrompt = effectiveConfiguration.prompt
        if effectiveConfiguration != configuration {
            experimentStore.adaptActiveExperiment(to: effectiveConfiguration)
        }
        pendingVoiceConfiguration = nil
        scrollID = "bottom"
    }

    private func runSuggestedPrompt() {
        let prompt = experimentStore.activeExperiment.prompt
        guard !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            navigationCoordinator.openLibrary()
            return
        }

        viewModel.draftPrompt = ""
        Task {
            await run(prompt)
        }
    }

    private func run(_ prompt: String) async {
        isRecordingRun = true
        defer { isRecordingRun = false }
        let startedAt = Date.now
        let configuration = ensureConfigurationIsApplied(
            configurationSnapshot(prompt: prompt),
            beforeRun: true
        )
        experimentStore.updateActiveExperiment(configuration)
        let matchingPromptCountBeforeRun = transcriptPromptCount(matching: prompt)
        let outcome = await viewModel.sendMessage(prompt)
        recordRun(
            outcome,
            configuration: configuration,
            prompt: prompt,
            startedAt: startedAt,
            matchingPromptCountBeforeRun: matchingPromptCountBeforeRun
        )
    }

    private func recordRun(
        _ outcome: ChatGenerationOutcome,
        configuration: FoundationLabExperimentConfiguration,
        prompt: String,
        startedAt: Date,
        matchingPromptCountBeforeRun: Int
    ) {
        let response: String
        let errorMessage: String?
        let status: FoundationLabExperimentRun.Status
        switch outcome {
        case .succeeded(let content):
            response = content
            errorMessage = nil
            status = .succeeded
        case .cancelled:
            response = ""
            errorMessage = nil
            status = .cancelled
        case .failed(let message):
            response = ""
            errorMessage = message
            status = .failed
        case .notStarted:
            return
        }
        let events = capturedRunEvents(
            ensuringPrompt: prompt,
            startedAt: startedAt,
            matchingPromptCountBeforeRun: matchingPromptCountBeforeRun
        )

        let run = FoundationLabExperimentRun(
            configuration: configuration,
            prompt: prompt,
            response: response,
            startedAt: startedAt,
            duration: Date.now.timeIntervalSince(startedAt),
            provider: "Apple Foundation Models",
            modelIdentifier: modelIdentifier(for: configuration.modelRuntime),
            tokenCount: viewModel.currentTokenCount,
            tokenUsage: viewModel.currentTokenUsage,
            errorMessage: errorMessage,
            status: status,
            events: events
        )
        experimentStore.record(run)
    }

    private func configurationSnapshot(prompt: String? = nil) -> FoundationLabExperimentConfiguration {
        var configuration = experimentStore.activeExperiment
        configuration.prompt = prompt ?? configuration.prompt
        configuration.modifiedAt = .now
        return configuration
    }

    private func applyInspectorConfiguration() {
        let configuration = ensureConfigurationIsApplied(configurationSnapshot())
        experimentStore.updateActiveExperiment(configuration)
        scrollID = "bottom"
    }

    private func createExperiment() {
        experimentStore.newExperiment()
        isPromptFocused = true
    }

    private func requestNewExperiment() {
        if experimentStore.hasUnsentPrompt
            || (experimentStore.hasUnsavedActiveExperiment && hasMeaningfulActiveExperiment) {
            showsDiscardConfirmation = true
        } else {
            createExperiment()
        }
    }

    private func saveExperiment() async {
        let configuration = ensureConfigurationIsApplied(configurationSnapshot())
        experimentStore.updateActiveExperiment(configuration)
        await experimentStore.saveActiveExperiment()
    }

    private func requestSaveExperiment() {
        Task {
            await saveExperiment()
        }
    }

    private func dismissInspector() {
        showsInspector = false
    }

    private func prepareVoiceRun(prompt: String) {
        let configuration = ensureConfigurationIsApplied(configurationSnapshot(), beforeRun: true)
        experimentStore.updateActiveExperiment(configuration)
        pendingVoiceConfiguration = configuration
        pendingVoiceMatchingPromptCount = transcriptPromptCount(matching: prompt)
        isRecordingRun = true
    }

    private func recordVoiceRun(
        prompt: String,
        outcome: ChatGenerationOutcome,
        startedAt: Date
    ) {
        var configuration = pendingVoiceConfiguration ?? configurationSnapshot()
        configuration.prompt = prompt
        configuration.modifiedAt = .now
        experimentStore.updateActiveExperiment(configuration)
        pendingVoiceConfiguration = nil

        recordRun(
            outcome,
            configuration: configuration,
            prompt: prompt,
            startedAt: startedAt,
            matchingPromptCountBeforeRun: pendingVoiceMatchingPromptCount
        )
        isRecordingRun = false
    }

    private func ensureConfigurationIsApplied(
        _ configuration: FoundationLabExperimentConfiguration,
        beforeRun: Bool = false
    ) -> FoundationLabExperimentConfiguration {
        let normalizedConfiguration = configuration.normalized
        viewModel.applyGenerationOptions(normalizedConfiguration.generationOptions)
        guard (beforeRun && viewModel.needsDateRefreshBeforeRun) || requiresSessionRebuild(
            normalizedConfiguration,
            comparedWith: viewModel.appliedExperimentConfiguration
        ) else {
            return normalizedConfiguration
        }

        let effectiveConfiguration = viewModel.applyExperiment(normalizedConfiguration)
        return effectiveConfiguration
    }

    private func requiresSessionRebuild(
        _ configuration: FoundationLabExperimentConfiguration,
        comparedWith appliedConfiguration: FoundationLabExperimentConfiguration?
    ) -> Bool {
        guard let appliedConfiguration else { return true }
        return configuration.instructions != appliedConfiguration.instructions
            || configuration.modelRuntime != appliedConfiguration.modelRuntime
            || configuration.reasoningLevel != appliedConfiguration.reasoningLevel
            || configuration.selectedTools != appliedConfiguration.selectedTools
    }

    private func modelIdentifier(for runtime: FoundationModelRuntime) -> String {
        switch runtime {
        case .onDevice:
            return "SystemLanguageModel"
        case .privateCloudCompute:
            return "PrivateCloudComputeLanguageModel"
        }
    }

    private var hasMeaningfulActiveExperiment: Bool {
        let configuration = experimentStore.activeExperiment
        let isDefaultName = configuration.name.isEmpty
            || configuration.name == "Untitled Experiment"
            || configuration.name == String(localized: "Untitled Experiment")
        return !isDefaultName
            || !configuration.summary.isEmpty
            || !configuration.prompt.isEmpty
            || !configuration.instructions.isEmpty
            || !configuration.selectedTools.isEmpty
            || viewModel.session.transcript.count > 1
    }

    private func capturedRunEvents(
        ensuringPrompt currentPrompt: String? = nil,
        startedAt: Date? = nil,
        matchingPromptCountBeforeRun: Int = 0
    ) -> [FoundationLabExperimentEvent] {
        var events = viewModel.session.transcript.flatMap { capturedEvents(for: $0) }
        let capturedPromptCount = currentPrompt.map { prompt in
            events.count(where: { $0.role == .user && $0.text == prompt })
        } ?? 0
        if let currentPrompt, capturedPromptCount <= matchingPromptCountBeforeRun {
            events.append(
                FoundationLabExperimentEvent(
                    role: .user,
                    text: currentPrompt,
                    timestamp: startedAt
                )
            )
        }

        return events
    }

    private func transcriptPromptCount(matching text: String) -> Int {
        viewModel.session.transcript.count(where: { entry in
            guard case .prompt(let prompt) = entry else { return false }
            return transcriptText(from: prompt.segments) == text
        })
    }

    private func capturedEvents(for entry: Transcript.Entry) -> [FoundationLabExperimentEvent] {
        switch entry {
        case .instructions(let instructions):
            return [FoundationLabExperimentEvent(role: .system, text: transcriptText(from: instructions.segments))]
        case .prompt(let prompt):
            return [FoundationLabExperimentEvent(role: .user, text: transcriptText(from: prompt.segments))]
        case .response(let response):
            return [FoundationLabExperimentEvent(role: .assistant, text: transcriptText(from: response.segments))]
        case .toolCalls(let calls):
            return calls.map { call in
                FoundationLabExperimentEvent(
                    role: .assistant,
                    kind: .toolCall,
                    text: call.arguments.jsonString,
                    toolName: call.toolName
                )
            }
        case .toolOutput(let output):
            return [FoundationLabExperimentEvent(
                role: .tool,
                kind: .toolResult,
                text: transcriptText(from: output.segments),
                toolName: output.toolName
            )]
        case .reasoning(let reasoning):
            if #available(iOS 27.0, macOS 27.0, visionOS 27.0, watchOS 27.0, *) {
                return [FoundationLabExperimentEvent(
                    role: .assistant,
                    kind: .reasoning,
                    text: transcriptText(from: reasoning.segments)
                )]
            }
            return []
        case .data(let data):
            if #available(iOS 27.2, macOS 27.2, visionOS 27.2, *) {
                return [FoundationLabExperimentEvent(
                    role: .assistant,
                    text: "[Data: \(data.contentType.summary(of: data.content))]"
                )]
            }
            return []
        @unknown default:
            return []
        }
    }

    private func transcriptText(from segments: [Transcript.Segment]) -> String {
        segments.compactMap { segment -> String? in
            switch segment {
            case .text(let text):
                return text.content
            case .structure(let structure):
                return structure.content.jsonString
            case .attachment(let attachment):
                if #available(iOS 27.0, macOS 27.0, visionOS 27.0, watchOS 27.0, *) {
                    if let label = attachment.label { return "[Attachment: \(label)]" }
                    if case .image = attachment.content { return "[Image attachment]" }
                    return "[Data attachment]"
                }
                return nil
            @unknown default:
                return nil
            }
        }
        .joined(separator: "\n")
    }
}

#Preview {
    NavigationStack {
        PlaygroundView(viewModel: ChatViewModel())
    }
    .environment(ExperimentStore.shared)
    .environment(NavigationCoordinator.shared)
}
