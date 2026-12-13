//
//  RAGChatViewModel.swift
//  FoundationLab
//
//  View model for RAG chat functionality.
//

import Foundation
import FoundationLabCore
import FoundationModels
import FoundationModelsKit
@preconcurrency import LumoKit
@preconcurrency import VecturaKit

// MARK: - Sample Documents

private enum SampleDocuments {
    static let texts: [(title: String, text: String)] = [
        ("Swift Concurrency", """
        Swift's concurrency model provides a safe and efficient way to write concurrent code. \
        Key concepts include async/await, actors, and structured concurrency. \
        The @MainActor attribute ensures code runs on the main thread. \
        Task groups allow parallel execution of child tasks. \
        Sendable protocol ensures data can be safely transferred between concurrent contexts.
        """),
        ("Foundation Models", """
        The Foundation Models framework enables AI-powered features in iOS apps. \
        SystemLanguageModel provides access to on-device language models. \
        LanguageModelSession manages conversation context and history. \
        Structured generation allows parsing responses into custom types. \
        Streaming responses enable real-time output display.
        """),
        ("HealthKit", """
        HealthKit provides a central repository for health and fitness data. \
        HKObserverQuery monitors changes to health data in real-time. \
        Background delivery enables efficient data synchronization. \
        Sample types include workouts, heart rate, and sleep analysis. \
        Authorization requires user permission for each data type.
        """)
    ]
}

// MARK: - RAG Chat View Model

@MainActor
@Observable
final class RAGChatViewModel {
    var isSearching = false
    var isGenerating = false
    var showDocumentPicker = false
    var indexedDocumentCount = 0
    var hasIndexedContent = false
    var errorMessage: String?
    var showError = false

    /// Token count from the last RAG generation.
    private(set) var lastTokenCount: Int?

    private var streamingTask: Task<Void, Error>?
    private var initializationTask: Task<Void, Never>?
    private var initializationID: UUID?
    private var service: RAGService?
    private var isInitialized = false
    private var config: RAGConfig?
    private let streamingTextUseCase = FoundationModelStreamingTextGenerationUseCase()

    // Store titles per source key (for text/samples) and per chunk UUID (for files)
    private var sourceTitles: [String: String] = [:]
    private var chunkTitles: [String: String] = [:]
    private var indexedURLs: Set<String> = []

    private let userDefaults = UserDefaults.standard
    private let indexedURLsKey = "ragIndexedURLs"
    private let sourceTitlesKey = "ragSourceTitles"
    private let chunkTitlesKey = "ragChunkTitles"

    init() {
        indexedURLs = Set(userDefaults.stringArray(forKey: indexedURLsKey) ?? [])
        if let titlesData = userDefaults.dictionary(forKey: sourceTitlesKey) {
            sourceTitles = titlesData.compactMapValues { $0 as? String }
        }
        if let chunkData = userDefaults.dictionary(forKey: chunkTitlesKey) {
            chunkTitles = chunkData.compactMapValues { $0 as? String }
        }
        indexedDocumentCount = indexedURLs.count
        hasIndexedContent = indexedDocumentCount > 0
        do {
            config = try RAGConfig.makeDefault()
        } catch {
            config = nil
            errorMessage = String(
                localized: "Document Q&A couldn’t prepare its source index. \(error.localizedDescription)"
            )
            showError = true
        }
    }
}

