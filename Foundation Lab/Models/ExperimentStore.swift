//
//  ExperimentStore.swift
//  Foundation Lab
//

import Foundation
import FoundationLabCore
import FoundationModelsKit
import Observation

@MainActor
@Observable
final class ExperimentStore {
    private static var fallback: ExperimentStore?
    private static weak var activeStore: ExperimentStore?

    static var shared: ExperimentStore {
        if let store = activeStore ?? fallback { return store }
        let store = ExperimentStore()
        fallback = store
        return store
    }

    var activeExperiment: FoundationLabExperimentConfiguration {
        didSet {
            guard !isNormalizingActiveExperiment else { return }

            let normalizedExperiment = activeExperiment.normalized
            if normalizedExperiment != activeExperiment {
                isNormalizingActiveExperiment = true
                activeExperiment = normalizedExperiment
                isNormalizingActiveExperiment = false
            }
            scheduleActiveExperimentPersistence(normalizedExperiment)
        }
    }

    /// Changes only when another configuration replaces the active experiment.
    /// Bound edits intentionally do not affect this value.
    private(set) var activeExperimentLoadRevision = 0

    /// A configuration waiting for the user to confirm that it may replace unsaved edits.
    private(set) var pendingExperiment: FoundationLabExperimentConfiguration?

    var savedExperiments: [FoundationLabExperimentConfiguration] {
        libraryRepository.savedExperiments
    }

    var runs: [FoundationLabExperimentRun] {
        libraryRepository.runs
    }

    var persistenceErrorMessage: String? {
        activePersistenceErrorMessage ?? libraryRepository.persistenceErrorMessage
    }

    var hasUnsavedActiveExperiment: Bool {
        guard let savedExperiment = savedExperiments.first(where: { $0.id == activeExperiment.id }) else {
            return true
        }
        return Self.comparableConfiguration(activeExperiment)
            != Self.comparableConfiguration(savedExperiment)
    }

    /// Reads the text typed in the Playground, which reaches the active experiment only when it runs.
    /// The argument is the load revision that the text must belong to.
    @ObservationIgnored var typedPrompt: @MainActor (Int) -> String = { _ in "" }

    var hasUnsentPrompt: Bool {
        let prompt = typedPrompt(activeExperimentLoadRevision)
        return !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && prompt != activeExperiment.prompt
            && prompt != loadedPrompt
    }

    /// True when the active edits differ from what was loaded and exist in neither the Library nor Runs.
    var hasUnrecoverableEdits: Bool {
        if hasUnsentPrompt { return true }
        let activeConfiguration = Self.comparableConfiguration(activeExperiment)
        let isStoredOriginalGone = storedOriginal.map { !isStored($0) } ?? false
        if !isStoredOriginalGone,
           let loadedExperiment,
           activeConfiguration == Self.comparableConfiguration(loadedExperiment) {
            return false
        }
        return activeExperiment.hasContent
            && hasUnsavedActiveExperiment
            && !runs.contains { Self.comparableConfiguration($0.configuration) == activeConfiguration }
    }

    @ObservationIgnored private let userDefaults: UserDefaults
    @ObservationIgnored private let activeExperimentKey: String
    @ObservationIgnored private let activeExperimentEncoder: JSONEncoder
    @ObservationIgnored private let libraryRepository: ExperimentLibraryRepository
    @ObservationIgnored private var isNormalizingActiveExperiment = false
    @ObservationIgnored private var activeExperimentPersistenceTask: Task<Bool, Never>?
    @ObservationIgnored private var hasPendingActivationState = false
    @ObservationIgnored private var loadedExperiment: FoundationLabExperimentConfiguration?
    /// The Library or Runs copy behind the active experiment. Once deleted, the open experiment is the last copy.
    @ObservationIgnored private var storedOriginal: FoundationLabExperimentConfiguration?
    @ObservationIgnored private var pendingOriginal: FoundationLabExperimentConfiguration?
    /// The prompt the Playground's field was filled with. Unlike `loadedExperiment`, saving does not change it.
    @ObservationIgnored private var loadedPrompt: String?
    private var activePersistenceErrorMessage: String?

    init(
        userDefaults: UserDefaults = .standard,
        activeExperimentKey: String = "foundationLab.activeExperiment",
        libraryRepository: ExperimentLibraryRepository? = nil,
        storageDirectory: URL? = nil,
        fileManager: FileManager = .default
    ) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let decoder = JSONDecoder()
        let restoredActiveExperiment = ExperimentPersistenceRepository.restoreActiveExperiment(
            from: userDefaults,
            key: activeExperimentKey,
            decoder: decoder
        )

