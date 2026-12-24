//
//  SpeechRecognizer.swift
//  Foundation Lab
//
//  Created by Rudrank Riyam on 10/27/25.
//

import Foundation
import FoundationLabCore
import Speech
import AVFoundation
import Accelerate
import OSLog

// MARK: - Recognition State

enum SpeechRecognitionState {
    case idle
    case listening(partialText: String = "")
    case completed(finalText: String)
    case error(SpeechRecognitionError)

    var isListening: Bool {
        if case .listening = self {
            return true
        }
        return false
    }

    var partialText: String {
        if case .listening(let text) = self {
            return text
        }
        return ""
    }

    var finalText: String {
        if case .completed(let text) = self {
            return text
        }
        return ""
    }

    var error: SpeechRecognitionError? {
        if case .error(let error) = self {
            return error
        }
        return nil
    }
}

// MARK: - Recognition Errors

enum SpeechRecognitionError: LocalizedError, Equatable {
    case notAuthorized
    case recognizerNotAvailable
    case audioSessionFailed
    case recognitionFailed(String)

    var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return String(localized: "Allow Speech Recognition in Settings, then try again.")
        case .recognizerNotAvailable:
            return String(localized: "Speech recognition is not available on this device.")
        case .audioSessionFailed:
            return String(localized: "Voice input couldn’t start because the audio session isn’t available.")
        case .recognitionFailed(let message):
            return String(localized: "Speech recognition stopped unexpectedly. \(message)")
        }
    }

    static func == (lhs: SpeechRecognitionError, rhs: SpeechRecognitionError) -> Bool {
        switch (lhs, rhs) {
        case (.notAuthorized, .notAuthorized):
            return true
        case (.recognizerNotAvailable, .recognizerNotAvailable):
            return true
        case (.audioSessionFailed, .audioSessionFailed):
            return true
        case (.recognitionFailed(let lhsMessage), .recognitionFailed(let rhsMessage)):
            return lhsMessage == rhsMessage
        default:
            return false
        }
    }
}

// MARK: - Speech Recognition Service Protocol

/// Protocol defining the interface for speech recognition functionality
@MainActor
protocol SpeechRecognitionService: AnyObject {
    /// Current recognition state
    var state: SpeechRecognitionState { get }

    /// Register a handler for recognition state updates
    @discardableResult
    func addStateChangeHandler(_ handler: @escaping (SpeechRecognitionState) -> Void) -> UUID

    /// Remove a previously registered state change handler
    func removeStateChangeHandler(_ token: UUID)

    /// Whether the service has microphone permission
    var hasPermission: Bool { get }

    /// Current audio amplitude for visual feedback
    var currentAmplitude: Double { get }

    /// Request microphone permission for speech recognition
    /// - Returns: True if permission granted, false otherwise
    func requestPermission() async -> Bool

    /// Start speech recognition
    /// - Throws: SpeechRecognitionError if recognition cannot be started
    func startRecognition() async throws

    /// Stop speech recognition and return to idle state
    func stopRecognition()
}

@Observable
@MainActor
class SpeechRecognizer: NSObject, SpeechRecognitionService {
    var state: SpeechRecognitionState = .idle {
        didSet { notifyStateHandlers() }
    }

    /// Async sequence of state changes for Swift concurrency
    var stateValues: AsyncStream<SpeechRecognitionState> {
        AsyncStream { [weak self] continuation in
            guard let self = self else {
                continuation.finish()
                return
            }

            let token = addStateChangeHandler { state in
                continuation.yield(state)
            }
            continuation.onTermination = { [weak self] _ in
                guard let self = self else { return }
                Task { @MainActor in
                    self.removeStateChangeHandler(token)
                }
            }
        }
    }

    var hasPermission = false
    var currentAmplitude: Double = 0

    let logger = VoiceLogging.recognition
    let speechRecognizer = SFSpeechRecognizer() ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    var recognitionTask: SFSpeechRecognitionTask?
    private(set) var audioEngine = AVAudioEngine()
    private var stateHandlers: [UUID: (SpeechRecognitionState) -> Void] = [:]
    var audioBufferCount = 0
    var activeTapID: UUID?
    private var activeStartID: UUID?
    private var audioSessionLease = UUID()

    var transcript = SpeechTranscript()

    // Amplitude monitoring parameters
    var amplitudeHistory: [Double] = []
    let historySize = 10
    let smoothingFactor = 0.8

