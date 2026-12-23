import Foundation
import Testing
@testable import FoundationLabCore

@Suite("Audio session leases")
@MainActor
struct AudioSessionLeaseCoordinatorTests {
    private actor Session {
        private(set) var isActive = false

        func setActive(_ active: Bool, after delay: Duration = .zero) async throws {
            try await Task.sleep(for: delay)
            isActive = active
        }
    }

    @Test("Stopping an old recording keeps a newer one active")
    func staleDeactivationIsIgnored() async throws {
        let coordinator = AudioSessionLeaseCoordinator()
        let session = Session()
        let first = UUID()

        try await coordinator.activate(first) { try await session.setActive(true) }
        try await coordinator.activate(UUID()) { try await session.setActive(true) }

        #expect(coordinator.deactivate(first) { try await session.setActive(false) } == nil)
        #expect(await session.isActive)
    }

    @Test("A slow stop finishes before the next start")
    func deactivationFinishesBeforeNextActivation() async throws {
        let coordinator = AudioSessionLeaseCoordinator()
        let session = Session()
        let first = UUID()

        try await coordinator.activate(first) { try await session.setActive(true) }
        let stop = coordinator.deactivate(first) { try await session.setActive(false, after: .milliseconds(50)) }
        try await coordinator.activate(UUID()) { try await session.setActive(true) }
        try await stop?.value

        #expect(await session.isActive)
    }

    @Test("Stopping during a start leaves the session inactive")
    func deactivationDuringActivation() async throws {
        let coordinator = AudioSessionLeaseCoordinator()
        let session = Session()
        let lease = UUID()

        var hasStarted = false
        let start = Task {
            hasStarted = true
            try await coordinator.activate(lease) { try await session.setActive(true, after: .milliseconds(50)) }
        }
        while !hasStarted { await Task.yield() }
        let stop = coordinator.deactivate(lease) { try await session.setActive(false) }
        try await start.value
        try await stop?.value

        #expect(stop != nil)
        #expect(await session.isActive == false)
    }
}