        self.userDefaults = userDefaults
        self.activeExperimentKey = activeExperimentKey
        activeExperimentEncoder = encoder
        self.libraryRepository = libraryRepository ?? Self.makeLibraryRepository(
            userDefaults: userDefaults,
            storageDirectory: storageDirectory,
            fileManager: fileManager
        )
        activeExperiment = (
            restoredActiveExperiment.value
                ?? FoundationLabExperimentConfiguration(name: "")
        ).normalized
        activePersistenceErrorMessage = restoredActiveExperiment.failed
            ? String(localized: "Couldn’t restore the active experiment. Your library is still available.")
            : nil
        activeExperimentPersistenceTask = nil
        loadedPrompt = activeExperiment.prompt
    }
}

extension ExperimentStore {
    func activate() {
        if Self.activeStore == nil,
           let fallback = Self.fallback,
           self !== fallback,
           fallback.hasPendingActivationState {
            let requestedExperiment = fallback.pendingExperiment ?? fallback.activeExperiment
            fallback.hasPendingActivationState = false
            fallback.pendingExperiment = nil
            open(requestedExperiment)
        }

        Self.activeStore = self
    }

    /// Loads a configuration, or holds it for confirmation when that would discard unsaved edits.
    func open(_ configuration: FoundationLabExperimentConfiguration) {
        open(configuration, original: nil)
    }

    private func open(
        _ configuration: FoundationLabExperimentConfiguration,
        original: FoundationLabExperimentConfiguration?
    ) {
        if self === Self.fallback, Self.activeStore == nil {
            pendingExperiment = configuration
            hasPendingActivationState = true
        } else if hasUnrecoverableEdits {
            pendingExperiment = configuration
            pendingOriginal = original
        } else {
            load(configuration, original: original)
        }
    }

    /// Opens a run's configuration without letting a later save overwrite a newer saved experiment.
    func open(_ run: FoundationLabExperimentRun) {
        let configuration = run.configuration
        let isOutdated = savedExperiments.contains {
            $0.id == configuration.id
                && $0.modifiedAt > configuration.modifiedAt
                && Self.comparableConfiguration($0) != Self.comparableConfiguration(configuration)
        }
        open(isOutdated ? configuration.asNewExperiment() : configuration, original: configuration)
    }

    func confirmPendingExperiment(_ configuration: FoundationLabExperimentConfiguration) {
        load(configuration, original: pendingOriginal)
    }

    func cancelPendingExperiment() {
        pendingExperiment = nil
    }

    /// Applies the app's own adjustments, such as a model fallback, without counting them as edits.
    func adaptActiveExperiment(to configuration: FoundationLabExperimentConfiguration) {
        let hadUnrecoverableEdits = hasUnrecoverableEdits
        updateActiveExperiment(configuration)
        if !hadUnrecoverableEdits {
            loadedExperiment = activeExperiment
        }
    }

    @discardableResult
    func newExperiment() -> FoundationLabExperimentConfiguration {
        let experiment = FoundationLabExperimentConfiguration(name: "")
        pendingExperiment = nil
        activeExperiment = experiment
        loadedExperiment = experiment
        storedOriginal = nil
        loadedPrompt = experiment.prompt
        activeExperimentLoadRevision += 1
        markPendingActivationStateIfNeeded()
        return experiment
    }

    func updateActiveExperiment(_ configuration: FoundationLabExperimentConfiguration) {
        var updatedConfiguration = configuration
        updatedConfiguration.modifiedAt = .now
        activeExperiment = updatedConfiguration.normalized
        markPendingActivationStateIfNeeded()
    }

    func updateActiveExperiment(
        _ update: (inout FoundationLabExperimentConfiguration) -> Void
    ) {
        var updatedExperiment = activeExperiment
        update(&updatedExperiment)
        updatedExperiment.modifiedAt = .now
        activeExperiment = updatedExperiment.normalized
        markPendingActivationStateIfNeeded()
    }

    @discardableResult
    func saveActiveExperiment() async -> FoundationLabExperimentConfiguration {
        let savedConfiguration = libraryRepository.save(activeExperiment)
        activeExperiment = savedConfiguration
        loadedExperiment = savedConfiguration
        storedOriginal = savedConfiguration
        await flushPendingPersistence()
        return savedConfiguration
    }

    @discardableResult
    func save(
        _ configuration: FoundationLabExperimentConfiguration
    ) async -> FoundationLabExperimentConfiguration {
        let savedConfiguration = libraryRepository.save(configuration)
        if activeExperiment.id == savedConfiguration.id {
            activeExperiment = savedConfiguration
        }
        await flushPendingPersistence()
        return savedConfiguration
    }

    func record(_ run: FoundationLabExperimentRun) {
        libraryRepository.record(run)
        if let loadedExperiment,
           Self.comparableConfiguration(run.configuration) == Self.comparableConfiguration(loadedExperiment) {
            storedOriginal = run.configuration
        }
    }

