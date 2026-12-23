import AppIntents
import Foundation
import FoundationLabCore
import FoundationModelsKit

struct AnalyzeNutritionIntent: AppIntent {
    static let title: LocalizedStringResource = "Estimate Meal Nutrition"
    static let description = IntentDescription(
        "Generates an approximate nutrition summary from a meal description."
    )
    static let openAppWhenRun = false

    @Parameter(
        title: "Meal Description",
        requestValueDialog: IntentDialog("What meal should I estimate?")
    )
    var mealDescription: String

    @Parameter(title: "Response Language")
    var responseLanguage: String?

    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let trimmedResponseLanguage = responseLanguage?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let response = try await AnalyzeNutritionUseCase().execute(
            AnalyzeNutritionRequest(
                foodDescription: mealDescription,
                responseLanguage: trimmedResponseLanguage.isEmpty ? "English" : trimmedResponseLanguage,
                context: FoundationModelInvocationContext(
                    source: .appIntent,
                    localeIdentifier: Locale.current.identifier
                )
            )
        )

        guard response.isHeuristic else {
            return .result(value: response.analysis.insights)
        }
        let note = String(localized: "Numbers come from a small built-in food table, because the model declined this meal.")
        return .result(value: "\(note) \(response.analysis.insights)")
    }
}
