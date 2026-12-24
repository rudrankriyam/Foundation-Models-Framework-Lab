import Foundation
import FoundationLabCore
import FoundationModelsKit
import FoundationModels

extension ChatViewModel {
    func tearDown() {
        cancelGeneration()
        suspendVoiceMode()
    }

    /// Releases microphone and speech resources without canceling an active text response.
    func suspendVoiceMode() {
        activeVoiceStartID = nil
        stopSpeechObservation()
        speechRecognizer?.stopRecognition()
        speechRecognizer = nil
        speechSynthesizer.cancelSpeaking()
        // The open alert's title depends on the error state. Dismissing the alert clears it.
        if !(voiceState.isError && showError) {
            voiceState = .idle
        }
    }

    func startVoiceMode() async {
        guard let startID = beginVoiceStart() else { return }

        let granted = await permissionManager.requestAllPermissions()
        guard canContinueVoiceStart(startID) else { return }
        guard granted else {
            handleVoiceError(permissionManager.permissionAlertMessage)
            return
        }

        await activateVoiceRecognizer(for: startID)
    }

    private func beginVoiceStart() -> UUID? {
        guard !isLoading, !session.isResponding else { return nil }

        if case .error = voiceState {
            errorMessage = nil
            showError = false
            voiceState = .idle
        } else if voiceState.isActive {
            return nil
        }

        let startID = UUID()
        activeVoiceStartID = startID
        voiceState = .preparing
        return startID
    }

    private func activateVoiceRecognizer(for startID: UUID) async {
        conversationEngine.prewarm()
        stopSpeechObservation()
        speechRecognizer?.stopRecognition()
        speechRecognizer = nil

        let recognizer: SpeechRecognizer
        do {
            recognizer = try await makeStartedSpeechRecognizer()
        } catch is CancellationError {
            abandonVoiceStart(startID)
            return
        } catch {
            guard activeVoiceStartID == startID else { return }
            handleVoiceError(error.localizedDescription)
            return
        }

        guard canContinueVoiceStart(startID) else {
            recognizer.stopRecognition()
            return
        }
        speechRecognizer = recognizer
        activeVoiceStartID = nil
        voiceState = .listening(partialText: "")
        startSpeechObservation()
    }

    private func canContinueVoiceStart(_ startID: UUID) -> Bool {
        if Task.isCancelled {
            abandonVoiceStart(startID)
            return false
        }
        guard activeVoiceStartID == startID, case .preparing = voiceState else { return false }
        return true
    }

    private func abandonVoiceStart(_ startID: UUID) {
        guard activeVoiceStartID == startID else { return }
        activeVoiceStartID = nil
        voiceState = .idle
    }

    func cancelVoiceMode() {
        suspendVoiceMode()
        errorMessage = nil
        showError = false
    }

    func stopSpeaking() {
        guard case .speaking = voiceState else { return }
        speechSynthesizer.cancelSpeaking()
    }

    func stopVoiceModeAndSend(
        willGenerate: (String) -> Void,
        didGenerate: (String, ChatGenerationOutcome) -> Void
    ) async {
        guard case .listening(let text) = voiceState else { return }
        guard !isLoading, !session.isResponding else { return }

        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else {
            cancelVoiceMode()
            return
        }

        guard let recognizer = speechRecognizer else {
            handleVoiceError(String(localized: "Speech recognizer not initialized"))
            return
        }
        recognizer.stopRecognition()
        voiceState = .processing
        willGenerate(trimmedText)
        isLoading = true

        let response: String
        do {
            response = try await conversationEngine.sendMessage(
                trimmedText,
                generationOptions: generationOptions
            )
        } catch is CancellationError {
            isLoading = false
            voiceState = .idle
            didGenerate(trimmedText, .cancelled)
            return
        } catch {
            isLoading = false
            let failureMessage = message(for: error)
            handleVoiceError(failureMessage)
            didGenerate(trimmedText, .failed(failureMessage))
            return
        }

        isLoading = false
        syncConversationState()
        didGenerate(trimmedText, .succeeded(response))
        guard case .processing = voiceState else { return }
        voiceState = .speaking(response: response)
        await speak(response)
    }
}

