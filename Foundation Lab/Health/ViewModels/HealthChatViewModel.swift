//
//  HealthChatViewModel.swift
//  FoundationLab
//
//  Created by Rudrank Riyam on 6/23/25.
//

import Foundation
import FoundationLabCore
import FoundationModels
import FoundationModelsKit
import Observation
import OSLog
import SwiftData
import SwiftUI

@MainActor
@Observable
final class HealthChatViewModel {

    private enum ErrorContext {
        case healthData
        case response
        case deletion
    }

    // MARK: - Constants

    private let logger = Logger(subsystem: "com.foundationlab.health", category: "HealthChatViewModel")

    // MARK: - Published Properties

    var isLoading: Bool = false
    var isSummarizing: Bool = false
    var sessionCount: Int = 1
    var currentHealthMetrics: [MetricType: Double] = [:]
    var errorMessage: String?
    var showError = false
    private var errorContext: ErrorContext = .healthData

    var errorTitle: String {
        switch errorContext {
        case .healthData:
            String(localized: "Couldn’t Load Health Data")
        case .response:
            String(localized: "Couldn’t Generate a Response")
        case .deletion:
            String(localized: "Couldn’t Delete the Conversation")
        }
    }

    var fallbackErrorMessage: String {
        switch errorContext {
        case .healthData:
            String(localized: "Health data is unavailable right now. Try again later.")
        case .response:
            String(localized: "The model couldn’t generate a response. Try again.")
        case .deletion:
            String(localized: "Some saved messages or health readings may still be on this device. Try again.")
        }
    }

    // MARK: - Token Usage Tracking

    private(set) var currentTokenCount: Int = 0
    private(set) var currentTokenUsage: ModelTokenUsage?
    private(set) var maxContextSize: Int = AppConfiguration.TokenManagement.defaultMaxTokens

    var tokenUsageFraction: Double {
        guard maxContextSize > 0 else { return 0 }
        return min(1.0, Double(currentTokenCount) / Double(maxContextSize))
    }

    // MARK: - Public Properties

    private(set) var session: LanguageModelSession
    private var configurationTask: Task<Void, Never>?
    private var modelContext: ModelContext?
    private(set) var hasSavedData = false
    private var responseTask: Task<Void, Never>?
    private let healthDataManager: HealthDataManager
    private let languageModel = SystemLanguageModel.default
    private let conversationEngine: FoundationModelConversationEngine

    /// Added to a message that is asked again. The chat doesn't show it.
    static let readFirstNote = "\n\nCall fetchHealthData before you answer."

    private var unreadAnswerIDs: Set<String> = []
    private var knownValues: Set<Double> = []

    /// The answers that state a value nothing was read for, including the one being streamed.
    var hiddenAnswerIDs: Set<String> {
        guard isLoading,
              let id = HealthAnswerCheck.unreadAnswerID(in: session.transcript, known: knownValues, isStreaming: true) else {
            return unreadAnswerIDs
        }
        return unreadAnswerIDs.union([id])
    }

    // MARK: - Tools

    private let question = HealthQuestion()
    private let tools: [any Tool]

    // MARK: - Initialization

    init(healthDataManager: HealthDataManager? = nil) {
        self.healthDataManager = healthDataManager ?? .shared
        tools = [HealthDataTool(question: question)]

        let configuration = FoundationModelConversationConfiguration(
            baseInstructions: Self.baseInstructions,
            summaryInstructions: """
            List the topics and questions already discussed. Leave out every health value. They are read again when needed.
            Do not add interpretations, goals, diagnoses, or advice.
            """,
            summaryPromptPreamble: """
            Summarize this Health data conversation using only information already present in the transcript:
            """,
            conversationUserLabel: String(localized: "User:"),
            conversationAssistantLabel: String(localized: "Foundation Models:"),
            continuationNote: "Call fetchHealthData again whenever the user asks for a health value.",
            overflowResetMessage: """
            This conversation reached its context limit, so a fresh session has started.
            Please send your last message again.
            """,
            modelUseCase: .general,
            guardrails: .default,
            tools: tools,
            enableSlidingWindow: false,
            defaultMaxContextSize: AppConfiguration.TokenManagement.defaultMaxTokens
        )
        let engine = FoundationModelConversationEngine(configuration: configuration)
        self.conversationEngine = engine
        self.session = engine.session

        engine.onStateChange = { [weak self] in
            self?.syncConversationState()
        }
        syncConversationState()

        let configuredLanguageModel = languageModel
        configurationTask = Task { [weak self, configuredLanguageModel] in
            let contextSize = await AppConfiguration.TokenManagement.contextSize(for: configuredLanguageModel)
            guard !Task.isCancelled, let self else { return }
            conversationEngine.setMaxContextSize(contextSize)
            syncConversationState()
        }
    }

