//
//  ExperimentPersistenceRepository.swift
//  Foundation Lab
//

import Foundation
import FoundationLabCore
import FoundationModelsKit

actor ExperimentPersistenceRepository {
    static let currentSchemaVersion = 1

    private static let legacySavedExperimentsKey = "foundationLab.savedExperiments"
    private static let legacyRunsKey = "foundationLab.experimentRuns"
    private static let storageFileName = "experiment-library-v1.json"
    private static let corruptFilePrefix = "experiment-library-corrupt-"
    private static let runsDirectoryName = "Runs"
    private static let runsFileName = "experiment-runs-v1.json"

    private let storageURL: URL
    private let fileManager = FileManager.default
    private let encoder: JSONEncoder
    private var latestAttemptedRevision = 0

    init(storageURL: URL) {
        self.storageURL = storageURL
        encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
    }

    /// Returns false when a newer snapshot reached the repository first.
    func write(_ document: ExperimentPersistenceDocument, revision: Int) throws -> Bool {
        guard !Task.isCancelled, revision >= latestAttemptedRevision else { return false }
        latestAttemptedRevision = revision

        var library = document
        library.runs = []
        let libraryData = try encoder.encode(library)
        let runsData = try encoder.encode(document.runs)
        try fileManager.createDirectory(
            at: storageURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try writeRuns(runsData, excludedFromBackup: document.runs.contains(where: \.holdsPersonalData))
        try libraryData.write(to: storageURL, options: .atomic)
        return true
    }

    private func writeRuns(_ data: Data, excludedFromBackup: Bool) throws {
        let runsURL = Self.runsURL(besides: storageURL)
        let directory = runsURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)

        // The directory carries the flag, so personal data is never on disk without it.
        if excludedFromBackup {
            try Self.setExcludedFromBackup(true, at: directory)
        }
        try data.write(to: runsURL, options: .atomic)
        if !excludedFromBackup {
            try Self.setExcludedFromBackup(false, at: directory)
        }
    }

    private nonisolated static func setExcludedFromBackup(_ isExcluded: Bool, at url: URL) throws {
        var url = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = isExcluded
        try url.setResourceValues(values)
    }

    private nonisolated static func runsURL(besides storageURL: URL) -> URL {
        storageURL.deletingLastPathComponent().appending(path: runsDirectoryName).appending(path: runsFileName)
    }

    nonisolated static func storageURL(for directory: URL?) -> URL {
        (directory ?? defaultStorageDirectory)
            .appending(path: storageFileName)
    }

    @MainActor
    static func restoreActiveExperiment(
        from userDefaults: UserDefaults,
        key: String,
        decoder: JSONDecoder
    ) -> ExperimentValueRestoration<FoundationLabExperimentConfiguration> {
        guard let data = userDefaults.data(forKey: key) else {
            return ExperimentValueRestoration(value: nil, failed: false)
        }

        do {
            let experiment = try decoder.decode(
                FoundationLabExperimentConfiguration.self,
                from: data
            )
            return ExperimentValueRestoration(value: experiment, failed: false)
        } catch {
            return ExperimentValueRestoration(value: nil, failed: true)
        }
    }

    @MainActor
    static func restoreCollections(
        from storageURL: URL,
        userDefaults: UserDefaults,
        fileManager: FileManager,
        decoder: JSONDecoder
    ) -> ExperimentCollectionRestoration {
        excludeCorruptFilesFromBackup(besides: storageURL, fileManager: fileManager)
        var restoration = restoreLibrary(
            from: storageURL,
            userDefaults: userDefaults,
            fileManager: fileManager,
            decoder: decoder
        )
        guard !restoration.blocksWrites else { return restoration }

        let runsURL = runsURL(besides: storageURL)
        // Earlier versions kept runs inside the library file; saving moves them out of it.
        restoration.shouldPersist = restoration.shouldPersist || !restoration.document.runs.isEmpty
        guard fileManager.fileExists(atPath: runsURL.path) else { return restoration }

        do {
            let runs = try ExperimentPersistenceDocument.decodeCollection(
                FoundationLabExperimentRun.self,
                from: Data(contentsOf: runsURL),
                decoder: decoder
            )
            // An older version, or an interrupted save, can leave other runs in the library file.
            restoration.document.runs += runs.values
            if runs.values.contains(where: \.holdsPersonalData) {
                try? setExcludedFromBackup(true, at: runsURL.deletingLastPathComponent())
            }
            guard runs.discardedElementCount > 0 else { return restoration }
        } catch {
            guard backUpCorruptStorageFile(at: runsURL, fileManager: fileManager) else {
                restoration.blocksWrites = true
                restoration.message = String(
                    localized: """
                        Couldn’t fully restore the experiment library because its file is unreadable. \
                        Your in-memory work is still available.
                        """
                )
                return restoration
            }
        }

        restoration.shouldPersist = true
        restoration.message = restoration.message ?? String(
            localized: "Couldn’t fully restore some damaged experiment library entries. Your in-memory work is still available."
        )
        return restoration
    }

    @MainActor
    private static func excludeCorruptFilesFromBackup(besides storageURL: URL, fileManager: FileManager) {
        for directory in [storageURL, runsURL(besides: storageURL)].map({ $0.deletingLastPathComponent() }) {
            let files = try? fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            for file in files ?? [] where file.lastPathComponent.hasPrefix(corruptFilePrefix) {
                try? setExcludedFromBackup(true, at: file)
            }
        }
    }

    @MainActor
    private static func restoreLibrary(
        from storageURL: URL,
        userDefaults: UserDefaults,
        fileManager: FileManager,
        decoder: JSONDecoder
    ) -> ExperimentCollectionRestoration {
        guard fileManager.fileExists(atPath: storageURL.path) else {
            return restoreLegacyCollections(from: userDefaults, decoder: decoder)
        }

        do {
            let document = try decoder.decode(
                ExperimentPersistenceDocument.self,
                from: Data(contentsOf: storageURL)
            )
            guard document.schemaVersion <= currentSchemaVersion else {
                return ExperimentCollectionRestoration(
                    document: emptyDocument,
                    message: String(
                        localized: """
                            Couldn’t fully restore the experiment library because it was created by a newer app version. \
                            Your in-memory work is still available.
                            """
                    ),
                    blocksWrites: true
                )
            }
            return ExperimentCollectionRestoration(
                document: document,
                message: document.discardedElementCount == 0
                    ? nil
                    : String(
                        localized: "Couldn’t fully restore some damaged experiment library entries. Your in-memory work is still available."
                    ),
                shouldPersist: document.discardedElementCount > 0
            )
        } catch {
            guard backUpCorruptStorageFile(at: storageURL, fileManager: fileManager) else {
                return ExperimentCollectionRestoration(
                    document: emptyDocument,
                    message: String(
                        localized: """
                            Couldn’t fully restore the experiment library because its file is unreadable. \
                            Your in-memory work is still available.
                            """
                    ),
                    blocksWrites: true
                )
            }

            var legacyRestoration = restoreLegacyCollections(
                from: userDefaults,
                decoder: decoder
            )
            legacyRestoration.message = String(
                localized: """
                    Couldn’t fully restore the damaged experiment library; a backup was preserved. \
                    Your in-memory work is still available.
                    """
            )
            legacyRestoration.shouldPersist = true
            return legacyRestoration
        }
    }

    @MainActor
    static func removeLegacyValues(from userDefaults: UserDefaults) {
        userDefaults.removeObject(forKey: legacySavedExperimentsKey)
        userDefaults.removeObject(forKey: legacyRunsKey)
    }
}

