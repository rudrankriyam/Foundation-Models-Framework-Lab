//
//  HealthSession.swift
//  FoundationLab
//
//  Created by Rudrank Riyam on 6/23/25.
//

import Foundation
import SwiftData

@Model
final class HealthSession {
    var id: UUID
    var startDate: Date
    var endDate: Date?
    var messages: [BuddyMessage]
    var sessionType: SessionType
    var summary: String?

    init(sessionType: SessionType = .general) {
        self.id = UUID()
        self.startDate = Date()
        self.sessionType = sessionType
        self.messages = []
    }

    func addMessage(_ message: BuddyMessage) {
        messages.append(message)
    }

    func endSession(withSummary summary: String? = nil) {
        self.endDate = Date()
        self.summary = summary
    }

    /// Earlier versions saved every Health chat message. Nothing writes these records now.
    static func hasSavedMessages(in context: ModelContext) -> Bool {
        let sessionCount = (try? context.fetchCount(FetchDescriptor<HealthSession>())) ?? 0
        let messageCount = (try? context.fetchCount(FetchDescriptor<BuddyMessage>())) ?? 0
        return sessionCount + messageCount > 0
    }

    static func deleteSavedMessages(in context: ModelContext) throws {
        do {
            // Deleting a session does not delete its messages.
            try context.fetch(FetchDescriptor<BuddyMessage>()).forEach(context.delete)
            try context.fetch(FetchDescriptor<HealthSession>()).forEach(context.delete)
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}

@Model
final class BuddyMessage {
    var id: UUID
    var content: String
    var isFromUser: Bool
    var timestamp: Date
    var relatedMetricTypes: [MetricType]

    init(content: String, isFromUser: Bool, relatedMetricTypes: [MetricType] = []) {
        self.id = UUID()
        self.content = content
        self.isFromUser = isFromUser
        self.timestamp = Date()
        self.relatedMetricTypes = relatedMetricTypes
    }
}

enum SessionType: String, Codable, CaseIterable {
    case general = "General Chat"
    case healthCheck = "Health Check-in"
    case goalSetting = "Goal Setting"
    case analysis = "Health Analysis"
    case coaching = "Coaching Session"

    var icon: String {
        switch self {
        case .general: return "bubble.left.and.bubble.right.fill"
        case .healthCheck: return "heart.text.square.fill"
        case .goalSetting: return "target"
        case .analysis: return "chart.xyaxis.line"
        case .coaching: return "person.fill.questionmark"
        }
    }
}
