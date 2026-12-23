import Foundation

/// A small food table used only when the model's guardrail declines a meal.
/// It estimates nothing unless it recognizes every word of the description.
enum NutritionHeuristic {
    static func analysis(of foodDescription: String, responseLanguage: String) -> NutritionAnalysis? {
        guard let portions = portions(in: foodDescription), !portions.isEmpty else { return nil }

        let totals = NutritionTotals(
            foodName: portions
                .map { $0.quantity > 1 ? "\($0.quantity)x \($0.reference.name)" : $0.reference.name }
                .joined(separator: ", "),
            calories: portions.reduce(0) { $0 + $1.reference.calories * $1.quantity },
            protein: portions.reduce(0) { $0 + $1.reference.protein * $1.quantity },
            carbs: portions.reduce(0) { $0 + $1.reference.carbs * $1.quantity },
            fat: portions.reduce(0) { $0 + $1.reference.fat * $1.quantity }
        )

        return NutritionAnalysis(
            foodName: totals.foodName,
            calories: totals.calories,
            proteinGrams: totals.protein,
            carbsGrams: totals.carbs,
            fatGrams: totals.fat,
            insights: localizedNutritionSummary(totals, responseLanguage: responseLanguage)
        )
    }

    private static func portions(in description: String) -> [Portion]? {
        // A currency sign, dot, or dash right before a number changes its meaning, as in "$5", ".5", or "-2".
        guard description.firstMatch(of: /[\p{Sc}.\p{Pd}\u{2212}]\p{N}/) == nil else { return nil }

        let words = description.lowercased()
            .replacing(/[^\p{L}\p{N}\s]/, with: " and ")
            .split(whereSeparator: \.isWhitespace)
            .map(String.init)
        var portions: [Portion] = []
        var quantity: Int?
        var followsFood = false
        var index = 0

        while index < words.count {
            if let match = longestMatch(in: words[index...]) {
                guard !followsFood else { return nil }
                guard (quantity ?? 1) == 1 || match.reference.isCountable else { return nil }
                portions.append(Portion(reference: match.reference, quantity: quantity ?? 1))
                quantity = nil
                followsFood = true
                index += match.wordCount
                continue
            }

            let word = words[index]
            if let number = Int(word) ?? numberWords[word] {
                let countsPeople = index > 0 && words[index - 1] == "for"
                guard quantity == nil, !countsPeople, (1...20).contains(number) else { return nil }
                quantity = number
            } else if !servingWords.contains(word) {
                guard quantity == nil, connectingWords.contains(word) else { return nil }
            }
            followsFood = false
            index += 1
        }
        return quantity == nil ? portions : nil
    }

    private static func longestMatch(
        in words: ArraySlice<String>
    ) -> (reference: NutritionReference, wordCount: Int)? {
        nutritionReferences
            .flatMap { reference in
                reference.aliases.compactMap { alias in
                    let aliasWords = alias.split(separator: " ").map(String.init)
                    return words.starts(with: aliasWords) ? (reference, aliasWords.count) : nil
                }
            }
            .max { $0.1 < $1.1 }
    }

    private static let numberWords = [
        "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6
    ]

    /// Words that can stand between a number and the food it counts.
    private static let servingWords: Set<String> = [
        "boiled", "bowl", "cup", "glass", "grilled", "of", "plain", "scrambled"
    ]

    private static let connectingWords: Set<String> = [
        "a", "an", "and", "ate", "breakfast", "dinner", "for", "had", "i", "lunch", "my", "snack", "some", "the", "with"
    ]
}

private struct Portion {
    let reference: NutritionReference
    let quantity: Int
}

private struct NutritionReference {
    let name: String
    let aliases: [String]
    let isCountable: Bool
    let calories: Int
    let protein: Int
    let carbs: Int
    let fat: Int
}

struct NutritionTotals {
    let foodName: String
    let calories: Int
    let protein: Int
    let carbs: Int
    let fat: Int
}

