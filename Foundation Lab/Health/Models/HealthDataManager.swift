//
//  HealthDataManager.swift
//  FoundationLab
//
//  Created by Rudrank Riyam on 6/23/25.
//

import Foundation
import Observation

@MainActor
@Observable
final class HealthDataManager {
    // MARK: - Services

    let healthKitService: HealthKitService

    // MARK: - Observable State

    var isAuthorized: Bool = false
    private(set) var todaySteps: Double?
    private(set) var todayActiveEnergy: Double?
    private(set) var todayDistance: Double?
    private(set) var currentHeartRate: Double?
    private(set) var lastNightSleep: Double?
    private(set) var lastUpdated: Date?
    private var startOfMeasuredDay: Date?
    private var startedReads = 0
    private var newestFinishedRead = 0

    var hasValuesForToday: Bool {
        startOfMeasuredDay == Calendar.current.startOfDay(for: .now)
    }

    var currentMetrics: [MetricType: Double] {
        var metrics: [MetricType: Double] = [:]
        metrics[.steps] = todaySteps
        metrics[.activeEnergy] = todayActiveEnergy
        metrics[.distance] = todayDistance
        metrics[.heartRate] = currentHeartRate
        metrics[.sleep] = lastNightSleep
        return metrics
    }

    // MARK: - Initialization

    init() {
        self.healthKitService = HealthKitService()
    }

    // MARK: - Authorization

    func requestAuthorization() async throws {
        guard !isAuthorized else { return }

        try await healthKitService.requestAuthorization()
        isAuthorized = await healthKitService.isAuthorized
    }

    // MARK: - Fetch Today's Data

    func fetchTodayHealthData() async throws {
        guard isAuthorized else {
            throw HealthDataManagerError.notAuthorized
        }

        startedReads += 1
        let read = startedReads
        let fetchDate = Date()
        let startOfDay = Calendar.current.startOfDay(for: fetchDate)
        let metrics = try await healthKitService.fetchMetrics(on: fetchDate)
        guard read > newestFinishedRead else { return }
        newestFinishedRead = read

        todaySteps = metrics.steps
        todayActiveEnergy = metrics.activeEnergy
        todayDistance = metrics.distance
        currentHeartRate = metrics.heartRate
        lastNightSleep = metrics.sleep
        lastUpdated = fetchDate
        startOfMeasuredDay = startOfDay
    }

    // MARK: - Fetch Other Days

    func fetchMetrics(on day: Date) async throws -> DailyHealthMetrics {
        guard isAuthorized else {
            throw HealthDataManagerError.notAuthorized
        }
        return try await healthKitService.fetchMetrics(on: day)
    }

    // MARK: - Fetch Weekly Data

    func fetchWeeklyData() async -> [MetricType: [DailyMetricData]] {
        await healthKitService.fetchWeeklyData()
    }
}

// MARK: - Singleton Instance

extension HealthDataManager {
    static let shared = HealthDataManager()
}

// MARK: - Errors

enum HealthDataManagerError: LocalizedError {
    case notAuthorized

    var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return String(localized: "Allow Health access in Settings, then try again.")
        }
    }
}
