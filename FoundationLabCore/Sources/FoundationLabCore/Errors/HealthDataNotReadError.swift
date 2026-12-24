import Foundation

/// The model answered a health question without reading any health data, so its answer is not returned.
public struct HealthDataNotReadError: LocalizedError, Sendable, Equatable {
    public init() {}

    public var errorDescription: String? {
        String(localized: "Foundation Lab didn’t read any Health data, so it can’t answer this question. Try again.")
    }
}