nonisolated struct ExperimentValueRestoration<Value: Sendable>: Sendable {
    let value: Value?
    let failed: Bool
}

nonisolated struct ExperimentCollectionRestoration: Sendable {
    var document: ExperimentPersistenceDocument
    var message: String?
    var shouldPersist = false
    var removeLegacyValuesAfterPersisting = false
    var blocksWrites = false
}

private extension ExperimentPersistenceRepository {
    @MainActor
    static func restoreLegacyCollections(
        from userDefaults: UserDefaults,
        decoder: JSONDecoder
    ) -> ExperimentCollectionRestoration {
        let experiments: ExperimentDecodedCollection<FoundationLabExperimentConfiguration>
        let runs: ExperimentDecodedCollection<FoundationLabExperimentRun>
        var hadFailures = false

        do {
            experiments = try restoreLegacyCollection(
                FoundationLabExperimentConfiguration.self,
                from: userDefaults,
                key: legacySavedExperimentsKey,
                decoder: decoder
            )
        } catch {
            experiments = ExperimentDecodedCollection(values: [], discardedElementCount: 0)
            hadFailures = true
        }

        do {
            runs = try restoreLegacyCollection(
                FoundationLabExperimentRun.self,
                from: userDefaults,
                key: legacyRunsKey,
                decoder: decoder
            )
        } catch {
            runs = ExperimentDecodedCollection(values: [], discardedElementCount: 0)
            hadFailures = true
        }

        let hadLegacyValues = userDefaults.object(forKey: legacySavedExperimentsKey) != nil
            || userDefaults.object(forKey: legacyRunsKey) != nil
        hadFailures = hadFailures
            || experiments.discardedElementCount > 0
            || runs.discardedElementCount > 0

        return ExperimentCollectionRestoration(
            document: ExperimentPersistenceDocument(
                schemaVersion: currentSchemaVersion,
                savedExperiments: experiments.values,
                runs: runs.values
            ),
            message: hadFailures
                ? String(
                    localized: "Couldn’t fully restore some legacy experiment library entries. Your in-memory work is still available."
                )
                : nil,
            shouldPersist: true,
            removeLegacyValuesAfterPersisting: hadLegacyValues && !hadFailures
        )
    }

