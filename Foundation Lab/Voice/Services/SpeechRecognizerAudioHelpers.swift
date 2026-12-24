//
//  SpeechRecognizerAudioHelpers.swift
//  Foundation Lab
//
//  Created by Rudrank Riyam on 10/27/25.
//

import Foundation
import FoundationLabCore
import Speech
import AVFoundation
import AVFAudio
import Accelerate
import OSLog

nonisolated private func copyAudioBuffer(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
    guard let copiedBuffer = AVAudioPCMBuffer(
        pcmFormat: buffer.format,
        frameCapacity: buffer.frameCapacity
    ) else {
        return nil
    }

    copiedBuffer.frameLength = buffer.frameLength
    let sourceList = UnsafeMutableAudioBufferListPointer(
        UnsafeMutablePointer(mutating: buffer.audioBufferList)
    )
    let destinationList = UnsafeMutableAudioBufferListPointer(
        UnsafeMutablePointer(mutating: copiedBuffer.audioBufferList)
    )

    for index in 0..<sourceList.count {
        let source = sourceList[index]
        var destination = destinationList[index]
        destination.mDataByteSize = source.mDataByteSize
        if let sourceData = source.mData, let destinationData = destination.mData {
            memcpy(destinationData, sourceData, Int(source.mDataByteSize))
        }
        destinationList[index] = destination
    }

    return copiedBuffer
}

/// Owns a deep-copied buffer while it crosses from the real-time audio queue to the main actor.
nonisolated private struct TransferredAudioBuffer: @unchecked Sendable {
    let value: AVAudioPCMBuffer
}

extension SpeechRecognizer {
    nonisolated private static func makeAudioTapHandler(
        for recognizer: SpeechRecognizer,
        tapID: UUID
    ) -> AVAudioNodeTapBlock {
        { [weak recognizer] buffer, _ in
            guard let bufferCopy = copyAudioBuffer(buffer) else { return }
            let transferredBuffer = TransferredAudioBuffer(value: bufferCopy)
            let frameLength = bufferCopy.frameLength

            Task { @MainActor [weak recognizer] in
                guard let recognizer, recognizer.activeTapID == tapID,
                      let request = recognizer.recognitionRequest else { return }
                let bufferCopy = transferredBuffer.value
                request.append(bufferCopy)
                recognizer.transcript.receiveAudio()
                recognizer.processAudioBuffer(bufferCopy)

                if VoiceLogging.isVerboseEnabled {
                    recognizer.audioBufferCount += 1
                    if recognizer.audioBufferCount % 200 == 0 {
                        recognizer.logger.debug(
                            "Processed \(recognizer.audioBufferCount) audio buffers (frameLength=\(frameLength))"
                        )
                    }
                }
            }
        }
    }

    func configureAudioSessionIfNeeded(lease: UUID) async throws {
        logger.debug("Configuring audio session for speech recognition")

        #if !os(macOS)
        do {
            try await AudioSessionLeaseCoordinator.voice.activate(lease) {
                try await Self.configureAudioSession()
            }
            logger.debug("Audio session configured successfully")
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            logger.error("Audio session configuration failed after all attempts")
            state = .error(.audioSessionFailed)
            throw SpeechRecognitionError.audioSessionFailed
        }
        #endif
    }

    #if !os(macOS)
    @concurrent
    nonisolated private static func configureAudioSession() async throws {
        var lastError: Error?

        for attempt in 1...2 {
            do {
                let audioSession = AVAudioSession.sharedInstance()
                try audioSession.setCategory(
                    .playAndRecord,
                    mode: .measurement,
                    options: [.duckOthers, .defaultToSpeaker]
                )
                try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
                return
            } catch {
                lastError = error
                guard attempt == 1 else { break }
                try await Task.sleep(for: .milliseconds(100))
            }
        }

        throw lastError ?? SpeechRecognitionError.audioSessionFailed
    }
    #endif

    func prepareAudioEngine() throws {
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        audioEngine.reset()

        let inputNode = audioEngine.inputNode
        let tapFormat = try determineTapFormat(for: inputNode)

        if inputNode.numberOfInputs > 0 {
            inputNode.removeTap(onBus: 0)
        }

        audioBufferCount = 0
        let tapID = UUID()
        activeTapID = tapID
        let audioTapHandler = Self.makeAudioTapHandler(for: self, tapID: tapID)
        inputNode.installTap(
            onBus: 0,
            bufferSize: 1024,
            format: tapFormat,
            block: audioTapHandler
        )

        audioEngine.prepare()

        do {
            try audioEngine.start()
            logger.debug("Audio engine started successfully")
        } catch {
            logger.error("Audio engine start failed: \(error.localizedDescription, privacy: .public)")
            state = .error(.audioSessionFailed)
            throw SpeechRecognitionError.audioSessionFailed
        }
    }

