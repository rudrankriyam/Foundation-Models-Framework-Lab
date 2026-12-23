import Foundation
import FoundationLabCore
import Testing

@MainActor
final class ExperimentStoreTests {
    private let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
    private let store: ExperimentStore
    private let first = FoundationLabExperimentConfiguration(name: "First", prompt: "first")
    private let second = FoundationLabExperimentConfiguration(name: "Second", prompt: "second")

    init() {
        store = ExperimentStore(
            userDefaults: InMemoryUserDefaults(),
            storageDirectory: directory
        )
    }

    deinit {
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func openingAsksOnlyWhenEditsWouldBeLost() throws {
        store.open(first)
        store.open(second)
        #expect(store.activeExperiment.id == second.id)

        store.updateActiveExperiment { $0.instructions = "Edited" }
        store.open(first)
        #expect(store.activeExperiment.instructions == "Edited")

        store.confirmPendingExperiment(try #require(store.pendingExperiment))
        #expect(store.activeExperiment.id == first.id)
        #expect(store.pendingExperiment == nil)
    }

    @Test func onlyEditedExperimentsNeedAQuestionBeforeANewOne() {
        store.open(first)
        #expect(!store.hasUnrecoverableEdits)

        store.updateActiveExperiment { $0.instructions = "Edited" }
        #expect(store.hasUnrecoverableEdits)
    }

    @Test(arguments: [("rewritten", true), ("first", false), ("", false)])
    func typedPromptCountsAsAnEdit(typedText: String, asks: Bool) {
        store.open(first)
        store.typedPrompt = { _ in typedText }
        store.open(second)

        #expect((store.pendingExperiment != nil) == asks)
        #expect((store.activeExperiment.id == first.id) == asks)
    }

    @Test func loadedPromptLeftInTheFieldAfterAVoiceRunIsNotAnEdit() {
        store.open(first)
        store.typedPrompt = { _ in "first" }
        store.updateActiveExperiment { $0.prompt = "spoken" }
        recordRun()
        store.open(second)

        #expect(store.activeExperiment.id == second.id)
    }

    @Test func undoingASavedChangeByHandIsAnEdit() async {
        store.open(first)
        store.updateActiveExperiment { $0.instructions = "Changed" }
        await store.saveActiveExperiment()
        store.updateActiveExperiment { $0.instructions = "" }
        store.open(second)

        #expect(store.pendingExperiment?.id == second.id)
    }

    @Test func deletingTheSavedCopyMakesTheOpenExperimentTheLastOne() async {
        store.open(first)
        store.updateActiveExperiment { $0.instructions = "Changed" }
        await store.saveActiveExperiment()
        store.deleteSavedExperiment(id: first.id)
        store.open(second)

        #expect(store.pendingExperiment?.id == second.id)
    }

    @Test func deletingTheOpenedRunMakesTheOpenExperimentTheLastOne() {
        store.open(first)
        let run = recordRun()
        store.open(second)
        store.open(run)
        store.deleteRun(id: run.id)
        store.open(second)

        #expect(store.pendingExperiment?.id == second.id)
    }

    @Test func deletingTheOnlyRunOfAnUntouchedExperimentAsks() {
        store.open(first)
        let run = recordRun()
        #expect(!store.hasUnrecoverableEdits)

        store.deleteRun(id: run.id)
        #expect(store.hasUnrecoverableEdits)
    }

    @Test func runningAnEditedExperimentKeepsTheSavedCopyInMind() async {
        store.open(first)
        await store.saveActiveExperiment()
        store.updateActiveExperiment { $0.instructions = "Edited" }
        recordRun()
        store.updateActiveExperiment { $0.instructions = "" }
        #expect(!store.hasUnrecoverableEdits)

        store.deleteSavedExperiment(id: first.id)
        #expect(store.hasUnrecoverableEdits)
    }

    @Test(arguments: [false, true])
    func deletingTheRunBehindANewCopyAsks(afterConfirmation: Bool) async throws {
        store.open(first)
        let run = recordRun()
        store.updateActiveExperiment { $0.instructions = "Newer" }
        await store.saveActiveExperiment()
        if afterConfirmation {
            store.updateActiveExperiment { $0.instructions = "Unsaved" }
        }
        store.open(run)
        if afterConfirmation {
            store.confirmPendingExperiment(try #require(store.pendingExperiment))
        }
        #expect(store.activeExperiment.id != first.id)
        #expect(!store.hasUnrecoverableEdits)

        store.deleteRun(id: run.id)
        #expect(store.hasUnrecoverableEdits)
    }

    @Test func savingAfterAVoiceRunDoesNotTurnTheLoadedPromptIntoAnEdit() async {
        store.open(first)
        store.typedPrompt = { _ in "first" }
        store.updateActiveExperiment { $0.prompt = "spoken" }
        await store.saveActiveExperiment()
        store.open(second)

        #expect(store.activeExperiment.id == second.id)
    }

    @Test func modelFallbackDoesNotHideARestoredDraft() {
        store.updateActiveExperiment { $0.instructions = "Restored draft" }
        var adapted = store.activeExperiment
        adapted.instructions += "."
        store.adaptActiveExperiment(to: adapted)
        store.open(first)

        #expect(store.pendingExperiment?.id == first.id)
    }

    @Test func savingANewerRunUpdatesTheExperiment() async {
        store.open(FoundationLabExperimentConfiguration(id: first.id, name: "First"))
        await store.saveActiveExperiment()
        store.updateActiveExperiment { $0.prompt = "typed" }
        let run = recordRun()
        store.open(second)
        store.open(run)
        await store.saveActiveExperiment()

        #expect(store.savedExperiments.map(\.prompt) == ["typed"])
    }

    @Test func savingAnOlderRunKeepsTheNewerExperiment() async {
        store.open(first)
        let run = recordRun()
        store.updateActiveExperiment { $0.instructions = "Newer" }
        await store.saveActiveExperiment()
        store.open(run)
        await store.saveActiveExperiment()

        #expect(store.savedExperiments.count == 2)
        #expect(store.savedExperiments.first { $0.id == first.id }?.instructions == "Newer")
    }

    @discardableResult
    private func recordRun() -> FoundationLabExperimentRun {
        let run = FoundationLabExperimentRun(
            configuration: store.activeExperiment,
            prompt: store.activeExperiment.prompt,
            response: "Response",
            startedAt: .now,
            duration: 1,
            provider: "",
            modelIdentifier: ""
        )
        store.record(run)
        return run
    }
}

/// Keeps the tests out of the user's preferences.
private final class InMemoryUserDefaults: UserDefaults, @unchecked Sendable {
    private var values: [String: Any] = [:]

    override func object(forKey defaultName: String) -> Any? { values[defaultName] }
    override func data(forKey defaultName: String) -> Data? { values[defaultName] as? Data }
    override func set(_ value: Any?, forKey defaultName: String) { values[defaultName] = value }
    override func removeObject(forKey defaultName: String) { values[defaultName] = nil }
}
