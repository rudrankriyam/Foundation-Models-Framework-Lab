//
//  ExtractedContactDetails.swift
//  FoundationLab
//

import Foundation

/// Compares the email addresses and phone numbers in a generated result with the text they came from.
///
/// A `.pattern` guide cannot do this. The model must match the pattern, so it changes a value
/// that does not fit: `+44 20 7946 0958` becomes `(020) 794-6094` with a pattern for US numbers.
nonisolated enum ExtractedContactDetails {
    /// Adds a warning to `json` if it has addresses or phone numbers that are not in `source`,
    /// and a note if `source` has a phone number that the model left out.
    static func flagUnknown(in json: String, source: String, expectsPhone: Bool = false) -> String {
        let unknown = unknown(in: json, source: source).joined(separator: ", ")
        if !unknown.isEmpty {
            return json + "\n\n" + String(localized: "Not in the source text, so do not use: \(unknown)")
        }
        if expectsPhone, leavesOutPhone(in: json, source: source) {
            return json + "\n\n" + String(localized: "The text contains a number that was not extracted.")
        }
        return json
    }

    /// Shorter runs of digits are more often a date or an amount.
    static func leavesOutPhone(in json: String, source: String) -> Bool {
        guard let object = try? JSONSerialization.jsonObject(with: Data(json.utf8)) else { return false }
        return values(for: "phone", in: object).isEmpty && phoneNumbers(in: halfwidth(source)).contains { $0.count >= 9 }
    }

    static func unknown(in json: String, source: String) -> [String] {
        guard let object = try? JSONSerialization.jsonObject(with: Data(json.utf8)) else { return [] }
        let source = halfwidth(source)
        // Whole addresses and numbers, so a part of one does not pass for it.
        let address = /[\p{Latin}\d_][\p{Latin}\d._%+'-]*@[\p{Latin}\d.-]+\.\p{Latin}{2,}/
        let addresses = Set(source.matches(of: address).map { $0.output.lowercased() })
        // Also read "94105 (212) 555-0187" as two numbers, but only after a zip code that stands on its own.
        let zipCode = /(^|[^\d ().\/+-])( *)(\d{5}(?:-\d{4})?) +(?=[+(])/
        let numbersText = source + "\n;\n" + source.replacing(zipCode) { "\($0.output.1)\($0.output.2)\($0.output.3); " }
        let numbers = phoneNumbers(in: numbersText)
        let numbersWithExtension = phoneNumbersWithExtension(in: numbersText)

        return values(for: "email", in: object).filter { !addresses.contains(halfwidth($0).lowercased()) }
            + values(for: "phone", in: object).filter {
                let number = halfwidth($0)
                return number.contains(where: \.isLetter)
                    ? !numbersWithExtension.contains(normalized(number))
                    : !numbers.contains(digits(in: number))
            }
    }

    /// The second pattern finds a number such as 03-1234-5678 that follows another one after a space.
    private static func phoneNumbers(in source: String) -> Set<String> {
        Set((source.matches(of: /[+(]*\d[\d ().\/-]*\d/) + source.matches(of: /\d+(?:[.-]\d+){2,}/))
            .map { digits(in: String($0.output)) })
    }

    /// These are compared as written, so an extension that the model made up does not pass.
    private static func phoneNumbersWithExtension(in source: String) -> Set<String> {
        let pattern = /[+(]*\d[\d ().\/-]*\d,?\s*(?:extension|ext\.?|x)\s*\d+\b/.ignoresCase()
        let afterAnotherNumber = /\d+(?:[.-]\d+){2,},?\s*(?:extension|ext\.?|x)\s*\d+\b/.ignoresCase()
        return Set((source.matches(of: pattern) + source.matches(of: afterAnotherNumber))
            .map { normalized(String($0.output)) })
    }

    private static func normalized(_ number: String) -> String {
        number.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// Japanese, Chinese, and Korean text can use full-width letters, digits, and punctuation, and
    /// other dashes in a number: U+2010 to U+2015, U+2212, and the long vowel mark. Some texts put
    /// no-break or thin spaces between the parts of a number.
    private static func halfwidth(_ text: String) -> String {
        (text.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? text)
            .replacing(/(\d)[\u{2010}-\u{2015}\u{2212}\u{30FC}\u{FF70}](?=\d)/) { "\($0.output.1)-" }
            .replacing(/[\u{A0}\u{2007}\u{2009}\u{202F}]/, with: " ")
    }

    private static func digits(in number: String) -> String {
        number.filter { $0.isNumber || $0 == "+" }
    }

    private static func values(for name: String, in value: Any) -> [String] {
        switch value {
        case let object as [String: Any]:
            object.sorted { $0.key < $1.key }.flatMap { key, value in
                guard key.lowercased().contains(name), let text = value as? String else {
                    return values(for: name, in: value)
                }
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                return trimmed.isEmpty ? [] : [trimmed]
            }
        case let array as [Any]:
            array.flatMap { values(for: name, in: $0) }
        default:
            []
        }
    }
}
