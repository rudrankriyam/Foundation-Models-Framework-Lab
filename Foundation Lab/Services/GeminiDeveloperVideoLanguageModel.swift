//
//  GeminiDeveloperVideoLanguageModel.swift
//  FoundationLab
//
//  Created by Codex on 6/15/26.
//

import Foundation
import FoundationModels

@available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
struct GeminiDeveloperVideoLanguageModel: LanguageModel {
    typealias Executor = GeminiDeveloperVideoLanguageModelExecutor

    let capabilities = LanguageModelCapabilities([])
    let executorConfiguration: Executor.Configuration

    init(
        apiKey: String,
        modelName: String,
        videoData: Data,
        videoMimeType: String
    ) {
        executorConfiguration = Executor.Configuration(
            apiKey: apiKey,
            modelName: modelName,
            videoData: videoData,
            videoMimeType: videoMimeType
        )
    }
}

@available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
struct GeminiDeveloperVideoLanguageModelExecutor: LanguageModelExecutor {
    typealias Model = GeminiDeveloperVideoLanguageModel

    struct Configuration: Hashable, Sendable {
        let apiKey: String
        let modelName: String
        let videoData: Data
        let videoMimeType: String
    }

    private let configuration: Configuration
    private let client: GeminiDeveloperAPIClient

    init(configuration: Configuration) throws {
        self.configuration = configuration
        client = GeminiDeveloperAPIClient(
            apiKey: configuration.apiKey,
            modelName: configuration.modelName
        )
    }
}

@available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension GeminiDeveloperVideoLanguageModelExecutor {
    func respond(
        to request: LanguageModelExecutorGenerationRequest,
        model: GeminiDeveloperVideoLanguageModel,
        streamingInto channel: LanguageModelExecutorGenerationChannel
    ) async throws {
        try validate(request)
        let convertedTranscript = try convert(request.transcript)
        let response = try await client.generateContent(
            contents: convertedTranscript.contents,
            systemInstruction: convertedTranscript.systemInstruction
        )
        try Task.checkCancellation()

        guard !response.text.isEmpty else {
            throw GeminiDeveloperAPIError.noTextResponse
        }

        try await send(response, for: request.id, into: channel)
    }
}

@available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
private extension GeminiDeveloperVideoLanguageModelExecutor {
    func validate(_ request: LanguageModelExecutorGenerationRequest) throws {
        guard !configuration.videoData.isEmpty else {
            throw GeminiDeveloperAPIError.emptyVideo
        }

        guard request.schema == nil else {
            throw LanguageModelError.unsupportedGenerationGuide(
                .init(
                    schemaName: nil,
                    debugDescription: "The Gemini video experiment currently supports text responses only."
                )
            )
        }

        guard request.enabledToolDefinitions.isEmpty else {
            throw LanguageModelError.unsupportedCapability(
                .init(
                    capability: .toolCalling,
                    debugDescription: "Tool calling is outside this focused video-input experiment."
                )
            )
        }
    }

    func convert(_ transcript: Transcript) throws -> ConvertedTranscript {
        var systemParts = [GeminiDeveloperAPIClient.Part]()
        var contents = [GeminiDeveloperAPIClient.Content]()
        var didAttachVideo = false

        for entry in transcript {
            try appendConvertedEntry(
                entry,
                systemParts: &systemParts,
                contents: &contents,
                didAttachVideo: &didAttachVideo
            )
        }

        guard didAttachVideo, !contents.isEmpty else {
            throw GeminiDeveloperAPIError.emptyPrompt
        }

        return ConvertedTranscript(
            contents: contents,
            systemInstruction: systemParts.isEmpty
                ? nil
                : GeminiDeveloperAPIClient.Content(role: nil, parts: systemParts)
        )
    }