    func determineTapFormat(for inputNode: AVAudioInputNode) throws -> AVAudioFormat {
        let hardwareFormat = inputNode.inputFormat(forBus: 0)
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        if VoiceLogging.isVerboseEnabled {
            logger.debug("Hardware sampleRate=\(hardwareFormat.sampleRate, format: .fixed(precision: 2))")
            logger.debug("Hardware channels=\(hardwareFormat.channelCount)")
        }

        guard hardwareFormat.sampleRate > 0, hardwareFormat.channelCount > 0,
              recordingFormat.channelCount > 0, recordingFormat.sampleRate == hardwareFormat.sampleRate else {
            // Installing a tap without a matching hardware format can raise an Objective-C exception.
            logger.error("No usable audio input format is available")
            state = .error(.audioSessionFailed)
            throw SpeechRecognitionError.audioSessionFailed
        }

        logger.debug("Installing tap with the input node's output format")
        return recordingFormat
    }

    func processAudioBuffer(_ buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else {
            return
        }
        let frameLength = Int(buffer.frameLength)

        // Only process if we have valid audio data
        guard frameLength > 0 else { return }

        var rms: Float = 0
        vDSP_rmsqv(channelData, 1, &rms, vDSP_Length(frameLength))

        // Ensure we don't get NaN or invalid values
        guard !rms.isNaN && !rms.isInfinite && rms >= 0 else { return }

        let normalizedAmplitude = Double(min(log10(1 + rms * 9), 1.0))
        let smoothedAmplitude = smoothAmplitude(normalizedAmplitude)

        currentAmplitude = smoothedAmplitude
    }

    func smoothAmplitude(_ newAmplitude: Double) -> Double {
        amplitudeHistory.append(newAmplitude)
        if amplitudeHistory.count > historySize {
            amplitudeHistory.removeFirst()
        }

        var smoothed = amplitudeHistory[0]
        for index in 1..<amplitudeHistory.count {
            smoothed = smoothed * smoothingFactor + amplitudeHistory[index] * (1 - smoothingFactor)
        }

        return smoothed
    }

    func prepareRecognitionRequest() -> SFSpeechAudioBufferRecognitionRequest {
        let request = SFSpeechAudioBufferRecognitionRequest()

        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = false

        if #available(iOS 16.0, *) {
            request.addsPunctuation = true
        }

        if #available(iOS 13.0, *) {
            request.taskHint = .dictation
        }

        logger.debug("Recognition request prepared")
        return request
    }

    func startRecognitionRequest() {
        let request = prepareRecognitionRequest()
        recognitionRequest = request
        transcript.beginRequest()
        logger.debug("Starting recognition task")
        recognitionTask = speechRecognizer?.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor [weak self] in
                guard let self, request === self.recognitionRequest else {
                    if VoiceLogging.isVerboseEnabled {
                        VoiceLogging.recognition.debug("Callback ignored for a retired recognition request")
                    }
                    return
                }

                if let error {
                    self.handleRecognitionError(error)
                } else if let result {
                    self.processRecognitionResult(result)
                }
            }
        }
    }

    func restartRecognitionRequest() {
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        startRecognitionRequest()
    }

    func handleRecognitionError(_ error: Error) {
        logger.error("Speech recognition error: \(error.localizedDescription, privacy: .public)")

        let nsError = error as NSError
        let isNoSpeech = nsError.domain == "kAFAssistantErrorDomain" && nsError.code == 1110
        switch transcript.receiveError(isNoSpeech: isNoSpeech) {
        case .fail:
            recognitionRequest = nil
            state = .error(.recognitionFailed)
        case .finish:
            stopRecognition()
        case .listening, .restartRequest:
            restartRecognitionRequest()
            state = .listening(partialText: transcript.text)
        }
    }

    func processRecognitionResult(_ result: SFSpeechRecognitionResult) {
        let transcription = result.bestTranscription.formattedString
        if VoiceLogging.isVerboseEnabled {
            logger.debug("Result final=\(result.isFinal): \(transcription, privacy: .private)")
        }

        let outcome = transcript.receiveResult(
            transcription,
            isFinal: result.isFinal,
            endsUtterance: result.speechRecognitionMetadata != nil
        )
        if outcome == .restartRequest {
            restartRecognitionRequest()
        }
        state = .listening(partialText: transcript.text)
    }
}
