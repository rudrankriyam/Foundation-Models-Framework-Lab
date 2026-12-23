import Foundation

/// Runs audio session changes one at a time and lets only the latest activation deactivate the session.
@MainActor
public final class AudioSessionLeaseCoordinator {
    public typealias Operation = @Sendable () async throws -> Void

    private var currentLease: UUID?
    private var lastOperation: Task<Void, any Error>?

    public init() {}

    public func activate(_ lease: UUID, using operation: @escaping Operation) async throws {
        currentLease = lease
        try await enqueue(operation).value
    }

    /// Returns `nil` when a newer activation owns the session, so it must stay active.
    @discardableResult
    public func deactivate(_ lease: UUID, using operation: @escaping Operation) -> Task<Void, any Error>? {
        guard currentLease == lease else { return nil }
        currentLease = nil
        return enqueue(operation)
    }

    private func enqueue(_ operation: @escaping Operation) -> Task<Void, any Error> {
        let previousOperation = lastOperation
        let task = Task {
            _ = await previousOperation?.result
            try await operation()
        }
        lastOperation = task
        return task
    }
}
