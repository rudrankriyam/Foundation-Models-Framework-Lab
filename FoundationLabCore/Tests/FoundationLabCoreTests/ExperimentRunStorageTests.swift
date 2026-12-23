import Foundation
import FoundationLabCore
import Testing

@MainActor
struct ExperimentRunStorageTests {
    private let userDefaults: UserDefaults
    private let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
    private var libraryURL: URL { directory.appending(path: "experiment-library-v1.json") }
    private var runsDirectory: URL { directory.appending(path: "Runs") }
    private var runsURL: URL { runsDirectory.appending(path: "experiment-runs-v1.json") }

    init() throws {
        userDefaults = try #require(UserDefaults(suiteName: "ExperimentRunStorageTests-\(UUID().uuidString)"))
        try FileManager.default.createDirectory(at: runsDirectory, withIntermediateDirectories: true)
    }

    @Test func onlyPersonalRunHistoryIsExcludedFromBackup() async throws {
        let repository = makeRepository()
        repository.save(FoundationLabExperimentConfiguration(name: "Saved"))
        repository.record(makeRun(tools: [.weather]))
        #expect(await repository.flushPendingPersistence())
        #expect(try !isExcluded(runsDirectory))

        repository.record(makeRun(tools: [.contacts]))
        #expect(await repository.flushPendingPersistence())
        #expect(try isExcluded(runsDirectory))
        #expect(try !isExcluded(libraryURL))
        #expect(makeRepository().runs.count == 2)
    }

    @Test func runsInBothFilesAreMerged() async throws {
        let shared = makeRun(tools: [.weather])
        try writeLibrary(runs: [shared, makeRun(tools: [.health])])
        try JSONEncoder().encode([shared, makeRun(tools: [])]).write(to: runsURL)

        let repository = makeRepository()
        #expect(repository.runs.count == 3)
        #expect(await repository.flushPendingPersistence())

        let library = try JSONDecoder().decode(ExperimentPersistenceDocument.self, from: Data(contentsOf: libraryURL))
        #expect(library.runs.isEmpty)
        #expect(library.savedExperiments.count == 1)
        #expect(try isExcluded(runsDirectory))
        #expect(makeRepository().runs.count == 3)
    }

    @Test func launchExcludesDamagedCopies() throws {
        let corruptURLs = [directory, runsDirectory].map { $0.appending(path: "experiment-library-corrupt-1.json") }
        for url in corruptURLs {
            try Data("damaged".utf8).write(to: url)
        }

        _ = makeRepository()

        #expect(try !isExcluded(runsDirectory))
        #expect(try corruptURLs.allSatisfy(isExcluded))
    }

    @Test func launchRestoresTheMissingRunExclusion() throws {
        try JSONEncoder().encode([makeRun(tools: [.calendar])]).write(to: runsURL)

        _ = makeRepository()

        #expect(try isExcluded(runsDirectory))
    }

    @Test func unknownToolCountsAsPersonal() throws {
        let run = makeRun(
            tools: [.weather],
            events: [FoundationLabExperimentEvent(role: .tool, kind: .toolResult, text: "Ana, 555 0100")]
        )
        let json = try String(decoding: JSONEncoder().encode([run]), as: UTF8.self)
        try Data(json.replacing("[\"weather\"]", with: "[\"weather\",\"photos\"]").utf8).write(to: runsURL)

        #expect(makeRepository().runs.first?.configuration.selectedTools.isEmpty == true)
        #expect(try isExcluded(runsDirectory))
    }

    @Test func damagedRunsLeaveSavedExperimentsAlone() throws {
        try writeLibrary(runs: [])
        try Data("damaged".utf8).write(to: runsURL)

        let repository = makeRepository()
        #expect(repository.savedExperiments.count == 1)
        #expect(repository.persistenceErrorMessage != nil)

        let copy = try FileManager.default.contentsOfDirectory(at: runsDirectory, includingPropertiesForKeys: nil)
            .first { $0.lastPathComponent.contains("corrupt") }
        #expect(try isExcluded(#require(copy)))
    }

    private func makeRepository() -> ExperimentLibraryRepository {
        ExperimentLibraryRepository(userDefaults: userDefaults, storageDirectory: directory)
    }

    private func makeRun(
        tools: [FoundationLabBuiltInTool],
        events: [FoundationLabExperimentEvent]? = nil
    ) -> FoundationLabExperimentRun {
        FoundationLabExperimentRun(
            configuration: FoundationLabExperimentConfiguration(name: "Run", selectedTools: tools),
            prompt: "Prompt",
            response: "Response",
            startedAt: .now,
            duration: 1,
            provider: "",
            modelIdentifier: "",
            events: events
        )
    }

    private func writeLibrary(runs: [FoundationLabExperimentRun]) throws {
        let document = ExperimentPersistenceDocument(
            schemaVersion: 1,
            savedExperiments: [FoundationLabExperimentConfiguration(name: "Saved")],
            runs: runs
        )
        try JSONEncoder().encode(document).write(to: libraryURL)
    }

    private func isExcluded(_ url: URL) throws -> Bool {
        try URL(filePath: url.path).resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true
    }
}