    override init() {
        super.init()
        speechRecognizer?.delegate = self

        // Check initial permission status
        let authStatus = SFSpeechRecognizer.authorizationStatus()
        hasPermission = authStatus == .authorized

        observeAudioEngineConfiguration()
    }

    @discardableResult
    func addStateChangeHandler(_ handler: @escaping (SpeechRecognitionState) -> Void) -> UUID {
        let token = UUID()
        stateHandlers[token] = handler
        handler(state)
        return token
    }

    func removeStateChangeHandler(_ token: UUID) {
        stateHandlers[token] = nil
    }

    func requestPermission() async -> Bool {
        let authorizationStatus = await SpeechAuthorizationRequester.request()

        switch authorizationStatus {
        case .authorized:
            hasPermission = true
            return true
        case .denied, .restricted:
            hasPermission = false
            state = .error(.notAuthorized)
            return false
        case .notDetermined:
            hasPermission = false
            return false
        @unknown default:
            hasPermission = false
            return false
        }
    }

    func startRecognition() async throws {
        logger.info("START RECOGNITION CALLED")

        try validateAuthorization()
        try ensureRecognizerAvailable()
        cleanUpIfCurrentlyListening()
        let startID = UUID()
        activeStartID = startID
        audioSessionLease = startID
        do {
            try await configureAudioSessionIfNeeded(lease: startID)
        } catch {
            guard activeStartID == startID else { throw CancellationError() }
            throw error
        }
        guard activeStartID == startID else { throw CancellationError() }
        try Task.checkCancellation()

        replaceAudioEngine()
        transcript = SpeechTranscript()
        startRecognitionRequest()
        try prepareAudioEngine()

        state = .listening()
        logger.info("START RECOGNITION COMPLETED SUCCESSFULLY")
    }

    func stopRecognition() {
        logger.info("STOP RECOGNITION CALLED")
        activeStartID = nil

        // If we're listening and have partial text, complete with that text
        if case .listening(let partialText) = state,
           !partialText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if VoiceLogging.isVerboseEnabled {
                logger.debug("Completing with partial text: \(partialText, privacy: .public)")
            }
            state = .completed(finalText: partialText)
        } else {
            logger.debug("No partial text to use, setting to idle")
            state = .idle
        }

        currentAmplitude = 0

        // Clean up resources
        cleanupRecognition()

        // Deactivate audio session to allow speech synthesis
#if !os(macOS)
        guard let deactivation = AudioSessionLeaseCoordinator.voice.deactivate(audioSessionLease, using: {
            try await Self.deactivateAudioSession()
        }) else { return }
        Task { @MainActor in
            do {
                try await deactivation.value
                logger.debug("Deactivated audio session after speech recognition")
            } catch {
                logger.error("Failed to deactivate audio session: \(error.localizedDescription, privacy: .public)")
            }
        }
#endif
    }

    // MARK: - Private Helper Methods

    private func validateAuthorization() throws {
        let authStatus = SFSpeechRecognizer.authorizationStatus()
        logger.debug("Authorization status: \(authStatus.rawValue)")

        guard authStatus == .authorized else {
            hasPermission = false
            let error = SpeechRecognitionError.notAuthorized
            state = .error(error)
            logger.error("Authorization failed")
            throw error
        }

        hasPermission = true
    }

    private func ensureRecognizerAvailable() throws {
        let isAvailable = speechRecognizer?.isAvailable ?? false
        logger.debug("Speech recognizer available: \(isAvailable)")

        guard isAvailable else {
            let error = SpeechRecognitionError.recognizerNotAvailable
            state = .error(error)
            logger.error("Speech recognizer not available")
            throw error
        }
    }

    private func cleanUpIfCurrentlyListening() {
        guard case .listening = state else {
            logger.debug("Not currently listening, skipping cleanup")
            return
        }

        logger.debug("Currently listening, performing basic cleanup")

        if let task = recognitionTask {
            task.cancel()
            recognitionTask = nil
        }

        if let request = recognitionRequest {
            request.endAudio()
            recognitionRequest = nil
        }

        if audioEngine.isRunning {
            audioEngine.stop()
        }

        let inputNode = audioEngine.inputNode
        if inputNode.numberOfInputs > 0 {
            inputNode.removeTap(onBus: 0)
        }

        state = .idle
        currentAmplitude = 0
    }

    private func cleanupRecognition() {
        logger.debug("CLEANUP RECOGNITION")

        if let task = recognitionTask {
            task.cancel()
            recognitionTask = nil
        }

        if let request = recognitionRequest {
            request.endAudio()
            recognitionRequest = nil
        }

        if audioEngine.isRunning {
            audioEngine.stop()
        }

        let inputNode = audioEngine.inputNode
        if inputNode.numberOfInputs > 0 {
            inputNode.removeTap(onBus: 0)
        }

        logger.debug("CLEANUP COMPLETED")
    }

    private func notifyStateHandlers() {
        // Copy handlers to avoid "Dictionary was modified during iteration" crash
        let handlers = Array(stateHandlers.values)
        for handler in handlers {
            handler(state)
        }
    }
}

