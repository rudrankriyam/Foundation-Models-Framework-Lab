import Foundation
import FoundationModelsKit

public struct AnalyzeNutritionResult: FoundationModelCapabilityResult, Sendable, Hashable, Codable {
    static let heuristicProvider = "Built-in food table (heuristic)"

    public let analysis: NutritionAnalysis
    public let metadata: FoundationModelExecutionMetadata

    /// True when the numbers come from a built-in food table because the model declined the meal.
    public var isHeuristic: Bool {
        metadata.provider == Self.heuristicProvider
    }

    public init(
        analysis: NutritionAnalysis,
        metadata: FoundationModelExecutionMetadata = FoundationModelExecutionMetadata()
    ) {
        self.analysis = analysis
        self.metadata = metadata
    }
}