    @MainActor
    static func restoreLegacyCollection<Element: Decodable & Sendable>(
        _ type: Element.Type,
        from userDefaults: UserDefaults,
        key: String,
        decoder: JSONDecoder
    ) throws -> ExperimentDecodedCollection<Element> {
        guard let data = userDefaults.data(forKey: key) else {
            return ExperimentDecodedCollection(values: [], discardedElementCount: 0)
        }
        return try ExperimentPersistenceDocument.decodeCollection(
            type,
            from: data,
            decoder: decoder
        )
    }

    @MainActor
    static func backUpCorruptStorageFile(
        at storageURL: URL,
        fileManager: FileManager
    ) -> Bool {
        let backupURL = storageURL.deletingLastPathComponent().appending(
            path: "\(corruptFilePrefix)\(UUID().uuidString).json"
        )
        do {
            try fileManager.moveItem(at: storageURL, to: backupURL)
            try? setExcludedFromBackup(true, at: backupURL)
            return true
        } catch {
            return false
        }
    }

    nonisolated static var defaultStorageDirectory: URL {
#if FOUNDATION_LAB_PACKAGE_TESTS
        fatalError("Tests must pass a storage directory, never open the user's library.")
#else
        URL.applicationSupportDirectory
            .appending(path: "Foundation Lab", directoryHint: .isDirectory)
#endif
    }

    nonisolated static var emptyDocument: ExperimentPersistenceDocument {
        ExperimentPersistenceDocument(schemaVersion: currentSchemaVersion)
    }
}

private extension FoundationLabExperimentRun {
    /// Tool output from these sources is recorded in the run's events.
    nonisolated var holdsPersonalData: Bool {
        let tools = Set(configuration.selectedTools)
        guard !tools.isEmpty else {
            // A list with a tool this version doesn't know decodes as empty, but the run still shows its use.
            return events.contains { $0.kind == .toolCall || $0.kind == .toolResult }
        }
        return !tools.isDisjoint(with: [.calendar, .contacts, .health, .location, .reminders])
    }
}
