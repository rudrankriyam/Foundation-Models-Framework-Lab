import Foundation
import FoundationLabCore
import Testing

@MainActor
struct ExperimentStoreTests {
    private let store: ExperimentStore
    private let first = FoundationLabExperimentConfiguration(name: "First", prompt: "first")
    private let second = FoundationLabExperimentConfiguration(name: "Second", prompt: "second")

    init() throws {
        store = ExperimentStore(
            userDefaults: try #require(UserDefaults(suiteName: "ExperimentStoreTests-\(UUID().uuidString)")),
            storageDirectory: URL.temporaryDirectory.appending(path: UUID().uuidString)
        )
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

    @Test(arguments: [("rewritten", true), ("first", false), ("", false)])
    func typedPromptCountsAsAnEdit(typedText: String, asks: Bool) {
        store.open(first)
        store.typedPrompt = { _ in typedText }
        store.open(second)

        #expect((store.pendingExperiment != nil) == asks)
        #expect((store.activeExperiment.id == first.id) == asks)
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
