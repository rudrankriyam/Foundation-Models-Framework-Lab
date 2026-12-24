import AppIntents
import Foundation
import FoundationLabCore
import FoundationModelsKit

struct QueryHealthDataIntent: AppIntent {
    static let title: LocalizedStringResource = "Read Health Data"
    static let description = IntentDescription(
        "Answers a question using Health data you have authorized Foundation Lab to read."
    )
    static let openAppWhenRun = true

    @Parameter(
        title: "Request",
        requestValueDialog: IntentDialog("What do you want to know about your available Health data?")
    )
    var query: String

    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        do {
            let response = try await QueryHealthDataUseCase().execute(
                QueryHealthDataRequest(
                    query: query,
                    systemPrompt: """
                    Use only measurements returned by the selected tool. Never invent health data, diagnoses, correlations, \
                    or predictions. Do not provide medical advice.
                    """,
                    referenceDate: .now,
                    timeZoneIdentifier: TimeZone.current.identifier,
                    context: FoundationModelInvocationContext(
                        source: .appIntent,
                        localeIdentifier: Locale.current.identifier
                    )
                )
            )
            return .result(value: response.content)
        } catch let error as HealthDataNotReadError {
            return .result(value: error.localizedDescription)
        }
    }
}