    func appendConvertedEntry(
        _ entry: Transcript.Entry,
        systemParts: inout [GeminiDeveloperAPIClient.Part],
        contents: inout [GeminiDeveloperAPIClient.Content],
        didAttachVideo: inout Bool
    ) throws {
        switch entry {
        case let .instructions(instructions):
            systemParts.append(contentsOf: try geminiParts(from: instructions.segments, entry: entry))

        case let .prompt(prompt):
            var parts = try geminiParts(from: prompt.segments, entry: entry)
            if !didAttachVideo {
                parts.insert(
                    .inlineData(data: configuration.videoData, mimeType: configuration.videoMimeType),
                    at: 0
                )
                didAttachVideo = true
            }
            appendContent(role: "user", parts: parts, to: &contents)

        case let .response(response):
            let parts = try geminiParts(from: response.segments, entry: entry)
            appendContent(role: "model", parts: parts, to: &contents)

        case .reasoning:
            return

        case .toolCalls, .toolOutput:
            throw LanguageModelError.unsupportedCapability(
                .init(
                    capability: .toolCalling,
                    debugDescription: "Tool transcript entries are not supported by this video wrapper."
                )
            )

        case .data:
            throw unsupportedTranscriptError(
                entry,
                detail: "Data transcript entries are not supported by this video wrapper."
            )

        @unknown default:
            throw unsupportedTranscriptError(
                entry,
                detail: "The transcript contains an unknown entry type."
            )
        }
    }

    func appendContent(
        role: String,
        parts: [GeminiDeveloperAPIClient.Part],
        to contents: inout [GeminiDeveloperAPIClient.Content]
    ) {
        guard !parts.isEmpty else {
            return
        }
        contents.append(.init(role: role, parts: parts))
    }

    func send(
        _ response: GeminiDeveloperAPIClient.Response,
        for requestID: UUID,
        into channel: LanguageModelExecutorGenerationChannel
    ) async throws {
        let text = response.text
        let responseEntryID = requestID.uuidString
        try Task.checkCancellation()
        await channel.send(
            .response(
                entryID: responseEntryID,
                action: .appendText(text, tokenCount: response.usageMetadata?.candidatesTokenCount ?? 0)
            )
        )
        await channel.send(
            .response(
                entryID: responseEntryID,
                action: .updateMetadata([
                    "provider": "Gemini Developer API",
                    "model": response.modelVersion ?? configuration.modelName
                ])
            )
        )

        if let usage = response.usageMetadata {
            try Task.checkCancellation()
            await channel.send(
                .response(
                    entryID: responseEntryID,
                    action: .updateUsage(
                        input: .init(
                            totalTokenCount: usage.promptTokenCount,
                            cachedTokenCount: usage.cachedContentTokenCount ?? 0
                        ),
                        output: .init(
                            totalTokenCount: usage.candidatesTokenCount ?? 0,
                            reasoningTokenCount: usage.thoughtsTokenCount ?? 0
                        )
                    )
                )
            )
        }
    }

    struct ConvertedTranscript {
        let contents: [GeminiDeveloperAPIClient.Content]
        let systemInstruction: GeminiDeveloperAPIClient.Content?
    }

    func geminiParts(
        from segments: [Transcript.Segment],
        entry: Transcript.Entry
    ) throws -> [GeminiDeveloperAPIClient.Part] {
        var parts = [GeminiDeveloperAPIClient.Part]()

        for segment in segments {
            switch segment {
            case let .text(text):
                parts.append(.text(text.content))

            case let .structure(structure):
                parts.append(.text(structure.content.jsonString))

            case .attachment:
                throw unsupportedTranscriptError(
                    entry,
                    detail: "Image attachments are outside this focused Gemini video experiment."
                )

            @unknown default:
                throw unsupportedTranscriptError(
                    entry,
                    detail: "The transcript contains an unknown segment type."
                )
            }
        }

        return parts
    }

    func unsupportedTranscriptError(
        _ entry: Transcript.Entry,
        detail: String
    ) -> LanguageModelError {
        .unsupportedTranscriptContent(
            .init(
                unsupportedContent: [entry],
                debugDescription: detail
            )
        )
    }
}

