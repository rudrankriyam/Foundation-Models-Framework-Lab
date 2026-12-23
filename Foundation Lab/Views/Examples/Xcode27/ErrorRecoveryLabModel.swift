//
//  ErrorRecoveryLabModel.swift
//  FoundationLab
//

import Foundation
import FoundationModels
import Observation

@available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@MainActor
@Observable
final class ErrorRecoveryLabModel {
    var scenario = ErrorRecoveryScenario.contextOverflow {
        didSet {
            if scenario != oldValue {
                clearOutcome()
            }
        }
    }
    private(set) var result: ErrorRecoveryResult?
    private(set) var message: String?
    private(set) var didFail = false
    private(set) var isRunning = false

    private var runTask: Task<Void, Never>?

    var unavailableMessage: String? {
        SystemLanguageModel.default.unavailableMessage
    }

    func run() {
        guard !isRunning else { return }
        clearOutcome()
        isRunning = true
        let scenario = scenario

        runTask = Task {
            defer { isRunning = false }
            do {
                let outcome = try await ErrorRecoveryRunner().run(scenario)
                try Task.checkCancellation()
                result = outcome
                if outcome == nil {
                    message = String(localized: "The model answered without an error this time.")
                }
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                didFail = true
                message = FoundationModelsErrorHandler.handleError(error)
            }
        }
    }

    func cancel() {
        runTask?.cancel()
    }

    private func clearOutcome() {
        result = nil
        message = nil
        didFail = false
    }
}
