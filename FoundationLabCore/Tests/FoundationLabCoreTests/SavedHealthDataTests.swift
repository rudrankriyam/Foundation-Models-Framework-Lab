import Foundation
import SwiftData
import Testing

@MainActor
@Suite("Saved Health data")
struct SavedHealthDataTests {
    @Test("A deletion that stopped before compaction is finished later")
    func finishesInterruptedDeletion() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appending(path: "health.store")
        let container = try ModelContainer(
            for: HealthMetric.self, HealthSession.self,
            configurations: ModelConfiguration(url: storeURL)
        )
        let context = container.mainContext
        let message = BuddyMessage(content: "interrupted-deletion-text", isFromUser: true)
        context.insert(message)
        try context.save()
        context.delete(message)
        try context.save()
        #expect(try storedBytes(in: directory).contains("interrupted-deletion-text"))
        try Data().write(to: SavedHealthData.deletionMarkerURL(for: storeURL))
        #expect(try SavedHealthData.exists(in: context))

        try SavedHealthData.finishPendingDeletion(in: context)

        #expect(try !SavedHealthData.exists(in: context))
        #expect(try !storedBytes(in: directory).contains("interrupted-deletion-text"))
    }

    private func storedBytes(in directory: URL) throws -> String {
        try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .map { String(bytes: try Data(contentsOf: $0), encoding: .isoLatin1) ?? "" }
            .joined()
    }
}