private let nutritionReferences: [NutritionReference] = [
    NutritionReference(name: "egg", aliases: ["egg", "eggs"], isCountable: true, calories: 72, protein: 6, carbs: 1, fat: 5),
    NutritionReference(name: "toast", aliases: ["toast"], isCountable: true, calories: 80, protein: 3, carbs: 15, fat: 1),
    NutritionReference(name: "banana", aliases: ["banana", "bananas"], isCountable: true, calories: 105, protein: 1, carbs: 27, fat: 0),
    NutritionReference(name: "greek yogurt", aliases: ["greek yogurt"], isCountable: false, calories: 150, protein: 17, carbs: 8, fat: 4),
    NutritionReference(name: "yogurt", aliases: ["yogurt", "curd"], isCountable: false, calories: 120, protein: 12, carbs: 9, fat: 3),
    NutritionReference(name: "blueberries", aliases: ["blueberries"], isCountable: false, calories: 42, protein: 1, carbs: 11, fat: 0),
    NutritionReference(name: "almonds", aliases: ["almonds"], isCountable: false, calories: 164, protein: 6, carbs: 6, fat: 14),
    NutritionReference(name: "oatmeal", aliases: ["oatmeal", "oats"], isCountable: false, calories: 150, protein: 5, carbs: 27, fat: 3),
    NutritionReference(name: "pizza slice", aliases: ["pizza slice", "pizza slices", "slice of pizza", "slices of pizza", "pizza"], isCountable: true, calories: 285, protein: 12, carbs: 36, fat: 10),
    NutritionReference(name: "protein shake", aliases: ["protein shake", "protein shakes"], isCountable: true, calories: 180, protein: 25, carbs: 10, fat: 4),
    NutritionReference(name: "milk", aliases: ["milk"], isCountable: false, calories: 103, protein: 8, carbs: 12, fat: 2),
    NutritionReference(name: "chicken", aliases: ["chicken breast", "chicken"], isCountable: false, calories: 165, protein: 31, carbs: 0, fat: 4),
    NutritionReference(name: "rice", aliases: ["rice"], isCountable: false, calories: 205, protein: 4, carbs: 45, fat: 0),
    NutritionReference(name: "apple", aliases: ["apple", "apples"], isCountable: true, calories: 95, protein: 0, carbs: 25, fat: 0)
]

func localizedNutritionSummary(
    _ values: NutritionTotals,
    responseLanguage: String
) -> String {
    let language = responseLanguage.lowercased()

    if language.contains("french") {
        return "\(values.foodName) est estime a environ \(values.calories) calories, " +
            "avec \(values.protein) g de proteines, \(values.carbs) g de glucides et \(values.fat) g de lipides. " +
            "Il s'agit d'une estimation approximative basee sur des portions courantes."
    }
    if language.contains("spanish") {
        return "\(values.foodName) se estima en unas \(values.calories) calorias, " +
            "con \(values.protein) g de proteina, \(values.carbs) g de carbohidratos y \(values.fat) g de grasa. " +
            "Es una estimacion aproximada basada en porciones comunes."
    }
    if language.contains("german") {
        return "\(values.foodName) wird auf etwa \(values.calories) Kalorien mit \(values.protein) g Protein, " +
            "\(values.carbs) g Kohlenhydraten und \(values.fat) g Fett geschatzt. " +
            "Dies ist eine grobe Schatzung auf Basis ublicher Portionen."
    }
    if language.contains("italian") {
        return "\(values.foodName) e stimato a circa \(values.calories) calorie, " +
            "con \(values.protein) g di proteine, \(values.carbs) g di carboidrati e \(values.fat) g di grassi. " +
            "Si tratta di una stima approssimativa basata su porzioni comuni."
    }
    if language.contains("portuguese") {
        return "\(values.foodName) e estimado em cerca de \(values.calories) calorias, " +
            "com \(values.protein) g de proteina, \(values.carbs) g de carboidratos e \(values.fat) g de gordura. " +
            "Esta e uma estimativa aproximada baseada em porcoes comuns."
    }

    return "\(values.foodName) is estimated at about \(values.calories) calories, " +
        "with \(values.protein)g protein, \(values.carbs)g carbs, and \(values.fat)g fat. " +
        "This is a rough estimate based on common serving sizes."
}
