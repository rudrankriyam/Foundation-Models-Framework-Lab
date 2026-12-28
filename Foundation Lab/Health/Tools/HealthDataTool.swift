//
//  HealthDataTool.swift
//  FoundationLab
//
//  Created by Rudrank Riyam on 6/23/25.
//

import Foundation
import FoundationModels
import FoundationModelsKit
import SwiftData
import SwiftUI

/// The message being answered, so that the tool can check the day the model passes.
@MainActor
final class HealthQuestion {
    var text = "" {
        didSet { hasAskedForDay = false }
    }
    private var hasAskedForDay = false

    func shouldAskForDayAgain() -> Bool {
        defer { hasAskedForDay = true }
        return !hasAskedForDay
    }
}

struct HealthDataTool: Tool {
    let name = "fetchHealthData"
    let description = "Read authorized HealthKit measurements for today, this week, or a specific metric"

    let question: HealthQuestion

    @Generable
    struct Arguments: RuntimeCompatibleGenerable {
        @Guide(
            description: """
            The type of health data to fetch: 'today', 'weekly', or specific metric like 'steps', 'heartRate',
            'sleep', 'activeEnergy' (calories burned), 'distance'
            """
        )
        var dataType: String

        @Guide(
            description: """
            The day or period the user asks about, in English: 'today', 'yesterday', 'this week', or their own words,
            such as 'Friday', 'December 20' or 'last month'. Defaults to 'today'.
            """
        )
        var day: String?

        @Guide(description: "Whether to refresh from HealthKit (true) or reuse values from the last refresh (false). Defaults to false.")
        var refreshFromHealthKit: Bool?
    }

    func call(arguments: Arguments) async throws -> some PromptRepresentable {
        // Validate input
        let dataType = arguments.dataType.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !dataType.isEmpty else {
            return createErrorOutput(error: "Choose today, weekly, steps, heartRate, sleep, activeEnergy, or distance.")
        }

        let healthManager = await MainActor.run { HealthDataManager.shared }

        let passedWords = (arguments.day ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let dayWords = HealthDay.words(passedWords, askedIn: await question.text)
        let day = dataType.lowercased() == "sleep" ? HealthDay(night: dayWords) : HealthDay(dayWords)
        guard day == .today else {
            return await fetchOtherDay(day, words: dayWords, passedWords: passedWords, dataType: dataType)
        }

        let hasValuesForToday = await healthManager.hasValuesForToday
        let refreshFlag = arguments.refreshFromHealthKit == true || !hasValuesForToday

        switch dataType.lowercased() {
        case "today":
            return await fetchTodayData(healthManager: healthManager, refresh: refreshFlag)
        case "weekly":
            return await fetchWeeklyData(healthManager: healthManager)
        case "steps":
            return await fetchSpecificMetric(
                healthManager: healthManager,
                type: .steps,
                refresh: refreshFlag
            )
        case "heartrate":
            return await fetchSpecificMetric(
                healthManager: healthManager,
                type: .heartRate,
                refresh: refreshFlag
            )
        case "sleep":
            return await fetchSpecificMetric(
                healthManager: healthManager,
                type: .sleep,
                refresh: refreshFlag
            )
        case "activeenergy":
            return await fetchSpecificMetric(
                healthManager: healthManager,
                type: .activeEnergy,
                refresh: refreshFlag
            )
        case "distance":
            return await fetchSpecificMetric(
                healthManager: healthManager,
                type: .distance,
                refresh: refreshFlag
            )
        default:
            let message = """
            Invalid data type. Use 'today', 'weekly', 'steps', 'heartRate', 'sleep', 'activeEnergy', or 'distance'.
            """
            return createErrorOutput(error: message)
        }
    }
}

private extension HealthDataTool {
    private func fetchTodayData(healthManager: HealthDataManager, refresh: Bool) async -> GeneratedContent {
        if refresh {
            do {
                try await healthManager.fetchTodayHealthData()
            } catch {
                return createErrorOutput(error: error.localizedDescription)
            }
        }

        let metricValues = await MainActor.run {
            (
                healthManager.todaySteps,
                healthManager.todayActiveEnergy,
                healthManager.todayDistance,
                healthManager.currentHeartRate,
                healthManager.lastNightSleep,
                healthManager.lastUpdated
            )
        }
        let metricsJSON = """
        {
            "steps": \(jsonNumber(metricValues.0)),
            "activeEnergy": \(jsonNumber(metricValues.1)),
            "distance": \(jsonNumber(metricValues.2)),
            "heartRate": \(jsonNumber(metricValues.3)),
            "sleep": \(jsonNumber(metricValues.4))
        }
        """
        let availableMetricCount = [
            metricValues.0,
            metricValues.1,
            metricValues.2,
            metricValues.3,
            metricValues.4
        ].compactMap { $0 }.count
        let status: String
        let message: String
        if availableMetricCount == 0 {
            status = "unavailable"
            message = "No readable health measurements were returned"
        } else if availableMetricCount < 5 {
            status = "partial"
            message = "\(availableMetricCount) of 5 requested health measurements were available"
        } else {
            status = "success"
            message = "All requested HealthKit measurements were available"
        }

        return GeneratedContent(properties: [
            "status": status,
            "dataType": "today",
            "metrics": metricsJSON,
            "timestamp": timestamp(metricValues.5),
            "message": message
        ])
    }

