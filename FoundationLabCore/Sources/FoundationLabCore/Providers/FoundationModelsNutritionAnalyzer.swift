import Foundation
import FoundationModels
import FoundationModelsKit

public struct FoundationModelsNutritionAnalyzer: NutritionAnalyzing {
    public init() {}

    public func analyzeNutrition(
        for request: AnalyzeNutritionRequest
    ) async throws -> AnalyzeNutritionResult {
        let model = SystemLanguageModel(
            useCase: .general,
            guardrails: (request.guardrails ?? .permissiveContentTransformations).foundationModelsValue
        )
        do {
            let session = LanguageModelSession(
                model: model,
                instructions: Instructions(
                    nutritionInstructions(responseLanguage: request.responseLanguage)
                )
            )

            let parseResponse = try await session.respond(
                to: Prompt(
                    nutritionPrompt(
                        foodDescription: request.foodDescription,
                        responseLanguage: request.responseLanguage
                    )
                ),
                generating: NutritionParsePayload.self
            )

            let insights = try await insights(for: parseResponse.content, request: request, session: session)

            let tokenCount = await session.transcript.tokenCount()

            return AnalyzeNutritionResult(
                analysis: NutritionAnalysis(
                    foodName: parseResponse.content.foodName,
                    calories: parseResponse.content.calories,
                    proteinGrams: parseResponse.content.proteinGrams,
                    carbsGrams: parseResponse.content.carbsGrams,
                    fatGrams: parseResponse.content.fatGrams,
                    insights: insights
                ),
                metadata: FoundationModelExecutionMetadata(
                    provider: "Foundation Models",
                    tokenCount: tokenCount
                )
            )
        } catch {
            return try Self.heuristicResult(for: request, recoveringFrom: error)
        }
    }

    private func insights(
        for parsedNutrition: NutritionParsePayload,
        request: AnalyzeNutritionRequest,
        session: LanguageModelSession
    ) async throws -> String {
        do {
            return try await session.respond(
                to: Prompt(
                    nutritionInsightsPrompt(
                        parsedNutrition: parsedNutrition,
                        responseLanguage: request.responseLanguage
                    )
                )
            ).content
        } catch {
            return try Self.templateSummary(
                NutritionTotals(
                    foodName: parsedNutrition.foodName,
                    calories: parsedNutrition.calories,
                    protein: parsedNutrition.proteinGrams,
                    carbs: parsedNutrition.carbsGrams,
                    fat: parsedNutrition.fatGrams
                ),
                responseLanguage: request.responseLanguage,
                recoveringFrom: error
            )
        }
    }

    /// Keeps the numbers the model already produced when it declines only the summary text.
    static func templateSummary(
        _ totals: NutritionTotals,
        responseLanguage: String,
        recoveringFrom error: any Error
    ) throws -> String {
        guard FoundationModelErrorProjection.project(error)?.category == .guardrailViolation else {
            throw error
        }
        return localizedNutritionSummary(totals, responseLanguage: responseLanguage)
    }

    static func heuristicResult(
        for request: AnalyzeNutritionRequest,
        recoveringFrom error: any Error
    ) throws -> AnalyzeNutritionResult {
        guard FoundationModelErrorProjection.project(error)?.category == .guardrailViolation else {
            throw error
        }
        guard let analysis = NutritionHeuristic.analysis(
            of: request.foodDescription,
            responseLanguage: request.responseLanguage
        ) else {
            throw FoundationLabCoreError.unavailableCapability(
                String(localized: "No estimate: the model declined this meal and the built-in food table can’t estimate it.")
            )
        }

        return AnalyzeNutritionResult(
            analysis: analysis,
            metadata: FoundationModelExecutionMetadata(provider: AnalyzeNutritionResult.heuristicProvider)
        )
    }
}

private func nutritionInstructions(responseLanguage: String) -> String {
    """
    You estimate meal nutrition facts from short food descriptions.

    IMPORTANT: Respond in \(responseLanguage). All your responses must be in the user's language: \(responseLanguage)

    When parsing food descriptions:
    - Estimate realistic portions for typical adults
    - Consider cooking methods (grilled vs fried affects calories)
    - Account for common additions (butter, oil, condiments)
    - Be practical with portion sizes people actually eat
    - Round to reasonable numbers (don't say 247.3 calories, say ~250)

    For the meal summary:
    - Keep the summary factual and concise
    - Focus on estimated calories and macronutrients
    - Do not provide medical advice or diet coaching
    - Do not recommend what the user should eat next

    Tone: factual, practical, concise.
    Language: \(responseLanguage)
    """
}

private func nutritionPrompt(
    foodDescription: String,
    responseLanguage: String
) -> String {
    """
    RESPOND IN \(responseLanguage). Parse this food description into nutritional data: "\(foodDescription)"

    Examples of good parsing:
    "I had 2 scrambled eggs with toast" -> Consider: 2 large eggs (~140 cal), 1 slice toast (~80 cal), cooking butter (~30 cal)
    "protein shake after workout" -> Consider: 1 scoop protein powder (~120 cal) + milk/water
    "pizza slice for lunch" -> Consider: 1 slice medium pizza (~280 cal)

    Be realistic about portions people actually eat.
    Account for cooking methods and common additions.

    Language: \(responseLanguage)
    """
}

private func nutritionInsightsPrompt(
    parsedNutrition: NutritionParsePayload,
    responseLanguage: String
) -> String {
    """
    RESPOND IN \(responseLanguage). Provide a brief factual summary of this meal's estimated nutrition:
    \(parsedNutrition.foodName) with \(parsedNutrition.calories) calories,
    \(parsedNutrition.proteinGrams)g protein, \(parsedNutrition.carbsGrams)g carbs,
    \(parsedNutrition.fatGrams)g fat.

    Keep it brief (1-2 sentences).
    Do not provide medical advice, weight-loss advice, or prescriptive recommendations.
    Language: \(responseLanguage)
    """
}

@Generable
private struct NutritionParsePayload: RuntimeCompatibleGenerable {
    @Guide(description: "The name or description of the food item")
    let foodName: String

    @Guide(description: "Estimated calories as a whole number")
    let calories: Int

    @Guide(description: "Protein content in grams as a whole number")
    let proteinGrams: Int

    @Guide(description: "Carbohydrate content in grams as a whole number")
    let carbsGrams: Int

    @Guide(description: "Fat content in grams as a whole number")
    let fatGrams: Int
}
