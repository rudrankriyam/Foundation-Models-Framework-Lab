import FoundationModels
import FoundationModelsKit
import Testing
@testable import FoundationLabCore

struct NutritionFallbackTests {
    private let guardrail = LanguageModelSession.GenerationError.guardrailViolation(.init(debugDescription: "declined"))

    private func result(for meal: String, error: any Error) throws -> AnalyzeNutritionResult {
        try FoundationModelsNutritionAnalyzer.heuristicResult(
            for: AnalyzeNutritionRequest(
                foodDescription: meal,
                responseLanguage: "English",
                context: FoundationModelInvocationContext(source: .app)
            ),
            recoveringFrom: error
        )
    }

    @Test(arguments: [
        ("I had 2 scrambled eggs with toast for breakfast", 224),
        ("two eggs", 144),
        ("greek yogurt", 150),
        ("a banana and 1 glass of milk", 208),
        ("eggs & toast", 152),
        ("(2 eggs)", 144),
        ("~3 bananas", 315)
    ])
    func recognizedMealsAreLabeledHeuristic(meal: String, calories: Int) throws {
        let result = try result(for: meal, error: guardrail)
        #expect(result.isHeuristic)
        #expect(result.analysis.calories == calories)
    }

    @Test(arguments: [
        "grilled eggplant", "pineapple", "licorice", "a glass of water", "almond milk", "apple pie",
        "eggs with chicken curry", "20 almonds", "one almond", "dinner for 4 with pizza",
        "3 for breakfast with eggs", "2 people, one pizza", "at 7 eggs", "for 2: rice", "for 2: eggs", "for 2 pizza", "1.5 eggs", ".5 banana", "$5 pizza",
        "€5 pizza", "-2 eggs", "2-3 eggs", "1/2 banana", "1/2 avocado", "200 chicken", "no eggs"
    ])
    func unrecognizedMealsAreNotEstimated(meal: String) {
        #expect(throws: FoundationLabCoreError.self) {
            try result(for: meal, error: guardrail)
        }
    }

    @Test func declinedSummaryKeepsTheModelNumbers() throws {
        let totals = NutritionTotals(foodName: "Paella", calories: 510, protein: 24, carbs: 61, fat: 17)
        let summary = try FoundationModelsNutritionAnalyzer.templateSummary(
            totals,
            responseLanguage: "English",
            recoveringFrom: guardrail
        )

        #expect(summary.contains("Paella") && summary.contains("510"))
        #expect(throws: CancellationError.self) {
            try FoundationModelsNutritionAnalyzer.templateSummary(
                totals,
                responseLanguage: "English",
                recoveringFrom: CancellationError()
            )
        }
    }

    @Test func otherErrorsAreNotReplacedByAnEstimate() {
        #expect(throws: CancellationError.self) {
            try result(for: "two eggs", error: CancellationError())
        }
    }
}