    func deleteSavedExperiment(id: UUID) {
        libraryRepository.deleteSavedExperiment(id: id)
    }

    func clearSavedExperiments() {
        libraryRepository.clearSavedExperiments()
    }

    func deleteRun(id: UUID) {
        libraryRepository.deleteRun(id: id)
    }

    func deleteRuns(ids: Set<UUID>) {
        libraryRepository.deleteRuns(ids: ids)
    }

    func clearRuns() {
        libraryRepository.clearRuns()
    }

    func clearPersistenceError() {
        activePersistenceErrorMessage = nil
        libraryRepository.clearPersistenceError()
    }

    @discardableResult
    func retryPersistence() async -> Bool {
        activeExperimentPersistenceTask?.cancel()
        activeExperimentPersistenceTask = nil
        let didPersistActiveExperiment = persistActiveExperimentImmediately(
            activeExperiment.normalized
        )
        let didPersistLibrary = await libraryRepository.retryPersistence()
        return didPersistActiveExperiment && didPersistLibrary
    }

    /// Flushes both the debounced active draft and the latest library snapshot.
    @discardableResult
    func flushPendingPersistence() async -> Bool {
        activeExperimentPersistenceTask?.cancel()
        activeExperimentPersistenceTask = nil
        let didPersistActiveExperiment = persistActiveExperimentImmediately(
            activeExperiment.normalized
        )
        let didPersistLibrary = await libraryRepository.flushPendingPersistence()
        return didPersistActiveExperiment && didPersistLibrary
    }
}

private extension ExperimentStore {
    func load(
        _ configuration: FoundationLabExperimentConfiguration,
        original: FoundationLabExperimentConfiguration? = nil
    ) {
        pendingExperiment = nil
        activeExperiment = configuration.normalized
        loadedExperiment = activeExperiment
        storedOriginal = original ?? (isStored(activeExperiment) ? activeExperiment : nil)
        loadedPrompt = activeExperiment.prompt
        activeExperimentLoadRevision += 1
    }

    func isStored(_ configuration: FoundationLabExperimentConfiguration) -> Bool {
        let configuration = Self.comparableConfiguration(configuration)
        return savedExperiments.contains { Self.comparableConfiguration($0) == configuration }
            || runs.contains { Self.comparableConfiguration($0.configuration) == configuration }
    }

    static var activeSaveFailureMessage: String {
        String(localized: "Your active experiment couldn’t be saved. You can keep working and retry.")
    }

    static func makeLibraryRepository(
        userDefaults: UserDefaults,
        storageDirectory: URL?,
        fileManager: FileManager
    ) -> ExperimentLibraryRepository {
        if storageDirectory == nil, userDefaults === UserDefaults.standard {
            return .shared
        }

        let directory = storageDirectory ?? URL.temporaryDirectory.appending(
            path: "FoundationLab-Ephemeral-\(UUID().uuidString)",
            directoryHint: .isDirectory
        )
        return ExperimentLibraryRepository(
            userDefaults: userDefaults,
            storageDirectory: directory,
            fileManager: fileManager
        )
    }

    static func comparableConfiguration(
        _ configuration: FoundationLabExperimentConfiguration
    ) -> FoundationLabExperimentConfiguration {
        var comparableConfiguration = configuration.normalized
        comparableConfiguration.modifiedAt = comparableConfiguration.createdAt
        return comparableConfiguration
    }

    @discardableResult
    func persistActiveExperimentImmediately(
        _ experiment: FoundationLabExperimentConfiguration
    ) -> Bool {
        do {
            userDefaults.set(
                try activeExperimentEncoder.encode(experiment),
                forKey: activeExperimentKey
            )
            activePersistenceErrorMessage = nil
            return true
        } catch {
            activePersistenceErrorMessage = Self.activeSaveFailureMessage
            return false
        }
    }

    func scheduleActiveExperimentPersistence(
        _ experiment: FoundationLabExperimentConfiguration
    ) {
        activeExperimentPersistenceTask?.cancel()
        activeExperimentPersistenceTask = Task { @MainActor [weak self] in
            do {
                try await Task.sleep(for: .milliseconds(250))
            } catch {
                return false
            }
            guard !Task.isCancelled, let self else { return false }
            return self.persistActiveExperimentImmediately(experiment)
        }
    }

    func markPendingActivationStateIfNeeded() {
        if Self.activeStore == nil, self === Self.fallback {
            hasPendingActivationState = true
        }
    }
}

private extension FoundationLabExperimentConfiguration {
    var hasContent: Bool {
        !name.isEmpty || !summary.isEmpty || !prompt.isEmpty || !instructions.isEmpty || !selectedTools.isEmpty
            || modelRuntime != .onDevice || generationOptions != FoundationModelGenerationOptions()
    }
}