extension RAGChatViewModel {
    func loadFromDatabase() async {
        guard !isInitialized else { return }

        if let initializationTask {
            await initializationTask.value
            return
        }

        guard let config = config else {
            errorMessage = errorMessage ?? String(
                localized: "The source index isn’t available. Close Document Q&A and try again."
            )
            showError = true
            return
        }

        let initializationID = UUID()
        self.initializationID = initializationID

        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            await self.initializeService(config: config, id: initializationID)
        }
        initializationTask = task
        await task.value
    }

    func indexDocument(from url: URL) async {
        await loadFromDatabase()
        guard let service = service else {
            showServiceUnavailableError()
            return
        }

        let urlKey = url.absoluteString
        guard !indexedURLs.contains(urlKey) else {
            errorMessage = String(localized: "This file is already in the source index.")
            showError = true
            return
        }

        isSearching = true
        do {
            let ids = try await service.indexDocument(url: url)
            indexedURLs.insert(urlKey)
            sourceTitles[urlKey] = url.lastPathComponent
            for id in ids { chunkTitles[id.uuidString] = url.lastPathComponent }
            saveState()
            indexedDocumentCount += 1
            hasIndexedContent = true
        } catch {
            errorMessage = String(localized: "The file couldn’t be added to the source index. \(error.localizedDescription)")
            showError = true
        }
        isSearching = false
    }

    @discardableResult
    func indexText(_ text: String, title: String) async -> Bool {
        await loadFromDatabase()
        guard let service = service else {
            showServiceUnavailableError()
            return false
        }

        let urlKey = "text://\(title)"
        guard !indexedURLs.contains(urlKey) else {
            errorMessage = String(localized: "A text source with this title already exists. Choose a different title.")
            showError = true
            return false
        }

        isSearching = true
        do {
            let ids = try await service.indexText(text)
            indexedURLs.insert(urlKey)
            sourceTitles[urlKey] = title
            for id in ids { chunkTitles[id.uuidString] = title }
            saveState()
            indexedDocumentCount += 1
            hasIndexedContent = true
            isSearching = false
            return true
        } catch {
            errorMessage = String(localized: "The text couldn’t be added to the source index. \(error.localizedDescription)")
            showError = true
            isSearching = false
            return false
        }
    }

    func resetDatabase() async {
        await loadFromDatabase()
        guard let service = service else {
            showServiceUnavailableError()
            return
        }

        do {
            try await service.resetDatabase()
            indexedURLs.removeAll()
            sourceTitles.removeAll()
            chunkTitles.removeAll()
            saveState()
            indexedDocumentCount = 0
            hasIndexedContent = false
        } catch {
            errorMessage = String(localized: "The source index couldn’t be cleared. \(error.localizedDescription)")
            showError = true
        }
    }

    func loadSampleDocuments() async {
        await loadFromDatabase()
        guard let service = service else {
            showServiceUnavailableError()
            return
        }

        isSearching = true
        var newCount = 0
        var firstError: Error?

        for (title, text) in SampleDocuments.texts {
            let urlKey = "sample://\(title)"
            guard !indexedURLs.contains(urlKey) else { continue }

            do {
                let ids = try await service.indexText(text)
                indexedURLs.insert(urlKey)
                sourceTitles[urlKey] = title
                for id in ids {
                    chunkTitles[id.uuidString] = title
                }
                newCount += 1
                saveState()
            } catch {
                if firstError == nil {
                    firstError = error
                }
            }
        }

        indexedDocumentCount += newCount
        if newCount > 0 {
            hasIndexedContent = true
        }

        if let error = firstError {
            errorMessage = String(localized: "Some sample sources couldn’t be added. \(error.localizedDescription)")
            showError = true
        }
        isSearching = false
    }

    func askQuestion(
        _ content: String,
        onSources: @escaping @MainActor ([RAGChunk]) -> Void,
        onUpdate: @escaping @MainActor (String) -> Void
    ) async {
        await loadFromDatabase()
        guard let service = service else {
            showServiceUnavailableError()
            return
        }

        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedContent.isEmpty else { return }

        guard hasIndexedContent || indexedDocumentCount > 0 else {
            errorMessage = String(localized: "Add at least one source before asking a question.")
            showError = true
            return
        }

        guard !isSearching && !isGenerating else { return }

        let chunks = await searchDocuments(service: service, query: trimmedContent)
        let topChunks = Array(chunks.prefix(2))
        onSources(topChunks)

        guard !topChunks.isEmpty else {
            onUpdate(
                String(
                    localized: "No sources found for that question. Try asking about a specific section or rephrase your question."
                )
            )
            return
        }

        await generateAnswer(query: trimmedContent, chunks: topChunks, onUpdate: onUpdate)
    }

    func dismissError() {
        showError = false
        errorMessage = nil
    }

    func tearDown() {
        initializationTask?.cancel()
        initializationTask = nil
        initializationID = nil
        streamingTask?.cancel()
        streamingTask = nil
    }
}