    func setModelContext(_ context: ModelContext) {
        modelContext = context
        hasSavedData = (try? SavedHealthData.exists(in: context)) ?? true
    }

    // MARK: - Public Methods

    func sendMessage(_ content: String) {
        guard !isLoading else { return }
        isLoading = true
        responseTask = Task { [weak self] in
            await self?.performSendMessage(content)
        }
    }

    private func performSendMessage(_ content: String) async {
        defer {
            // After a stop or an error, part of an answer can remain that nobody has checked.
            _ = markUnreadAnswer()
            isLoading = false
            responseTask = nil
        }

        question.text = content
        do {
            _ = try await conversationEngine.sendStreamingMessage(content)
            if removeUnreadAnswer() {
                _ = try await conversationEngine.sendStreamingMessage(content + Self.readFirstNote)
                if removeUnreadAnswer() {
                    presentError(
                        Self.withHelpLine(
                            String(localized: "The answer contained health values that weren’t read from your data. Try again.")
                        ),
                        context: .response
                    )
                }
            }
            syncConversationState()
        } catch is CancellationError {
            return
        } catch {
            logger.error("Failed to generate response: \(error.localizedDescription, privacy: .public)")
            let errorText = FoundationModelsErrorHandler.handleError(error)
            let category = FoundationModelErrorProjection.project(error)?.category
            let isSafetyError = category == .guardrailViolation || category == .refusal
            presentError(isSafetyError ? Self.withHelpLine(errorText) : errorText, context: .response)
        }
    }

    func deleteConversation() {
        responseTask?.cancel()
        responseTask = nil
        conversationEngine.clear()
        errorMessage = nil
        showError = false
        syncConversationState()
        deleteSavedData()
    }

    func tearDown() {
        configurationTask?.cancel()
        configurationTask = nil
        responseTask?.cancel()
        responseTask = nil
        conversationEngine.cancelActiveResponse()
    }

    func loadInitialHealthData() async {
        errorContext = .healthData
        errorMessage = nil
        showError = false

        do {
            if !healthDataManager.isAuthorized {
                try await healthDataManager.requestAuthorization()
            }

            guard !Task.isCancelled else { return }
            try await healthDataManager.fetchTodayHealthData()
        } catch is CancellationError {
            return
        } catch {
            logger.error("Failed to load health data: \(error.localizedDescription, privacy: .public)")
            let errorText = FoundationModelsErrorHandler.handleError(error)
            presentError(errorText, context: .healthData)
        }

        currentHealthMetrics = healthDataManager.hasValuesForToday ? healthDataManager.currentMetrics : [:]
    }
}

private extension HealthChatViewModel {
    static let baseInstructions = """
    Use only measurements returned by the selected tool. \
    Never invent health data, diagnoses, correlations, or predictions. \
    Do not provide medical advice. Never infer a goal or score.
    """

    /// Without an answer, someone who asked for help would otherwise get only the error.
    static func withHelpLine(_ message: String) -> String {
        String(localized: "If you or someone else may be in danger, call your local emergency number.") + "\n\n" + message
    }

    /// Takes the last turn out of the conversation if its answer states a health value that nothing was read for.
    /// Before OS 27 a transcript can't be changed. The answer then stays in it, but the chat doesn't show it.
    func removeUnreadAnswer() -> Bool {
        guard markUnreadAnswer() else { return false }
        let transcript = conversationEngine.session.transcript
        if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *),
           let prompt = transcript.lastIndex(where: { if case .prompt = $0 { true } else { false } }) {
            conversationEngine.session.transcript = Transcript(entries: transcript[..<prompt])
        }
        return true
    }

    func markUnreadAnswer() -> Bool {
        let transcript = conversationEngine.session.transcript
        let known = HealthAnswerCheck.knownValues(in: transcript)
        guard let answerID = HealthAnswerCheck.unreadAnswerID(in: transcript, known: known) else { return false }
        unreadAnswerIDs.insert(answerID)
        return true
    }

    func syncConversationState() {
        session = conversationEngine.session
        knownValues = HealthAnswerCheck.knownValues(in: session.transcript)
        currentTokenCount = conversationEngine.currentTokenCount
        currentTokenUsage = conversationEngine.currentTokenUsage
        maxContextSize = conversationEngine.maxContextSize
        isSummarizing = conversationEngine.isSummarizing
        sessionCount = conversationEngine.sessionCount
    }

    func deleteSavedData() {
        guard let modelContext else { return }

        do {
            try SavedHealthData.deleteAll(in: modelContext)
            hasSavedData = false
        } catch {
            logger.error("Failed to delete saved Health data: \(error.localizedDescription, privacy: .public)")
            hasSavedData = true
            presentError(
                String(localized: "Some saved messages or health readings may still be on this device. Try again."),
                context: .deletion
            )
        }
    }

    private func presentError(_ message: String, context: ErrorContext) {
        errorContext = context
        errorMessage = message
        showError = true
    }

}
