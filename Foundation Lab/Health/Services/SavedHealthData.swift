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
        let marker = try JSONEncoder().encode(Date.now)
        for url in storeURLs(in: context) {
            try marker.write(to: deletionMarkerURL(for: url), options: .atomic)
        }
        try deleteRecords(in: context, before: .distantFuture)
        try compactStores(in: context)
    }

    /// Completes a deletion that stopped early, for example because the app was closed.
    ///
    /// Only records from before that deletion are removed. When its time is unreadable or lies in the future,
    /// all records stay, and the person can still delete them.
    static func finishPendingDeletion(in context: ModelContext) throws {
        guard isDeletionPending(in: context) else { return }

        let deletionDate = storeURLs(in: context)
            .compactMap { try? JSONDecoder().decode(Date.self, from: Data(contentsOf: deletionMarkerURL(for: $0))) }
            .min()
        if let deletionDate, deletionDate <= .now {
            try deleteRecords(in: context, before: deletionDate)
        }
        try compactStores(in: context)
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

    private static func deleteRecords(in context: ModelContext, before date: Date) throws {
        do {
            // Deleting a session does not delete its messages.
            try context.fetch(FetchDescriptor<HealthSession>(predicate: #Predicate { $0.startDate < date }))
                .filter { session in session.messages.allSatisfy { $0.timestamp < date } }
                .forEach(context.delete)
            try context.fetch(FetchDescriptor<BuddyMessage>(predicate: #Predicate { $0.timestamp < date }))
                .forEach(context.delete)
            try context.fetch(FetchDescriptor<HealthMetric>(predicate: #Predicate { $0.timestamp < date }))
                .forEach(context.delete)
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    private static func compactStores(in context: ModelContext) throws {
        for url in storeURLs(in: context) {
            try compactStore(at: url)
            try FileManager.default.removeItem(at: deletionMarkerURL(for: url))
        }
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