private extension RAGChatViewModel {
    func initializeService(config: RAGConfig, id: UUID) async {
        defer {
            if initializationID == id {
                initializationTask = nil
                initializationID = nil
            }
        }

        do {
            try Task.checkCancellation()
            let lumoKit = try await LumoKit(
                config: VecturaConfig(name: "foundation-lab-rag", searchOptions: config.searchOptions),
                chunkingConfig: config.chunkingConfig
            )
            try Task.checkCancellation()
            let dbCount = try await lumoKit.documentCount()
            try Task.checkCancellation()

            guard initializationID == id else { return }

            service = RAGService(lumoKit: lumoKit, chunkingConfig: config.chunkingConfig)
            if dbCount == 0 && !indexedURLs.isEmpty {
                indexedURLs.removeAll()
                sourceTitles.removeAll()
                chunkTitles.removeAll()
                saveState()
            }
            indexedDocumentCount = indexedURLs.count
            hasIndexedContent = dbCount > 0
            isInitialized = true
        } catch is CancellationError {
            return
        } catch {
            guard initializationID == id else { return }
            errorMessage = String(localized: "The source index couldn’t be opened. \(error.localizedDescription)")
            showError = true
        }
    }

    func showServiceUnavailableError() {
        errorMessage = String(localized: "The source index isn’t available. Close and reopen Foundation Lab, then try again.")
        showError = true
    }

    func saveState() {
        userDefaults.set(Array(indexedURLs), forKey: indexedURLsKey)
        userDefaults.set(sourceTitles, forKey: sourceTitlesKey)
        userDefaults.set(chunkTitles, forKey: chunkTitlesKey)
    }

    func searchDocuments(service: RAGService, query: String) async -> [RAGChunk] {
        isSearching = true
        defer { isSearching = false }
        var chunks: [RAGChunk] = []

        do {
            let results = try await service.search(query: query)
            chunks = results.map { result in
                // Look up title from chunk ID mapping
                let title = chunkTitles[result.id.uuidString] ?? fallbackSourceTitle()
                return RAGChunk(
                    documentId: result.id.uuidString,
                    documentTitle: title,
                    content: result.text,
                    chunkIndex: 0,
                    similarityScore: Double(result.score)
                )
            }
        } catch {
            errorMessage = String(localized: "The sources couldn’t be searched. \(error.localizedDescription)")
            showError = true
        }

        return chunks
    }

    func fallbackSourceTitle() -> String {
        if sourceTitles.count == 1 {
            return sourceTitles.values.first ?? String(localized: "Source")
        }
        return String(localized: "Source")
    }

    func generateAnswer(query: String, chunks: [RAGChunk], onUpdate: @escaping @MainActor (String) -> Void) async {
        if let availabilityMessage = ModelAvailabilitySupport.onDeviceUnavailabilityMessage() {
            errorMessage = availabilityMessage
            showError = true
            return
        }

        isGenerating = true
        defer { isGenerating = false }
        lastTokenCount = nil

        let systemPrompt = """
        You are a helpful assistant. Answer using only the sources provided.
        Cite sources with [1], [2]. If the sources do not contain the answer, say you don't know.
        """
        let contextText = chunks.isEmpty ? "No sources available." :
            chunks.enumerated().map { index, chunk in "[\(index + 1)] \(chunk.content)" }.joined(separator: "\n\n")
        let prompt = "SOURCES:\n\(contextText)\n\nQUESTION:\n\(query)"

        do {
            streamingTask?.cancel()
            let request = FoundationModelStreamingTextGenerationRequest(
                prompt: prompt,
                systemPrompt: systemPrompt,
                modelUseCase: .general,
                context: FoundationModelInvocationContext(source: .app)
            )
            let task = Task { @MainActor [streamingTextUseCase] in
                let result = try await streamingTextUseCase.execute(request) { partialResponse in
                    await onUpdate(partialResponse)
                }
                self.lastTokenCount = result.metadata.tokenCount
            }
            streamingTask = task
            defer { streamingTask = nil }
            do {
                try await task.value
            } catch is CancellationError {
                return
            }
        } catch {
            errorMessage = FoundationModelsErrorHandler.handleError(error)
            showError = true
        }
    }

}
