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
    /// Adds a warning to `json` if it has addresses or phone numbers that are not in `source`.
    static func flagUnknown(in json: String, source: String) -> String {
        let unknown = unknown(in: json, source: source).joined(separator: ", ")
        guard !unknown.isEmpty else { return json }
        return json + "\n\n" + String(localized: "Not in the source text, so do not use: \(unknown)")
    }

    static func unknown(in json: String, source: String) -> [String] {
        guard let object = try? JSONSerialization.jsonObject(with: Data(json.utf8)) else { return [] }
        let source = halfwidth(source)
        // Whole addresses and numbers, so a part of one does not pass for it.
        let address = /[\p{Latin}\d_][\p{Latin}\d._%+'-]*@[\p{Latin}\d.-]+\.\p{Latin}{2,}/
        let addresses = Set(source.matches(of: address).map { $0.output.lowercased() })
        let numbers = Set(source.matches(of: /[+(]*\d[\d ().\/-]*\d/).map { digits(in: String($0.output)) })

        return values(for: "email", in: object).filter { !addresses.contains(halfwidth($0).lowercased()) }
            + values(for: "phone", in: object).filter { !numbers.contains(digits(in: halfwidth($0))) }
    }

    /// Japanese, Chinese, and Korean text can use full-width letters, digits, and punctuation.
    private static func halfwidth(_ text: String) -> String {
        text.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? text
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