    private func fetchOtherDay(
        _ day: HealthDay,
        words: String,
        passedWords: String,
        dataType: String
    ) async -> GeneratedContent {
        let isCorrected = words != passedWords
        // Answers name the day of the model's own call, so a wrong "yesterday" has to be called again.
        if isCorrected, words.hasSuffix(" before last") || words.hasSuffix(" yesterday"), await question.shouldAskForDayAgain() {
            return createUnreadableDayOutput(
                day: passedWords,
                message: "The user asked about \(words). Call fetchHealthData again with day '\(words)'."
            )
        }

        let healthManager = await MainActor.run { HealthDataManager.shared }
        return switch day {
        case .past(let date):
            await fetchPastDay(
                date,
                name: isCorrected && words.contains(" ") ? words : nil,
                dataType: dataType,
                healthManager: healthManager
            )
        case .lastSevenDays where ["heartrate", "distance"].contains(dataType.lowercased()):
            createUnreadableDayOutput(
                day: words,
                message: "Weekly values exist only for steps, active energy and sleep."
            )
        case .today, .lastSevenDays:
            await fetchWeeklyData(healthManager: healthManager)
        case .unreadablePeriod:
            createUnreadableDayOutput(
                day: words,
                message: "'\(words)' cannot be read. Only single days and the last 7 days can be read."
            )
        case .notUnderstood:
            createUnreadableDayOutput(day: words, message: "'\(words)' was not understood as a day in the past.")
        }
    }

    private func fetchPastDay(
        _ date: Date,
        name: String?,
        dataType: String,
        healthManager: HealthDataManager
    ) async -> GeneratedContent {
        let metrics: DailyHealthMetrics
        do {
            metrics = try await healthManager.fetchMetrics(on: date)
        } catch {
            return createErrorOutput(error: error.localizedDescription)
        }

        let values: [(type: MetricType, value: Double?)] = [
            (.steps, metrics.steps),
            (.activeEnergy, metrics.activeEnergy),
            (.distance, metrics.distance),
            (.heartRate, metrics.heartRate),
            (.sleep, metrics.sleep)
        ]
        let requested = values.filter {
            $0.type.rawValue.replacing(" ", with: "").lowercased() == dataType.lowercased()
        }
        // Without its night, the sleep value of a whole day is later repeated as last night's.
        let answered = requested.isEmpty ? values.filter { $0.type != .sleep } : requested
        let results = answered.map { type, value in
            "\(type.rawValue): \(value.map { formatValue($0, for: type) } ?? "no readable measurement")"
        }

        return GeneratedContent(properties: [
            "status": answered.contains { $0.value != nil } ? "success" : "unavailable",
            "day": [name, dayInWords(date)].compactMap { $0 }.joined(separator: ", "),
            "goal": "unknown",
            "message": results.joined(separator: ", ")
        ])
    }

    private func createUnreadableDayOutput(day: String, message: String) -> GeneratedContent {
        GeneratedContent(properties: [
            "status": "unavailable",
            "day": day,
            "message": message
        ])
    }