// MARK: - Audio Hardware
private extension SpeechRecognizer {
    func observeAudioEngineConfiguration() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(audioEngineConfigurationDidChange),
            name: .AVAudioEngineConfigurationChange,
            object: audioEngine
        )
    }

    /// A new engine reads the current hardware format, so its tap can't be installed with an old one.
    func replaceAudioEngine() {
        cleanupRecognition()
        NotificationCenter.default.removeObserver(self, name: .AVAudioEngineConfigurationChange, object: audioEngine)
        audioEngine = AVAudioEngine()
        observeAudioEngineConfiguration()
    }

    /// The engine stops itself when the input hardware's format changes.
    @objc nonisolated func audioEngineConfigurationDidChange() {
        Task { @MainActor [weak self] in
            self?.resumeAfterConfigurationChange()
        }
    }

    func resumeAfterConfigurationChange() {
        guard state.isListening, !audioEngine.isRunning else { return }

        logger.info("Audio input changed, restarting recognition")
        transcript.interruptRequest()
        replaceAudioEngine()
        startRecognitionRequest()
        do {
            try prepareAudioEngine()
            state = .listening(partialText: transcript.text)
        } catch {
            logger.error("Could not resume after the audio input changed")
        }
    }

#if !os(macOS)
    @concurrent
    nonisolated static func deactivateAudioSession() async throws {
        let audioSession = AVAudioSession.sharedInstance()
        if #available(iOS 27.0, visionOS 27.0, *) {
            let didDeactivate = try await audioSession.deactivate(options: .notifyOthersOnDeactivation)
            guard didDeactivate else {
                throw SpeechRecognitionError.audioSessionFailed
            }
            return
        }
        try audioSession.setActive(false, options: .notifyOthersOnDeactivation)
    }
#endif
}

// MARK: - SFSpeechRecognitionTaskDelegate
extension SpeechRecognizer: SFSpeechRecognitionTaskDelegate {
    nonisolated func speechRecognitionTask(
        _ task: SFSpeechRecognitionTask,
        didFinishRecognition recognitionResult: SFSpeechRecognitionResult
    ) {
        guard VoiceLogging.isVerboseEnabled else { return }
        let transcript = recognitionResult.bestTranscription.formattedString
        VoiceLogging.recognition.debug("Task delegate final result: \(transcript, privacy: .public)")
    }

    nonisolated func speechRecognitionTaskFinishedReadingAudio(_ task: SFSpeechRecognitionTask) {
        guard VoiceLogging.isVerboseEnabled else { return }
        VoiceLogging.recognition.debug("Task delegate: finished reading audio")
    }

    nonisolated func speechRecognitionTaskWasCancelled(_ task: SFSpeechRecognitionTask) {
        guard VoiceLogging.isVerboseEnabled else { return }
        VoiceLogging.recognition.debug("Task delegate: task cancelled")
    }

    nonisolated func speechRecognitionTask(_ task: SFSpeechRecognitionTask, didFinishSuccessfully successfully: Bool) {
        guard VoiceLogging.isVerboseEnabled else { return }
        VoiceLogging.recognition.debug("Task delegate finished successfully=\(successfully)")
    }
}

// MARK: - SFSpeechRecognizerDelegate
extension SpeechRecognizer: SFSpeechRecognizerDelegate {
    nonisolated func speechRecognizer(_ speechRecognizer: SFSpeechRecognizer, availabilityDidChange available: Bool) {
        Task { @MainActor in
            if !available {
                VoiceLogging.recognition.error("Speech recognizer availability changed to false")
                self.state = .error(.recognizerNotAvailable)
                self.stopRecognition()
            }
        }
    }
}
