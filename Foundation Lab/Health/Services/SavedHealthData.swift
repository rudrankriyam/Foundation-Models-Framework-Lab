//
//  SavedHealthData.swift
//  Foundation Lab
//

import Foundation
import SQLite3
import SwiftData

/// Health chat messages and measurements that earlier versions saved. Nothing writes these records now.
@MainActor
enum SavedHealthData {
    enum DeletionError: Error {
        case compactionFailed(code: Int32)
    }

    static func exists(in context: ModelContext) throws -> Bool {
        try isDeletionPending(in: context)
            || context.fetchCount(FetchDescriptor<BuddyMessage>()) > 0
            || context.fetchCount(FetchDescriptor<HealthSession>()) > 0
            || context.fetchCount(FetchDescriptor<HealthMetric>()) > 0
    }

    static func deleteAll(in context: ModelContext) throws {
        let storeURLs = storeURLs(in: context)
        for url in storeURLs {
            try Data().write(to: deletionMarkerURL(for: url))
        }

        do {
            // Deleting a session does not delete its messages.
            try context.fetch(FetchDescriptor<BuddyMessage>()).forEach(context.delete)
            try context.fetch(FetchDescriptor<HealthSession>()).forEach(context.delete)
            try context.fetch(FetchDescriptor<HealthMetric>()).forEach(context.delete)
            try context.save()
        } catch {
            context.rollback()
            throw error
        }

        for url in storeURLs {
            try compactStore(at: url)
            try FileManager.default.removeItem(at: deletionMarkerURL(for: url))
        }
    }

    /// Completes a deletion that stopped early, for example because the app was closed.
    static func finishPendingDeletion(in context: ModelContext) throws {
        guard isDeletionPending(in: context) else { return }
        try deleteAll(in: context)
    }

    static func deletionMarkerURL(for storeURL: URL) -> URL {
        storeURL.appendingPathExtension("deletion-pending")
    }

    private static func isDeletionPending(in context: ModelContext) -> Bool {
        storeURLs(in: context).contains {
            FileManager.default.fileExists(atPath: deletionMarkerURL(for: $0).path)
        }
    }

    private static func storeURLs(in context: ModelContext) -> [URL] {
        context.container.configurations.filter { !$0.isStoredInMemoryOnly }.map(\.url)
    }

    /// Deleted rows stay readable in the store's files until SQLite rewrites them.
    /// `ModelContainer.erase()` also clears the files, but using the container afterwards crashes.
    private static func compactStore(at url: URL) throws {
        var database: OpaquePointer?
        defer { sqlite3_close(database) }

        try check(sqlite3_open_v2(url.path, &database, SQLITE_OPEN_READWRITE, nil))
        sqlite3_busy_timeout(database, 1_000)
        try check(sqlite3_exec(database, "VACUUM", nil, nil, nil))
        try check(sqlite3_wal_checkpoint_v2(database, nil, SQLITE_CHECKPOINT_TRUNCATE, nil, nil))
    }

    private static func check(_ code: Int32) throws {
        guard code == SQLITE_OK else { throw DeletionError.compactionFailed(code: code) }
    }
}