    nonisolated private func dayInWords(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).month(.wide).day().year().locale(Locale(identifier: "en_US")))
    }

    private func fetchWeeklyData(healthManager: HealthDataManager) async -> GeneratedContent {
        let weeklyData = await healthManager.fetchWeeklyData()

        var weeklyStatsArray: [String] = []
        var availableDayCount = 0
        var requestedDayCount = 0

        for (metric, dailyData) in weeklyData {
            let values = dailyData.compactMap(\.value)
            availableDayCount += values.count
            requestedDayCount += dailyData.count
            let total = values.reduce(0, +)
            let average = values.isEmpty ? nil : total / Double(values.count)

            weeklyStatsArray.append("""
                "\(metric.rawValue)": {
                    "total": \(values.isEmpty ? "null" : jsonNumber(total)),
                    "average": \(jsonNumber(average)),
                    "days": \(values.count)
                }
                """)
        }

        let weeklyStatsJSON = "{\(weeklyStatsArray.joined(separator: ","))}"
        let status: String
        let message: String
        if availableDayCount == 0 {
            status = "unavailable"
            message = "No readable weekly health samples were returned"
        } else if availableDayCount < requestedDayCount {
            status = "partial"
            message = "Health data was available for \(availableDayCount) of \(requestedDayCount) daily samples"
        } else {
            status = "success"
            message = "All requested weekly HealthKit samples were available"
        }

        return GeneratedContent(properties: [
            "status": status,
            "dataType": "weekly",
            "weeklyStats": weeklyStatsJSON,
            "timestamp": ISO8601DateFormatter().string(from: Date()),
            "message": message
        ])
    }

    private func fetchSpecificMetric(
        healthManager: HealthDataManager,
        type: MetricType,
        refresh: Bool
    ) async -> GeneratedContent {
        if refresh {
            do {
                try await healthManager.fetchTodayHealthData()
            } catch {
                return createErrorOutput(error: error.localizedDescription)
            }
        }

        let (value, lastUpdated) = await MainActor.run {
            (healthManager.currentMetrics[type], healthManager.lastUpdated)
        }
        let updatedAt = timestamp(lastUpdated)

        guard let value else {
            return GeneratedContent(properties: [
                "status": "unavailable",
                "metric": type.rawValue,
                "unit": type.defaultUnit,
                "timestamp": updatedAt,
                "message": "No readable \(type.rawValue) measurement was returned"
            ])
        }

        var properties: [(String, any ConvertibleToGeneratedContent)] = [
            ("status", "success"),
            ("metric", type.rawValue),
            ("value", value),
            ("unit", type.defaultUnit),
            ("icon", type.icon),
            ("goal", "unknown")
        ]
        if [.steps, .activeEnergy, .sleep].contains(type) {
            let recentValues = await healthManager.fetchWeeklyData()[type]?.compactMap(\.value) ?? []
            if !recentValues.isEmpty {
                let average = recentValues.reduce(0, +) / Double(recentValues.count)
                properties.append(("averageOfLast7Days", formatValue(average, for: type)))
            }
        }
        properties += [
            ("timestamp", updatedAt),
            ("message", "\(type.rawValue): \(formatValue(value, for: type))")
        ]
        return GeneratedContent(properties: properties) { first, _ in first }
    }

    nonisolated private func formatValue(_ value: Double, for type: MetricType) -> String {
        switch type {
        case .steps, .activeEnergy:
            return "\(Int(value))"
        case .heartRate:
            return "\(Int(value)) bpm"
        case .sleep:
            return value.formatted(.number.precision(.fractionLength(1))) + " hours"
        case .distance:
            return value.formatted(.number.precision(.fractionLength(2))) + " km"
        default:
            return value.formatted(.number.precision(.fractionLength(1)))
        }
    }

    nonisolated private func timestamp(_ date: Date?) -> String {
        ISO8601DateFormatter().string(from: date ?? Date())
    }

    nonisolated private func jsonNumber(_ value: Double?) -> String {
        guard let value,
              let data = try? JSONEncoder().encode(value),
              let encodedValue = String(data: data, encoding: .utf8) else {
            return "null"
        }
        return encodedValue
    }

    private func createErrorOutput(error: String) -> GeneratedContent {
        return GeneratedContent(properties: [
            "status": "error",
            "error": error,
            "message": "HealthKit data could not be read"
        ])
    }
}