nonisolated struct GeminiDeveloperAPIClient: Sendable {
    private static let maximumInlineRequestByteCount = 20_000_000

    struct Content: Codable, Sendable {
        let role: String?
        let parts: [Part]

        init(role: String?, parts: [Part]) {
            self.role = role
            self.parts = parts
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            role = try container.decodeIfPresent(String.self, forKey: .role)
            parts = try container.decodeIfPresent([Part].self, forKey: .parts) ?? []
        }

        enum CodingKeys: String, CodingKey {
            case role
            case parts
        }
    }

    struct Part: Codable, Sendable {
        let text: String?
        let inlineData: InlineData?

        static func text(_ text: String) -> Part {
            Part(text: text, inlineData: nil)
        }

        static func inlineData(data: Data, mimeType: String) -> Part {
            Part(
                text: nil,
                inlineData: .init(
                    mimeType: mimeType,
                    data: data.base64EncodedString()
                )
            )
        }

        enum CodingKeys: String, CodingKey {
            case text
            case inlineData = "inline_data"
        }
    }

    struct InlineData: Codable, Sendable {
        let mimeType: String
        let data: String

        enum CodingKeys: String, CodingKey {
            case mimeType = "mime_type"
            case data
        }
    }

    struct Response: Decodable, Sendable {
        struct Candidate: Decodable, Sendable {
            let content: Content?
        }

        struct UsageMetadata: Decodable, Sendable {
            let promptTokenCount: Int
            let cachedContentTokenCount: Int?
            let candidatesTokenCount: Int?
            let thoughtsTokenCount: Int?
            let totalTokenCount: Int
        }

        let candidates: [Candidate]?
        let usageMetadata: UsageMetadata?
        let modelVersion: String?

        var text: String {
            candidates?.first?.content?.parts.compactMap(\.text).joined() ?? ""
        }
    }

    private struct RequestBody: Encodable {
        let contents: [Content]
        let systemInstruction: Content?
    }

    private struct ErrorResponse: Decodable {
        struct Details: Decodable {
            let message: String
        }

        let error: Details
    }

    let apiKey: String
    let modelName: String
    var urlSession = URLSession.shared

    func generateContent(
        contents: [Content],
        systemInstruction: Content?
    ) async throws -> Response {
        let requestAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !requestAPIKey.isEmpty else {
            throw GeminiDeveloperAPIError.apiKeyMissing
        }

        guard let encodedModelName = modelName.addingPercentEncoding(
            withAllowedCharacters: .urlPathAllowed
        ),
            let url = URL(
                string: "https://generativelanguage.googleapis.com/v1beta/models/\(encodedModelName):generateContent"
            ) else {
            throw GeminiDeveloperAPIError.invalidModelName(modelName)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(requestAPIKey, forHTTPHeaderField: "x-goog-api-key")
        let requestBody = try JSONEncoder().encode(
            RequestBody(
                contents: contents,
                systemInstruction: systemInstruction
            )
        )
        guard requestBody.count < Self.maximumInlineRequestByteCount else {
            throw GeminiDeveloperAPIError.inlineRequestTooLarge(requestBody.count)
        }
        request.httpBody = requestBody

        let (data, response) = try await urlSession.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw GeminiDeveloperAPIError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let message = (try? JSONDecoder().decode(ErrorResponse.self, from: data))
                .map(\.error.message)
                ?? HTTPURLResponse.localizedString(forStatusCode: httpResponse.statusCode)
            throw GeminiDeveloperAPIError.requestFailed(
                statusCode: httpResponse.statusCode,
                message: message
            )
        }

        return try JSONDecoder().decode(Response.self, from: data)
    }
}

nonisolated enum GeminiDeveloperAPIError: LocalizedError, Sendable {
    case apiKeyMissing
    case emptyPrompt
    case emptyVideo
    case invalidModelName(String)
    case invalidResponse
    case inlineRequestTooLarge(Int)
    case noTextResponse
    case requestFailed(statusCode: Int, message: String)

    var errorDescription: String? {
        switch self {
        case .apiKeyMissing:
            return String(localized: "Enter your Gemini API key using the API Key button in the toolbar to run this lab.")
        case .emptyPrompt:
            return String(localized: "The transcript did not contain a prompt Gemini can send.")
        case .emptyVideo:
            return String(localized: "The selected video is empty.")
        case let .invalidModelName(modelName):
            return String(localized: "The Gemini model name is invalid: \(modelName).")
        case .invalidResponse:
            return String(localized: "Gemini returned an invalid HTTP response.")
        case let .inlineRequestTooLarge(byteCount):
            let size = ByteCountFormatter.string(fromByteCount: Int64(byteCount), countStyle: .file)
            return String(localized: "The inline Gemini request is \(size). It must stay below the 20 MB request limit.")
        case .noTextResponse:
            return String(localized: "Gemini completed without returning text.")
        case let .requestFailed(statusCode, message):
            return String(localized: "Gemini request failed with HTTP \(statusCode): \(message)")
        }
    }
}
