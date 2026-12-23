import FoundationLabCore

extension AudioSessionLeaseCoordinator {
    /// The app has one audio session, shared by speech recognition and speech playback.
    static let voice = AudioSessionLeaseCoordinator()
}
