import Foundation
import SwiftData
import Testing

@MainActor
@Suite("Saved Health data")
struct SavedHealthDataTests {
    @Test("Deleting everything also clears the store's files")
    func deletesEverything() throws {
        try withStore { context, storeURL in
            let session = HealthSession()
            session.addMessage(BuddyMessage(content: "saved-text", isFromUser: true))
            context.insert(session)
            context.insert(HealthMetric(type: .steps, value: 1, unit: "saved-reading"))
            try context.save()
            #expect(try storedBytes(nextTo: storeURL).contains("saved-text"))

            try SavedHealthData.deleteAll(in: context)

            #expect(try !SavedHealthData.exists(in: context))
            #expect(try !storedBytes(nextTo: storeURL).contains("saved-"))
        }
    }

    @Test("An interrupted deletion removes older records and keeps newer ones")
    func finishesInterruptedDeletion() throws {
        try withStore { context, storeURL in
            context.insert(BuddyMessage(content: "older-text", isFromUser: true))
            context.insert(HealthMetric(type: .steps, value: 1, unit: "older-reading"))
            try context.save()
            try JSONEncoder().encode(Date.now).write(to: SavedHealthData.deletionMarkerURL(for: storeURL))
            context.insert(BuddyMessage(content: "newer-text", isFromUser: true))
            context.insert(HealthMetric(type: .steps, value: 2, unit: "newer-reading"))
            try context.save()

            try SavedHealthData.finishPendingDeletion(in: context)

            #expect(try context.fetch(FetchDescriptor<BuddyMessage>()).map(\.content) == ["newer-text"])
            #expect(try context.fetch(FetchDescriptor<HealthMetric>()).map(\.unit) == ["newer-reading"])
            #expect(try !storedBytes(nextTo: storeURL).contains("older-"))
        }
    }

    @Test("A deletion without a usable time removes only leftover text", arguments: [
        Data(), try JSONEncoder().encode(Date.now.addingTimeInterval(3_600))
    ])
    func keepsRecordsWithoutUsableTime(marker: Data) throws {
        try withStore { context, storeURL in
            let deleted = BuddyMessage(content: "deleted-text", isFromUser: true)
            context.insert(deleted)
            context.insert(BuddyMessage(content: "kept-text", isFromUser: true))
            try context.save()
            context.delete(deleted)
            try context.save()
            #expect(try storedBytes(nextTo: storeURL).contains("deleted-text"))
            try marker.write(to: SavedHealthData.deletionMarkerURL(for: storeURL))

            try SavedHealthData.finishPendingDeletion(in: context)

            #expect(try context.fetch(FetchDescriptor<BuddyMessage>()).map(\.content) == ["kept-text"])
            #expect(try !storedBytes(nextTo: storeURL).contains("deleted-text"))
            #expect(!FileManager.default.fileExists(atPath: SavedHealthData.deletionMarkerURL(for: storeURL).path))
        }
    }

    private func withStore(_ body: (ModelContext, URL) throws -> Void) throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appending(path: "health.store")
        let container = try ModelContainer(
            for: HealthMetric.self, HealthSession.self,
            configurations: ModelConfiguration(url: storeURL)
        )
        try body(container.mainContext, storeURL)
    }

    private func storedBytes(nextTo storeURL: URL) throws -> String {
        try FileManager.default.contentsOfDirectory(
            at: storeURL.deletingLastPathComponent(), includingPropertiesForKeys: nil
        )
        .map { String(bytes: try Data(contentsOf: $0), encoding: .isoLatin1) ?? "" }
        .joined()
    }
}