extension ChatViewModel {
    func speak(_ response: String) async {
        do {
            try await speechSynthesizer.synthesizeAndSpeak(text: response)
            guard case .speaking = voiceState else { return }
            await restartListening()
        } catch let synthError as SpeechSynthesizerError {
            if case .cancelled = synthError {
                guard case .speaking = voiceState else { return }
                await restartListening()
                return
            }
            handleVoiceError(synthError.localizedDescription)
        } catch {
            handleVoiceError(error.localizedDescription)
        }
    }

    func makeStartedSpeechRecognizer() async throws -> SpeechRecognizer {
        let recognizer = SpeechRecognizer()
        do {
            try await recognizer.startRecognition()
            return recognizer
        } catch {
            recognizer.stopRecognition()
            throw error
        }
    }

    func startSpeechObservation() {
        stopSpeechObservation()
        speechObservationTask = Task { @MainActor [weak self] in
            await self?.observeSpeechState()
        }
    }

    func stopSpeechObservation() {
        speechObservationTask?.cancel()
        speechObservationTask = nil
    }

    func restartListening() async {
        guard let recognizer = speechRecognizer else {
            handleVoiceError(String(localized: "Speech recognizer not initialized"))
            return
        }

        do {
            try await recognizer.startRecognition()
            try Task.checkCancellation()
            guard speechRecognizer === recognizer else { return }
            voiceState = .listening(partialText: "")
        } catch is CancellationError {
            return
        } catch {
            guard speechRecognizer === recognizer else { return }
            handleVoiceError(error.localizedDescription)
        }
    }

    func handleVoiceError(_ message: String) {
        activeVoiceStartID = nil
        stopSpeechObservation()
        speechRecognizer?.stopRecognition()
        speechRecognizer = nil
        errorMessage = message
        showError = true
        voiceState = .error(message: message)
    }

    func message(for error: Error) -> String {
        let handledMessage = FoundationModelsErrorHandler.handleError(error)
        let opaqueFailure = handledMessage.contains("GenerationError error -1")
            || handledMessage.contains("LanguageModel-Error error -1")
            || error.localizedDescription.contains("GenerationError error -1")
            || error.localizedDescription.contains("LanguageModel-Error error -1")

        if selectedModelRuntime == .onDevice {
            if opaqueFailure {
                return String(
                    localized: """
                    The on-device model could not start. Make sure Apple Intelligence is enabled \
                    and ready, then try again.
                    """
                )
            }
            return handledMessage
        }

        if handledMessage.hasPrefix("PCC ") {
            return handledMessage
        }
        if opaqueFailure {
            return String(
                localized: """
                PCC request failed. Private Cloud Compute is available, but this app may be missing \
                the PCC entitlement or a matching provisioning profile.

                Confirm com.apple.developer.private-cloud-compute is present, then try again. \
                Details: \(handledMessage)
                """
            )
        }
        return String(localized: "The Private Cloud Compute request failed. \(handledMessage)")
    }

    func observeSpeechState() async {
        guard let recognizer = speechRecognizer else { return }

        for await state in recognizer.stateValues {
            switch state {
            case .listening(let partialText):
                if case .listening = voiceState {
                    voiceState = .listening(partialText: partialText)
                }
            case .completed(let finalText):
                // Recognition ended by itself, so the text waits in the prompt field.
                if case .listening = voiceState {
                    let typedText = draftPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
                    draftPrompt = typedText.isEmpty ? finalText : typedText + " " + finalText
                    suspendVoiceMode()
                    return
                }
            case .error(let speechError):
                handleVoiceError(speechError.localizedDescription)
            case .idle:
                break
            }
        }
    }
}
